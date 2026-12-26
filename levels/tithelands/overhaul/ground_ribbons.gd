extends RefCounted
## Thin ground meshes laid along the roads and paths: wheel ruts, mud, worn verges and the wet strip
## of the ditch (Stage 3, docs/tithelands_overhaul/PLAN.md 3.1). Visual only, no collision, no new
## terrain: each ribbon follows the baked ground at +6 cm (growing a little with camera distance so it
## never z-fights) and is painted by one shader that works from the lateral distance to the centre line.
## The roads do not move. The ribbons are built in patches of about 40 m with a draw distance.
##
## Specs (from the data scripts' ribbons()):
##   ["road", road_index, road_half_width, span, ditch(0/1), xmin, xmax, zmin, zmax]   (a tenth entry "lane": the lane look)
##   ["path", [Vector2, ...], width]   (width = the trodden strip; the mesh is a little wider)

const R3Puddles := preload("res://levels/tithelands/overhaul/r3_ground/r3_puddles.gd")

const STEP := 1.5
const ROAD_STEP := 1.0
const PATCH := 40.0

const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float kind = 0.0;         // 0 = road, 1 = footpath
uniform float road_half = 2.75;
uniform float span = 4.2;
uniform float ditch = 0.0;
uniform float strength = 1.0;
global uniform float wetness;  // 0 dry .. 1 soaked (DayNight)

varying vec3 wpos;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

// smooth tileable value noise from a texture (256 px = 64 m at scale 1/64)
float vn(vec2 p) {
	return clamp((texture(noise_tex, p / 12.0).r - 0.5) * 1.9 + 0.5, 0.0, 1.0);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX.y += d * 0.0009;
}

