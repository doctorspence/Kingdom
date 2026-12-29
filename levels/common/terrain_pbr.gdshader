shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The ground of a zone: real photographed textures (ambientCG / Poly Haven, CC0)
// blended by the terrain's vertex colors (R grass, G mud, B road, A rock), with
// noise to break up the edges and the repetition, moss and dark-soil patches,
// and rock projected from three sides so cliffs don't stretch.
// UV (from the land script): x = leaf litter under the broadleaf canopy,
// y = how much the rock is warm sandstone instead of pale limestone.
// Rock is graded to the Greenwood palette and shows horizontal bedding (strata)
// that lines up across whole cliffs; soil slopes that are not quite cliffs show
// dark crumbly mudstone.

uniform sampler2D grass_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_r : hint_roughness_r, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mud_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mud_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mud_r : hint_roughness_r, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D path_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D path_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D path_r : hint_roughness_r, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_r : hint_roughness_r, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D litter_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D litter_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : hint_default_white, repeat_enable, filter_linear_mipmap;

// Repeats per meter.
uniform float grass_scale = 0.22;
uniform float mud_scale = 0.28;
uniform float path_scale = 0.3;
uniform float rock_scale = 0.13;
uniform float litter_scale = 0.35;
// Overall mood: multiplies each ground type.
uniform vec3 grass_tint : source_color = vec3(0.62, 0.66, 0.5);
uniform vec3 mud_tint : source_color = vec3(0.6, 0.55, 0.5);
uniform vec3 path_tint : source_color = vec3(0.72, 0.66, 0.58);
uniform vec3 litter_tint : source_color = vec3(0.62, 0.56, 0.48);
// Rock palette (brief: dark rock #555957, weathered limestone #777C78, pale limestone #B5B1A3).
uniform vec3 lime_dark : source_color = vec3(0.333, 0.349, 0.341);
uniform vec3 lime_mid : source_color = vec3(0.467, 0.486, 0.471);
uniform vec3 lime_pale : source_color = vec3(0.71, 0.694, 0.639);
uniform vec3 sand_dark : source_color = vec3(0.40, 0.31, 0.24);
uniform vec3 sand_pale : source_color = vec3(0.66, 0.56, 0.44);
uniform vec3 mudstone : source_color = vec3(0.35, 0.29, 0.24);
uniform float rock_brightness = 0.82;
uniform float strata_height = 0.85;  // meters per bed
uniform float normal_strength = 1.0;
global uniform float wetness;  // 0 dry .. 1 soaked (set by DayNight)
uniform float blend_sharpness = 3.0;
// Tithelands only (set on a duplicate of the material by tithelands_land.gd; 0 = the old look everywhere else):
// the road layer is browned and darkened so it melts into the ruts ribbon's rim, and the ground drinks more rain.
uniform float tithe_mode = 0.0;
// ...and there the rock seen from above has its own cracked, unlayered face: ledges only show on the sides.
uniform sampler2D rock_top_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_top_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// Highcrown only (levels/highcrown/highcrown_ground.tres; 0 = the old look everywhere else): the castle yards' own
// grounds, painted from the yard plan (docs/highcrown/yards/yards_ground.py). Every area has its own floor.
//   yard_a: trampled earth, cobbles, cut paving, sand      yard_b: soot, straw, sawdust, stone chippings
//   yard_c: churned wet mud, flour, moss and long turf
uniform float yard_mode = 0.0;
uniform vec4 yard_rect = vec4(-136.0, -106.0, 272.0, 194.0);  // x, z, width, depth in the zone's own metres
uniform sampler2D yard_a : hint_default_black, repeat_disable, filter_linear;
uniform sampler2D yard_b : hint_default_black, repeat_disable, filter_linear;
uniform sampler2D yard_c : hint_default_black, repeat_disable, filter_linear;
// The war camp before the walls (docs/highcrown/siege_ground.py): trodden earth, churned mud, ash, straw.
uniform sampler2D siege_g : hint_default_transparent, repeat_disable, filter_linear;
uniform vec4 siege_rect = vec4(-152.0, 88.0, 304.0, 108.0);
uniform sampler2D cobble_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cobble_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flag_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flag_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 wpos;
varying vec3 wnorm;
varying vec2 zone_xz;