void fragment() {
	float a = abs(UV.x);
	vec2 w = wpos.xz;
	float n1 = vn(w * 0.21);
	float n2 = vn(w * 0.85 + 7.0);
	float n3 = vn(w * 3.3 + 3.0);
	float edge = 1.0 - smoothstep(span - 0.9, span - 0.1, a);
	vec3 col = vec3(0.1, 0.07, 0.045);
	float alpha = 0.0;
	float rough = 0.9;
	if (kind < 0.5) {
		// worn verge: bare scuffed earth where the grass gives way, in clumps
		float verge = smoothstep(road_half - 0.3, road_half + 0.2, a + (n2 - 0.5) * 0.9);
		verge *= 1.0 - smoothstep(road_half + 0.9, road_half + 1.6, a + (n3 - 0.5) * 0.7);
		verge *= smoothstep(0.4, 0.6, n1);
		col = mix(col, vec3(0.2, 0.15, 0.09), 1.0);
		alpha = verge * 0.7;
		// body of mud down the middle, broken up
		float mud = (1.0 - smoothstep(1.3, 2.5, a + (n2 - 0.5) * 1.0)) * smoothstep(0.5, 0.72, n1 + 0.25 * n2);
		col = mix(col, vec3(0.17, 0.115, 0.07), mud);
		alpha = max(alpha, mud * 0.85);
		// the two wheel ruts, wandering a little, with gaps, darker and wet
		float wob = (vn(vec2(UV.y * 0.16, 3.0)) - 0.5) * 0.4;
		float rd = abs(a - (0.85 + wob));
		float rut = (1.0 - smoothstep(0.14, 0.42, rd)) * smoothstep(0.28, 0.5, n1 * 0.6 + n2 * 0.55);
		float wet = rut * smoothstep(0.52, 0.8, n2);
		col = mix(col, mix(vec3(0.085, 0.06, 0.04), vec3(0.028, 0.02, 0.014), wetness), rut);
		col = mix(col, vec3(0.04, 0.045, 0.05), rut * smoothstep(0.55, 0.75, n2) * smoothstep(0.45, 0.6, n3) * wetness);
		alpha = max(alpha, rut);
		rough = mix(0.92, 0.08, wet * wetness);
		// a lip of dry earth on the outer edge of each rut
		float lip = (1.0 - smoothstep(0.0, 0.16, abs(rd - 0.3))) * smoothstep(0.3, 0.55, n1 + n3 * 0.3) * (1.0 - rut);
		col = mix(col, vec3(0.2, 0.15, 0.09), lip);
		alpha = max(alpha, lip * 0.75);
		// the grassy hump between the ruts, patchy
		float hump = (1.0 - smoothstep(0.25, 0.6, a + (n2 - 0.5) * 0.4)) * smoothstep(0.3, 0.6, n1 + 0.3 * n3) * (1.0 - rut);
		col = mix(col, vec3(0.12, 0.09, 0.055), hump);
		alpha = max(alpha, hump * 0.85);
		// the ditch: a wet dark strip with slime
		if (ditch > 0.5) {
			float dd = abs(a - (road_half + 1.45));
			float dt = (1.0 - smoothstep(0.15, 0.55, dd + (n2 - 0.5) * 0.35)) * smoothstep(0.2, 0.5, n1 + 0.25);
			vec3 dcol = mix(vec3(0.035, 0.04, 0.032), vec3(0.1, 0.13, 0.055), smoothstep(0.55, 0.8, n3));
			col = mix(col, dcol, dt);
			alpha = max(alpha, dt * 0.9);
			rough = mix(rough, 0.1, dt);
		}
		// pebbles and flints worked into the earth
		float peb = step(0.9, n3);
		col = mix(col, vec3(0.06, 0.05, 0.04), peb * 0.5 * smoothstep(0.1, 0.5, alpha));
	} else {
		// a footpath: trodden pale earth, muddy in the middle, broken at the edges
		float half_w = road_half;
		float body = 1.0 - smoothstep(half_w - 0.35, half_w + 0.15, a + (n2 - 0.5) * 0.7);
		body *= smoothstep(0.18, 0.5, n1 + 0.35);
		col = mix(vec3(0.2, 0.15, 0.09), vec3(0.1, 0.085, 0.055), smoothstep(0.35, 0.8, n2) * (1.0 - smoothstep(0.0, half_w, a)));
		alpha = body * 0.78;
		float peb = step(0.9, n3);
		col = mix(col, vec3(0.08, 0.065, 0.05), peb * 0.5);
	}
	ALBEDO = col;
	ALPHA = clamp(alpha * edge * strength, 0.0, 1.0);
	ROUGHNESS = rough;
	SPECULAR = 0.45;
}
"""

const ROAD_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;

global uniform float wetness;  // 0 dry .. 1 soaked (DayNight)
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_mud : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_path : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_dirt : source_color, repeat_enable, filter_linear_mipmap;

varying vec3 wpos;
const float STONES = 1.0;   // how strongly the bedded stones show

float vn(vec2 p) {
	return clamp((texture(noise_tex, p / 12.0).r - 0.5) * 1.9 + 0.5, 0.0, 1.0);
}

float vs(vec2 p) {
	return clamp((texture(noise_tex, p / 12.0).r - 0.5) * 1.1 + 0.5, 0.0, 1.0);
}

vec2 h2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Stones trodden into the earth, about `s` metres apart: xy = which way the face leans, z = stone, w = the dark gap round it.
vec4 bedded(vec2 w, float s, float dens) {
	vec2 p = w / s;
	vec2 ip = floor(p);
	float best = 9.0;
	vec3 hit = vec3(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = ip + vec2(float(i), float(j));
			vec2 h = h2(c);
			vec2 k = h2(c + 31.7);
			if (k.x > dens) { continue; }
			vec2 d = p - c - 0.2 - 0.6 * h;
			float a = h.x * 6.283;
			vec2 q = vec2(cos(a) * d.x + sin(a) * d.y, (cos(a) * d.y - sin(a) * d.x) * (1.15 + 0.7 * k.y));
			float r = 0.16 + 0.24 * k.y * k.y + 0.05 * h.y;
			float t = atan(q.y, q.x);
			float e = length(q) / r * (1.0 + 0.13 * sin(t * 3.0 + h.y * 9.0) + 0.07 * sin(t * 5.0 + k.y * 20.0));
			if (e < best) { best = e; hit = vec3(d / r, k.y); }
		}
	}
	return vec4(hit.xy, (1.0 - smoothstep(0.7, 1.0, best)) * (0.4 + 0.6 * hit.z), 1.0 - smoothstep(0.9, 1.5, best));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// COLOR: r = groove mask, g = lowness (how deep the water would stand), b = crown mask, a = rim fade
	// UV2: x = damp shoulder band, y = how far toward the verge (0 at the road edge, 1 at the rim)
	vec2 w = wpos.xz;
	float n1 = vn(w * 0.11);
	float n2 = vn(w * 0.45 + 7.0);
	float n3 = vn(w * 2.0 + 3.0);
	float n4 = vn(w * 6.0 + 11.0);
	// the far ruts melt into the fog: no hard black rails at distance
	float far = 1.0 - smoothstep(30.0, 78.0, length(VERTEX));
	float groove = COLOR.r * far;
	float low = COLOR.g * far;
	float crown = COLOR.b;
	float damp = UV2.x;
	float verge = UV2.y;
	// Packed earth: very soft, large, low-contrast drifts of three earths (no hard blobs: nothing here is thresholded).
	float s1 = vs(w * 0.08);
	float s2 = vs(w * 0.3 + 7.0);
	float s3 = vs(w * 1.3 + 3.0);
	vec3 mud_c = texture(tex_mud, w * 0.22).rgb;
	vec3 dirt_c = texture(tex_dirt, w * 0.55).rgb;
	vec3 path_c = texture(tex_path, w * 0.1).rgb;
	vec3 col = mix(mud_c * vec3(1.1, 0.97, 0.87), dirt_c * vec3(1.1, 0.95, 0.85), s1);
	col = mix(col, path_c * vec3(0.9, 0.82, 0.76), 0.22 * s2);
	col *= 0.88 + 0.24 * s3;
	// hoof-churned patches: slightly darker, soft edged
	float patch = smoothstep(0.35, 0.9, vs(w * 0.3 + 17.0)) * (1.0 - 0.6 * crown);
	col *= 1.0 - 0.15 * patch * (0.5 + 0.5 * n4);
	// gravel speckle on the crown: tiny pale stones and flints from the painted path texture's own fine detail
	vec3 fine = texture(tex_path, w * 1.15).rgb - textureLod(tex_path, w * 1.15, 4.0).rgb;
	float sp = dot(fine, vec3(0.33));
	col += vec3(1.0, 0.95, 0.88) * sp * 1.6 * (0.4 + 0.6 * crown) * (1.0 - groove);
	// wheel ruts: ragged, uneven, a damp brown floor (never black) and a dry lip on each bank
	float gm = groove + (n4 - 0.5) * 0.4 + (n3 - 0.5) * 0.25 * (0.4 + groove);
	float cut = smoothstep(0.3, 0.55, gm);
	float deep = smoothstep(0.55, 1.0, groove + (n3 - 0.5) * 0.3);
	vec3 floor_c = mud_c * mix(vec3(0.74, 0.58, 0.44), vec3(0.5, 0.4, 0.32), wetness);
	col = mix(col, floor_c, cut * 0.9);
	col = mix(col, floor_c * mix(0.84, 0.62, wetness), cut * deep * 0.7);
	float lipm = smoothstep(0.1, 0.28, gm) * (1.0 - smoothstep(0.28, 0.48, gm));
	col += dirt_c * vec3(0.3, 0.25, 0.2) * lipm * (0.5 + 0.7 * smoothstep(0.3, 0.7, n2)) * (1.0 - 0.5 * wetness);
	// grass creeping onto the edges: tongues and tufts, strongest at the rim
	float tongue = smoothstep(0.25, 0.7, verge * (0.55 + 1.1 * n2) + (n3 - 0.5) * 0.3 * verge);
	vec3 grass_c = mix(vec3(0.075, 0.09, 0.04), vec3(0.12, 0.14, 0.06), n3);
	col = mix(col, grass_c, tongue * 0.3 * (1.0 - groove));
	// keep the earth muted and cool so it sits with the terrain at night
	float lum = dot(col, vec3(0.33, 0.34, 0.33));
	col = mix(vec3(lum), col, 0.62) * 0.8;
	// brown earth, not mauve: older, darker drifts and paler dry ones a few metres across
	col *= mix(vec3(0.74, 0.7, 0.6), vec3(1.0, 0.96, 0.84), smoothstep(0.25, 0.75, s1 * 0.5 + s2 * 0.5));
	// stones trodden into the surface, thickest on the crown and along the edges, close to you only
	vec2 lean = vec2(0.0);
	float near = 1.0 - smoothstep(14.0, 30.0, length(VERTEX));
	if (near > 0.01) {
		float bed = smoothstep(0.4, 0.75, s2 * 0.55 + s3 * 0.45) * (1.0 - 0.75 * cut) * (1.0 - tongue);
		vec2 rough_w = w + (vec2(n4, vn(w * 6.0 + 41.0)) - 0.5) * 0.035;   // chipped outlines
		vec4 big = bedded(rough_w, 0.23, 0.42 * bed + 0.03);
		vec4 small = bedded(rough_w + 4.3, 0.105, 0.6 * bed + 0.12);
		vec4 st = big.z > 0.02 ? big : small;
		float gap = max(big.w, 0.7 * small.w) * near;
		col *= 1.0 - 0.3 * gap * STONES;
		vec3 stone_c = mix(vec3(0.055, 0.049, 0.04), vec3(0.115, 0.107, 0.089), n4 * 0.6 + n3 * 0.4) * (0.75 + 9.0 * max(sp, -0.05));
		stone_c = mix(stone_c, col, 0.55 * smoothstep(0.4, 0.75, n2 * 0.4 + n4 * 0.6));   // half of them wear a skin of mud
		col = mix(col, stone_c * (1.0 - 0.35 * wetness), st.z * near * 0.85 * STONES);
		lean = st.xy * st.z * near * STONES;
	}
	// damp shoulders: a darker band 1-2 m along each side, darker still when it rains
	col *= 1.0 - damp * (0.1 + 0.32 * wetness);
	float wet = wetness;
	col *= 1.0 - 0.3 * wet * (0.4 + 0.6 * max(cut, patch * 0.5));
	float rough = mix(0.95 + 0.04 * cut, 0.6, wet * (0.3 + 0.5 * max(groove, damp)));
	// the wheel ruts hold the damp even in dry weather
	float seep = cut * smoothstep(0.35, 0.8, groove + (n3 - 0.5) * 0.5);
	col *= 1.0 - 0.22 * seep;
	rough = mix(rough, 0.5, seep * 0.8);
	// uneven pools: the deepest spots fill first, only when it rains; joining up when soaked
	float pn = clamp(0.5 * vn(w * 1.3 + 31.0) + 0.5 * vn(w * 0.45 + 5.0), 0.0, 1.0);
	float level = 1.75 - 1.3 * max(wet, 0.4);
	float amount = low * (0.5 + 1.0 * pn) + 0.25 * (n3 - 0.5);
	float water = smoothstep(level, level + 0.2, amount);
	vec3 nmap = vec3(0.5, 0.5, 1.0);
	if (water > 0.01) {
		vec2 t = TIME * vec2(0.012, 0.009);
		float r1 = texture(noise_tex, w * 0.9 + t).r;
		float r2 = texture(noise_tex, w * 0.9 + vec2(0.37, 0.11) - t).r;
		nmap = vec3(0.5 + (r1 - 0.5) * 0.5 * wet, 0.5 + (r2 - 0.5) * 0.5 * wet, 1.0);
		col = mix(col, mix(vec3(0.16, 0.115, 0.08), vec3(0.075, 0.062, 0.052), wet), water * 0.9);
		rough = mix(rough, mix(0.55, 0.07, wet), water);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = mix(mix(0.15, 0.4, seep), 0.5, water);
	if (water > 0.01) {
		NORMAL_MAP = nmap;
		NORMAL_MAP_DEPTH = 1.0;
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(lean.x, 0.0, lean.y, 0.0)).xyz * 0.55 * (1.0 - water));
	ALPHA = COLOR.a * (1.0 - 0.55 * tongue);
}
"""

## Round 6 (audit weakness 9): Mill Lane is a lane, not the Tithe Road. Same ground-hugging ribbon, but browner and
## darker, one pair of narrow ruts (no third track, no merging), a little grass up the middle, no raised crown or
## shoulder (it sits into the ground), and the rims feathered out over about 2.5 m instead of a hard edge. Built from
## ROAD_SHADER by exact line swaps so the Tithe Road's own look cannot drift (every swap is asserted).
static func _lane_shader_code() -> String:
	var swaps := [
		["const float STONES = 1.0;", "const float STONES = 0.55;"],
		["varying vec3 wpos;", "varying vec3 wpos;\nuniform float lane_span = 3.8;"],
		["vec3 col = mix(mud_c * vec3(1.1, 0.97, 0.87), dirt_c * vec3(1.1, 0.95, 0.85), s1);", "vec3 col = mix(mud_c * vec3(0.8, 0.72, 0.58), dirt_c * vec3(0.8, 0.7, 0.55), s1);"],
		["col = mix(col, path_c * vec3(0.9, 0.82, 0.76), 0.22 * s2);", "col = mix(col, path_c * vec3(0.9, 0.82, 0.76), 0.08 * s2);"],
		["sp * 1.6 * (0.4 + 0.6 * crown)", "sp * 0.22 * (0.4 + 0.6 * crown)"],
		["col = mix(col, grass_c, tongue * 0.3 * (1.0 - groove));", "col = mix(col, grass_c, tongue * 0.3 * (1.0 - groove));\n\t// a little grass up the middle between the ruts, in patches\n\tfloat midg = (1.0 - smoothstep(0.1, 0.55, abs(UV.x) + (n3 - 0.5) * 0.45)) * smoothstep(0.32, 0.62, n2 + 0.3 * n3) * (1.0 - groove);\n\tcol = mix(col, vec3(0.06, 0.07, 0.035) * (0.8 + 0.5 * n4), midg * 0.75);"],
		["col *= mix(vec3(0.74, 0.7, 0.6), vec3(1.0, 0.96, 0.84), smoothstep(0.25, 0.75, s1 * 0.5 + s2 * 0.5));", ""],
		["col = mix(vec3(lum), col, 0.62) * 0.8;", "col = mix(vec3(lum), col, 0.42) * vec3(1.0, 0.88, 0.68) * 0.7;"],
		["ALPHA = COLOR.a * (1.0 - 0.55 * tongue);", "float feather = 1.0 - smoothstep(lane_span * 0.32 + (n3 - 0.5) * 0.9, lane_span, abs(UV.x));\n\tALPHA = COLOR.a * feather * (1.0 - 0.4 * tongue);"],
	]
	var code := ROAD_SHADER
	for sw: Array in swaps:
		assert(code.contains(sw[0]), "lane shader swap not found: " + String(sw[0]))
		code = code.replace(sw[0], sw[1])
	return code