void vertex() {
	zone_xz = VERTEX.xz;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// A top-down normal map turned into a world-space normal.
vec3 planar_normal(sampler2D tex, vec2 uv, vec3 base) {
	vec3 t = texture(tex, uv).xyz * 2.0 - 1.0;
	t.xy *= normal_strength;
	return normalize(vec3(t.x + base.x, base.y * max(t.z, 0.2), -t.y + base.z));
}

// Rock from three directions, blended by how much the surface faces each way.
void rock_triplanar(vec3 p, vec3 n, out vec3 albedo, out float rough, out vec3 wn) {
	vec3 b = pow(abs(n), vec3(6.0));
	b.y *= 1.0 + 11.0 * tithe_mode;  // slopes wear the cracked face too, not stretched ledges
	b /= (b.x + b.y + b.z);
	vec2 ux = p.zy * rock_scale;
	vec2 uy = p.xz * rock_scale;
	vec2 uz = p.xy * rock_scale;
	vec3 top_c = tithe_mode > 0.5 ? texture(rock_top_c, uy).rgb : texture(rock_c, uy).rgb;
	albedo = texture(rock_c, ux).rgb * b.x + top_c * b.y + texture(rock_c, uz).rgb * b.z;
	rough = texture(rock_r, ux).r * b.x + texture(rock_r, uy).r * b.y + texture(rock_r, uz).r * b.z;
	vec3 tx = texture(rock_n, ux).xyz * 2.0 - 1.0;
	vec3 ty = (tithe_mode > 0.5 ? texture(rock_top_n, uy).xyz : texture(rock_n, uy).xyz) * 2.0 - 1.0;
	vec3 tz = texture(rock_n, uz).xyz * 2.0 - 1.0;
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	wn = normalize(tx.zyx * b.x + ty.xzy * b.y + tz.xyz * b.z);
}

float hash1(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

void fragment() {
	vec2 uv = wpos.xz;
	// Slow noise at two sizes: it roughens the blends and breaks the repetition.
	float n1 = texture(noise_tex, uv * 0.011).r;
	float n2 = texture(noise_tex, uv * 0.047 + vec2(0.31, 0.7)).r;
	float n3 = texture(noise_tex, uv * 0.21 + vec2(0.6, 0.2)).r;

	vec4 w = COLOR;
	w = max(w * (0.55 + 0.9 * vec4(n2, n3, n2 * 0.5 + n3 * 0.5, 0.5 + 0.5 * n3)), vec4(0.0001));
	w = pow(w, vec4(blend_sharpness));
	w /= (w.x + w.y + w.z + w.w);
	float litter_w = clamp(UV.x * (0.7 + 0.6 * n3), 0.0, 1.0);
	float sand_w = UV.y;
	float worked = UV2.x;  // quarry: cut faces and a dusty floor

	// Each ground type, with a big soft brightness change over it so no tile shows.
	float macro = 0.8 + 0.4 * n1;
	vec3 grass = texture(grass_c, uv * grass_scale).rgb * grass_tint;
	vec3 moss = texture(moss_c, uv * grass_scale * 1.3).rgb * grass_tint;
	grass = mix(grass, moss, smoothstep(0.52, 0.72, n1) * 0.85);
	grass *= macro;
	// Under the broadleaf canopy: last year's leaves, twigs and moss instead of turf.
	vec3 litter = texture(litter_c, uv * litter_scale).rgb * litter_tint * (0.85 + 0.3 * n2);
	grass = mix(grass, litter, litter_w);
	vec3 mud = texture(mud_c, uv * mud_scale).rgb * mud_tint;
	vec3 dirt = texture(dirt_c, uv * mud_scale * 0.9).rgb * mud_tint;
	mud = mix(mud, dirt, smoothstep(0.4, 0.65, n2)) * (0.85 + 0.3 * n1);
	mud = mix(mud, litter * 0.8, litter_w * 0.5);
	vec3 path = texture(path_c, uv * path_scale).rgb * path_tint * (0.85 + 0.3 * n2);
	// Wheel ruts: two darker, wetter bands about 0.8 m either side of the road's centre;
	// the narrow lanes keep a grassy strip down the middle where hooves and wheels don't reach.
	bool lane = UV2.y > 50.0;
	float rd = lane ? UV2.y - 100.0 : UV2.y;
	float rut = (1.0 - smoothstep(0.12, 0.3, abs(rd - 0.8))) * (0.75 + 0.25 * n3);
	path = mix(path, mud * 0.75, rut * 0.65);
	// (the stones lie in patches: the rest of the road is trodden earth)
	path = mix(path, mix(path * 0.85, mud * vec3(1.0, 0.95, 0.9), smoothstep(0.3, 0.52, n3 * 0.6 + n2 * 0.4) * 0.9), tithe_mode);
	if (lane) {
		path = mix(path, grass * 0.85, (1.0 - smoothstep(0.2, 0.45, rd)) * 0.6 * smoothstep(0.35, 0.7, n2 + 0.3));
	}
	// The quarry floor: pale stone dust and chippings trodden into the mud.
	mud = mix(mud, lime_mid * 1.05 * (0.8 + 0.35 * n3) * (0.9 + 0.2 * n2), worked * 0.65);

	// Rock: the photographed detail becomes a light/dark value, painted with the palette.
	vec3 rock_src;
	float rock_rough;
	vec3 rock_normal;
	rock_triplanar(wpos, wnorm, rock_src, rock_rough, rock_normal);
	float lum = clamp(dot(rock_src, vec3(0.3, 0.59, 0.11)) * 2.2, 0.0, 1.0);
	// Horizontal beds: each bed a slightly different tone, dark joints between them,
	// gently warped so they don't read as ruled lines.
	float warp = (texture(noise_tex, uv * 0.006).r - 0.5) * 3.0 + (n2 - 0.5) * 0.6;
	float bed_coord = wpos.y / strata_height + warp;
	float bed = floor(bed_coord);
	float in_bed = fract(bed_coord);
	float bed_tone = hash1(bed) * 0.5 + 0.5 * hash1(bed + 7.3);
	float joint = 1.0 - smoothstep(0.0, 0.07, in_bed) * smoothstep(1.0, 0.9, in_bed);
	float vertical = 1.0 - abs(wnorm.y);  // strata only show on faces
	vec3 lime = mix(lime_dark, lime_mid, smoothstep(0.1, 0.5, lum));
	lime = mix(lime, lime_pale, smoothstep(0.45, 0.9, lum) * (0.55 + 0.45 * bed_tone));
	vec3 sand = mix(sand_dark, sand_pale, smoothstep(0.15, 0.85, lum * (0.7 + 0.5 * bed_tone)));
	vec3 rock = mix(lime, sand, smoothstep(0.25, 0.75, sand_w + (hash1(bed + 3.1) - 0.5) * 0.4 * sand_w));
	rock *= mix(1.0, 0.86 + 0.28 * bed_tone, vertical);
	rock *= 1.0 - joint * 0.45 * vertical;
	// Rain streaks darken faces from the top of each bed down.
	rock *= 1.0 - vertical * 0.12 * smoothstep(0.55, 1.0, texture(noise_tex, vec2(uv.x * 0.9 + uv.y * 0.9, wpos.y * 0.04)).r);
	rock *= rock_brightness;
	// Worked stone (the quarry): fresh pale cut faces, a little patchy, with faint tool marks.
	if (worked > 0.01) {
		float along = abs(wnorm.x) > abs(wnorm.z) ? wpos.z : wpos.x;
		float pick = smoothstep(0.6, 1.0, sin((along * 0.8 + wpos.y) * 22.0) * 0.5 + 0.5) * (0.5 + 0.5 * n3);
		vec3 fresh = mix(lime_mid, lime_pale, 0.45 + 0.4 * lum) * (0.9 + 0.15 * n2) * rock_brightness;
		fresh *= 1.0 - pick * 0.06;
		rock = mix(rock, fresh, worked * smoothstep(0.3, 0.7, vertical) * 0.8);
	}
	// Moss and soil on ledges and tops (faces up, in damp or shade).
	float ledge = smoothstep(0.55, 0.85, wnorm.y);
	rock = mix(rock, moss * 0.9, ledge * smoothstep(0.35, 0.7, n3) * 0.75);
	// Not-quite-cliff soil slopes: crumbling dark mudstone.
	rock = mix(rock, mudstone * (0.7 + 0.6 * lum), (1.0 - smoothstep(0.35, 0.8, w.w)) * vertical * 0.7);

	vec3 gn = planar_normal(grass_n, uv * grass_scale, wnorm);
	vec3 ln = planar_normal(litter_n, uv * litter_scale, wnorm);
	gn = normalize(mix(gn, ln, litter_w));
	vec3 mn = planar_normal(mud_n, uv * mud_scale, wnorm);
	vec3 pn = planar_normal(path_n, uv * path_scale, wnorm);
	vec3 ground_n = normalize(gn * w.x + mn * w.y + pn * w.z + wnorm * 0.0001);
	// Rock takes over the more it is a rock vertex (steep ground or pits).
	vec3 n_world = normalize(mix(ground_n, rock_normal, w.w));

	ALBEDO = (grass * w.x + mud * w.y + path * w.z + rock * w.w) * (1.0 - (0.35 + 0.22 * tithe_mode) * wetness * (1.0 - 0.6 * w.w * tithe_mode));
	ROUGHNESS = clamp(texture(grass_r, uv * grass_scale).r * w.x + texture(mud_r, uv * mud_scale).r * w.y
			+ texture(path_r, uv * path_scale).r * w.z + rock_rough * w.w, 0.55, 1.0);
	// Wet ground shines, most on mud and roads.
	ROUGHNESS = mix(ROUGHNESS, 0.3, wetness * clamp(0.4 + 0.6 * w.y + 0.6 * w.z, 0.0, 1.0));
	// Water stands in the ruts after rain.
	ROUGHNESS = mix(ROUGHNESS, 0.08, wetness * rut * w.z);
	if (yard_mode > 0.5) {
		vec2 yuv = (zone_xz + (vec2(n3, n2) - 0.5) * 0.9 - yard_rect.xy) / yard_rect.zw;
		vec2 in_yard = step(vec2(0.0), yuv) * step(yuv, vec2(1.0));
		float yard_in = in_yard.x * in_yard.y;
		vec4 ya = texture(yard_a, yuv) * yard_in;
		vec4 yb = texture(yard_b, yuv) * yard_in;
		vec3 yc = texture(yard_c, yuv).rgb * yard_in;
		vec2 suv = (zone_xz + (vec2(n3, n2) - 0.5) * 0.9 - siege_rect.xy) / siege_rect.zw;
		vec2 in_camp = step(vec2(0.0), suv) * step(suv, vec2(1.0));
		vec4 camp = texture(siege_g, suv) * in_camp.x * in_camp.y * (1.0 - w.z);  // the road keeps its own surface
		ya.x += camp.x;
		yc.x += camp.y;
		yb.x += camp.z;
		yb.y += camp.w;
		float grit = texture(noise_tex, uv * 0.9).r;
		float fine = texture(noise_tex, uv * 2.7 + vec2(0.2, 0.5)).r;
		vec3 mud_src = texture(mud_c, uv * 0.35).rgb;
		// Trodden earth: greyer and drier than the wild mud, with small stones in it.
		vec3 earth = mix(mud_src, vec3(dot(mud_src, vec3(0.33))), 0.55) * vec3(0.98, 0.9, 0.8) * (0.62 + 0.5 * n2) * (0.8 + 0.4 * grit);
		earth = mix(earth, vec3(0.075, 0.07, 0.06), smoothstep(0.62, 0.76, fine) * 0.5);
		vec3 cob = texture(cobble_c, uv * 0.3).rgb;
		cob = mix(vec3(dot(cob, vec3(0.3, 0.59, 0.11))), cob, 0.3);
		cob = mix(cob * 0.36, earth, smoothstep(0.52, 0.78, n2 * 0.6 + n3 * 0.4) * 0.75);  // silted over in places
		// Worn flagstones (tools/paint_castle_stone.gd, a 5 m square), earth trodden over some of them.
		vec3 slab = texture(flag_c, uv * 0.2).rgb * vec3(0.50, 0.50, 0.48) * (0.75 + 0.4 * n2);
		slab = mix(slab, earth, smoothstep(0.55, 0.80, n2 * 0.5 + n3 * 0.5) * 0.7);
		vec2 fn = (texture(flag_n, uv * 0.2).xy * 2.0 - 1.0) * normal_strength;
		vec3 sand = mix(earth, vec3(0.112, 0.092, 0.064) * (0.7 + 0.5 * grit), 0.55 + 0.45 * smoothstep(0.3, 0.6, n3));
		vec3 soot = vec3(0.013, 0.0125, 0.012) * (0.5 + 1.1 * grit) + vec3(0.02, 0.018, 0.016) * smoothstep(0.6, 0.75, fine);
		// Straw: short stalks lying two ways over dark earth.
		float stalk = max(texture(noise_tex, vec2(uv.x * 0.6 + uv.y * 0.35, (uv.y - uv.x * 0.6) * 3.0)).r,
				texture(noise_tex, vec2(uv.y * 0.6 - uv.x * 0.2, (uv.x + uv.y * 0.35) * 3.0)).r);
		vec3 straw = mix(earth * 0.75, vec3(0.2, 0.15, 0.068), smoothstep(0.4, 0.62, stalk) * (0.55 + 0.45 * n3));
		vec3 sawdust = mix(earth, vec3(0.135, 0.082, 0.042) * (0.7 + 0.6 * fine), 0.3 + 0.6 * smoothstep(0.28, 0.68, n3 * 0.6 + grit * 0.4));
		vec3 chips = mix(earth * 0.9, vec3(0.125, 0.123, 0.113) * (0.5 + 0.8 * fine), 0.25 + 0.65 * smoothstep(0.32, 0.68, fine * 0.5 + n3 * 0.5));
		float puddle = smoothstep(0.55, 0.62, n2 * 0.55 + n3 * 0.45);
		vec3 churn = mud_src * vec3(0.4, 0.35, 0.3) * (0.6 + 0.6 * grit) * (1.0 - 0.45 * puddle);
		vec3 flour = mix(earth, vec3(0.17, 0.16, 0.14), smoothstep(0.35, 0.68, n3 * 0.5 + fine * 0.5) * 0.75);
		vec3 turf = mix(moss, grass, 0.35) * (0.6 + 0.4 * n3);
		float sum = dot(ya, vec4(1.0)) + dot(yb, vec4(1.0)) + dot(yc, vec3(1.0));
		vec3 yard = (earth * ya.x + cob * ya.y + slab * ya.z + sand * ya.w + soot * yb.x + straw * yb.y + sawdust * yb.z
				+ chips * yb.w + churn * yc.x + flour * yc.y + turf * yc.z) / max(sum, 0.001);
		float cover = smoothstep(0.25, 0.75, sum);
		ALBEDO = mix(ALBEDO, yard * (1.0 - 0.35 * wetness), cover);
		float wet = yc.x * puddle;
		float yr = mix(0.92 - 0.12 * ya.z, 0.16, clamp(wet, 0.0, 1.0));
		ROUGHNESS = mix(ROUGHNESS, mix(yr, min(yr, 0.35), wetness * 0.7), cover);
		vec3 yn = planar_normal(cobble_n, uv * 0.3, wnorm) * ya.y + mn * (ya.x + yb.x + yb.y + yb.z + yb.w + yc.y + yc.x * (1.0 - puddle)) + gn * yc.z
				+ normalize(vec3(wnorm.x + fn.x, wnorm.y, wnorm.z - fn.y)) * ya.z + wnorm * (ya.w + yc.x * puddle + 0.001);
		n_world = normalize(mix(n_world, normalize(yn), cover));
	}
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
}