static var _shader: Shader
static var _road_mat: ShaderMaterial
static var _lane_mat: ShaderMaterial
static var _noise: ImageTexture


static func _noise_texture() -> ImageTexture:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.seed = 8812
		f.frequency = 0.02
		f.fractal_octaves = 3
		var img := f.get_seamless_image(256, 256, false)
		img.convert(Image.FORMAT_RGBA8)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


static func _material(kind: float, road_half: float, span: float, ditch: float) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("noise_tex", _noise_texture())
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("road_half", road_half)
	m.set_shader_parameter("span", span)
	m.set_shader_parameter("ditch", ditch)
	return m


static func _road_material() -> ShaderMaterial:
	if _road_mat == null:
		var sh := Shader.new()
		sh.code = ROAD_SHADER
		_road_mat = ShaderMaterial.new()
		_road_mat.shader = sh
		_road_mat.set_shader_parameter("noise_tex", _noise_texture())
		_road_mat.set_shader_parameter("tex_mud", load("res://assets/textures_painted/mud/color.png"))
		_road_mat.set_shader_parameter("tex_path", load("res://assets/textures_painted/path/color.png"))
		_road_mat.set_shader_parameter("tex_dirt", load("res://assets/textures_painted/dirt_dark/color.png"))
	return _road_mat


static func _lane_material(span: float) -> ShaderMaterial:
	if _lane_mat == null:
		var sh := Shader.new()
		sh.code = _lane_shader_code()
		_lane_mat = ShaderMaterial.new()
		_lane_mat.shader = sh
		_lane_mat.set_shader_parameter("noise_tex", _noise_texture())
		_lane_mat.set_shader_parameter("tex_mud", load("res://assets/textures_painted/mud/color.png"))
		_lane_mat.set_shader_parameter("tex_path", load("res://assets/textures_painted/path/color.png"))
		_lane_mat.set_shader_parameter("tex_dirt", load("res://assets/textures_painted/dirt_dark/color.png"))
		_lane_mat.set_shader_parameter("lane_span", span)
	return _lane_mat


## Build every ribbon in `specs` under `parent`. Returns [ribbon nodes, triangles].
static func build(terrain: ZoneTerrain, parent: Node3D, specs: Array) -> Array:
	var nodes := 0
	var tris := 0
	for s in specs:
		var line: PackedVector2Array
		var mat: ShaderMaterial
		var span := 0.0
		var closed_filter := Rect2(-1e6, -1e6, 2e6, 2e6)
		if s[0] == "road":
			var road_index: int = s[1]
			if terrain.roads.size() <= road_index:
				continue
			line = terrain.roads[road_index]
			span = float(s[3])
			mat = _lane_material(span) if (s.size() > 9 and s[9] == "lane") else _road_material()
			closed_filter = Rect2(float(s[5]), float(s[7]), float(s[6]) - float(s[5]), float(s[8]) - float(s[7]))
		else:
			line = PackedVector2Array(s[1])
			var wide := float(s[2])
			span = wide * 0.5 + 1.2
			mat = _material(1.0, wide * 0.5, span, 0.0)
		var is_road: bool = s[0] == "road"
		var is_lane: bool = is_road and s.size() > 9 and s[9] == "lane"
		var pts := _resample(line, closed_filter, ROAD_STEP if is_road else STEP)
		for run in pts:
			var r: Array = _road_mesh(terrain, run as PackedVector2Array, float(s[2]), span, float(s[4]) > 0.5, closed_filter, is_lane) if is_road else _mesh(terrain, run as PackedVector2Array, span)
			if r[0] == null:
				continue
			var mi := MeshInstance3D.new()
			mi.name = "Ribbon_%d" % nodes
			mi.mesh = r[0]
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 95.0
			mi.visibility_range_end_margin = 15.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			mi.custom_aabb = (r[0] as ArrayMesh).get_aabb().grow(0.5)
			parent.add_child(mi)
			nodes += 1
			tris += int(r[1])
	# round 3: rain pools in the terrain hollows (one draw call, filled by the global wetness)
	if terrain.get("land") != null and terrain.land.has_method("relief_apply") and terrain.land.get("tithe_relief"):
		nodes += 1
		R3Puddles.build(terrain, parent)
	return [nodes, tris]


## The terrain mesh's own height at a point: the higher of the two ways its square can be split into triangles.
static func _drawn_height(terrain: ZoneTerrain, q: Vector2) -> float:
	var half := terrain.size * 0.5
	var f := (q + Vector2(half, half)) / terrain.cell
	var i := f.floor()
	var u := f.x - i.x
	var w := f.y - i.y
	var at := i * terrain.cell - Vector2(half, half)
	var h00 := terrain.height_at(at.x, at.y)
	var h10 := terrain.height_at(at.x + terrain.cell, at.y)
	var h01 := terrain.height_at(at.x, at.y + terrain.cell)
	var h11 := terrain.height_at(at.x + terrain.cell, at.y + terrain.cell)
	var one := h00 + u * (h10 - h00) + w * (h11 - h10) if u > w else h00 + w * (h01 - h00) + u * (h11 - h01)
	var two := h00 + u * (h10 - h00) + w * (h01 - h00) if u + w < 1.0 else h11 + (1.0 - u) * (h01 - h11) + (1.0 - w) * (h10 - h11)
	return maxf(one, two)


## The points of a line every STEP metres, split into runs of about PATCH metres (and wherever the
## line leaves the rectangle `inside`).
static func _resample(line: PackedVector2Array, inside: Rect2, step: float = STEP) -> Array:
	var out: Array = []
	var run := PackedVector2Array()
	var acc := 0.0
	var carry := 0.0
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var len := a.distance_to(b)
		if len < 0.001:
			continue
		var t := -carry
		while t + step <= len + 0.0001:
			t += step
			var p := a.lerp(b, t / len)
			if inside.has_point(p):
				if run.size() > 0 and acc >= PATCH:
					run.append(p)
					out.append(run)
					run = PackedVector2Array()
					acc = 0.0
				run.append(p)
				acc += step
			elif run.size() > 1:
				out.append(run)
				run = PackedVector2Array()
				acc = 0.0
			else:
				run = PackedVector2Array()
				acc = 0.0
		carry = len - t
		if carry < 0.0:
			carry = 0.0
	if run.size() > 1:
		out.append(run)
	return out


## One ribbon mesh along `run`, `span` metres to each side of the line (a footpath: `span` is its width,
## so it is built half that to each side). UV.x = signed distance from the centre, UV.y = distance along.
static func _mesh(terrain: ZoneTerrain, run: PackedVector2Array, span: float) -> Array:
	if run.size() < 2:
		return [null, 0]
	var half := span
	var cols := maxi(4, int(ceil(half * 2.0 / 0.7)))
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var along := 0.0
	for i in run.size():
		var p := run[i]
		var dir: Vector2
		if i == 0:
			dir = run[1] - run[0]
		elif i == run.size() - 1:
			dir = run[i] - run[i - 1]
		else:
			dir = run[i + 1] - run[i - 1]
		dir = dir.normalized()
		var nrm := Vector2(-dir.y, dir.x)
		if i > 0:
			along += run[i].distance_to(run[i - 1])
		for c in cols + 1:
			var lat := lerpf(-half, half, float(c) / cols)
			var q := p + nrm * lat
			verts.append(Vector3(q.x, terrain.height_at(q.x, q.y) + 0.11, q.y))
			uvs.append(Vector2(lat, along))
	for i in run.size() - 1:
		for c in cols:
			var a := i * (cols + 1) + c
			var b := a + 1
			var d := a + cols + 1
			var e := d + 1
			idx.append_array([a, b, e, a, e, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return [m, idx.size() / 3]


## A real 3D road: raised muddy shoulders and crown, two wandering wheel grooves (8-12 cm deep, they fade,
## merge and deepen at the junction), and for the Tithe Road a wet ditch strip. Built UP over the baked
## ground (the groove bottoms stay 3 cm above it), tapering to nothing (hashed alpha) at the rim and at the
## ends. Vertex colour: r groove, g lowness (water stands there when it rains), b crown, a rim fade.
static func _road_mesh(terrain: ZoneTerrain, run: PackedVector2Array, half: float, span: float, ditch: bool, bounds: Rect2, lane := false) -> Array:
	if run.size() < 2:
		return [null, 0]
	var lat: Array = []
	var l := 0.0
	while l <= span + 0.001:
		lat.append(minf(l, span))
		l += 0.12 if l < 1.7 else 0.4
	var cols: Array = []
	for i in range(lat.size() - 1, 0, -1):
		cols.append(-float(lat[i]))
	for v in lat:
		cols.append(float(v))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := cols.size()
	var noise := FastNoiseLite.new()
	noise.seed = 3131
	noise.frequency = 0.045
	var noise2 := FastNoiseLite.new()
	noise2.seed = 977
	noise2.frequency = 0.012
	var brk := FastNoiseLite.new()
	brk.seed = 5531
	brk.frequency = 0.045
	var along := 0.0
	for i in run.size():
		var p := run[i]
		var dir: Vector2
		if i == 0:
			dir = run[1] - run[0]
		elif i == run.size() - 1:
			dir = run[i] - run[i - 1]
		else:
			dir = run[i + 1] - run[i - 1]
		dir = dir.normalized()
		var nrm := Vector2(-dir.y, dir.x)
		if i > 0:
			along += run[i].distance_to(run[i - 1])
		# Ruts, round 3: depth and width wander, each rut breaks every 8-20 m on its own, the two drift apart
		# and merge into one wide track, and a faint third track (the hoof line) comes and goes in the middle.
		var df := clampf(0.6 + 0.8 * noise2.get_noise_2d(p.x, p.y) + 0.3 * noise.get_noise_2d(p.x * 2.0, p.y * 2.0), 0.1, 1.0)
		if p.y > 100.0 and p.y < 124.0 and absf(p.x) < 12.0:
			df = minf(1.0, df + 0.3)
		var merge := smoothstep(0.35, 0.65, brk.get_noise_2d(p.x * 0.5 + 300.0, p.y * 0.7))     # 0 apart .. 1 merged
		var apart := 0.78 + 0.34 * noise.get_noise_2d(p.x * 0.5 + 20.0, p.y * 0.5)
		if lane:   # one pair of narrow ruts, a cart's width apart, never merging
			merge = 0.0
			apart = 0.7 + 0.1 * noise.get_noise_2d(p.x * 0.5 + 20.0, p.y * 0.5)
		var gl := apart * (1.0 - 0.6 * merge) + 0.18 * noise.get_noise_2d(p.x * 0.8, p.y * 0.8 + 50.0)
		var gr := apart * (1.0 - 0.6 * merge) + 0.18 * noise.get_noise_2d(p.x * 0.8 + 90.0, p.y * 0.8)
		var gw := (0.3 + 0.14 * noise2.get_noise_2d(p.x * 3.0, p.y * 3.0)) * (1.0 + 0.5 * merge)
		if lane:
			gw = 0.19 + 0.05 * noise2.get_noise_2d(p.x * 3.0, p.y * 3.0)
		# per-rut continuity: 1 where the rut runs, fading in the gaps (roughly 8-20 m apart). Round 7: never quite gone on the
		# Tithe Road, so two worn tracks always lead the eye on toward the castle.
		var worn := 0.0 if lane else 0.62
		var run_l := lerpf(worn, 1.0, smoothstep(-0.1, 0.3, brk.get_noise_2d(p.x * 0.9, p.y * 1.0)))
		var run_r := lerpf(worn, 1.0, smoothstep(-0.1, 0.3, brk.get_noise_2d(p.x * 0.9 + 77.0, p.y * 1.0 + 40.0)))
		var third := 0.5 * smoothstep(0.15, 0.55, brk.get_noise_2d(p.x * 0.7 + 150.0, p.y * 1.1))
		if lane:
			third = 0.0
		var c3 := 0.2 * noise.get_noise_2d(p.x * 0.6 + 5.0, p.y * 0.6)
		var edge := minf(minf(p.x - bounds.position.x, bounds.end.x - p.x), minf(p.y - bounds.position.y, bounds.end.y - p.y))
		var endfade := smoothstep(0.0, 4.0, edge)
		for c in n:
			var lt: float = cols[c]
			var a := absf(lt)
			var gc := gl if lt < 0.0 else gr
			var rrun := run_l if lt < 0.0 else run_r
			var gm := exp(-pow((a - gc) / gw, 2.0)) * rrun
			gm = maxf(gm, third * exp(-pow((lt - c3) / 0.2, 2.0)) * (0.7 + 0.3 * df))   # the faint third track
			if a < 0.3:
				gm = maxf(gm, 0.2 * df * (1.0 - a / 0.3) * (0.5 + noise.get_noise_2d(p.x * 3.0, p.y * 3.0)))  # the hoof-worn middle dips a little
			var shoulder := (0.0 if lane else 0.04) * (1.0 - smoothstep(half - 1.0, span, a))
			# a low lip of thrown-up earth on the outer bank of each groove (the crown stays within +0.08 m)
			var lipr := 0.02 * df * rrun * exp(-pow((a - (gc + gw * 1.3)) / (gw * 0.55), 2.0))
			var y := 0.018 + shoulder + lipr + 0.012 * (1.0 - smoothstep(0.0, 0.5, a)) - 0.065 * df * gm
			if lane:   # sits into the ground: no crown, a flat film just above the terrain, the ruts only a shade lower
				y = 0.016 + 0.4 * lipr - 0.012 * df * gm
			var lowness := df * gm
			if ditch:
				var dit := exp(-pow((a - (half + 1.5)) / 0.55, 2.0))
				y -= 0.03 * dit
				lowness = maxf(lowness, 0.95 * dit * (0.7 + 0.3 * (noise.get_noise_2d(p.x * 2.0, p.y * 2.0) + 1.0) * 0.5))
			y = maxf(y, 0.016 + (0.0 if lane else 0.03) * smoothstep(half + 0.5, span, a))   # the rim sits a little proud so it never half-buries in the terrain mesh
			var q := p + nrm * lt
			var rim := (1.0 - smoothstep(span - 0.8, span - 0.05, a)) * endfade
			var damp := smoothstep(half - 0.4, half + 0.4, a) * (1.0 - smoothstep(half + 1.4, half + 2.3, a))
			var toward := smoothstep(half + 0.2, span - 0.3, a)
			st.set_uv(Vector2(lt, along))
			st.set_uv2(Vector2(damp, toward))
			st.set_color(Color(clampf(gm * clampf(df * 1.6, 0.0, 1.0), 0.0, 1.0), clampf(lowness, 0.0, 1.0), 1.0 - smoothstep(0.1, 0.7, a), rim))
			# Sit just clear of the ground's bumps: the terrain mesh's own triangles bulge above the interpolated height
			# on the curved ditch and shoulders, and poked through as flat green patches. Only the bend of the ground
			# counts, not its slope (the middle of two opposite points), or on a hillside the road floats and hides your boots.
			var gy := terrain.height_at(q.x, q.y)
			for o: Vector2 in [Vector2(0.5, 0.0), Vector2(0.0, 0.5)]:
				gy = maxf(gy, (terrain.height_at(q.x + o.x, q.y + o.y) + terrain.height_at(q.x - o.x, q.y - o.y)) * 0.5)
			var floor_y := _drawn_height(terrain, q) + 0.035   # the ruts never cut below the grass
			st.add_vertex(Vector3(q.x, maxf(gy + y, floor_y), q.y))
	for i in run.size() - 1:
		for c in n - 1:
			var a := i * n + c
			var b := a + 1
			var d := a + n
			var e := d + 1
			for k in [a, e, b, a, d, e]:
				st.add_index(k)
	st.generate_normals()
	var m := st.commit()
	return [m, run.size() * (n - 1) * 2]
