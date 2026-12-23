shader_type spatial;
// Realistic old oak for the chests (game/world/chest_models.gd), on the photo scan in assets/textures/wood.
// The mesh gives every face:
//   UV       metres along the grain (x) and across it (y); on end grain, metres from the tree's heart
//   UV2      x = height above the floor in metres, y = a random number for the board
//   CUSTOM0  position on the face from its middle (xy) and its half size (zw), for edges, knots and cracks
//   COLOR    rgb = tint (0.5 = neutral), or the paint colour; a = 1 side grain, 0.5 end grain, 0 painted
uniform sampler2D scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 0.8;          // one scan covers this many metres
uniform vec3 oak_dark : source_color = vec3(0.125, 0.092, 0.066);
uniform vec3 oak_mid : source_color = vec3(0.285, 0.215, 0.153);
uniform vec3 oak_light : source_color = vec3(0.370, 0.288, 0.210);
uniform vec3 oak_grey : source_color = vec3(0.330, 0.307, 0.270);
uniform float bump = 0.38;

#include "res://game/world/chest_grime.gdshaderinc"

varying vec3 op;             // position and facing, for the dirt
varying float up;
varying vec4 face;
varying flat float board;   // flat: the smallest wobble in it would change every random number below

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 3.1) * 0.15;
}

void vertex() {
	face = CUSTOM0;
	board = UV2.y;
	op = VERTEX;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	bool is_end = COLOR.a > 0.25 && COLOR.a < 0.75;
	bool painted = COLOR.a < 0.25;
	float seed = board;
	vec2 uv = UV;
	vec2 tilt = vec2(0.0);     // the surface's slope along the grain (x) and across it (y, up)
	float rough;
	float cavity = 1.0;
	float ridge;               // 0 in the soft grain, 1 on the hard ridges
	vec3 col;
	float px = max(fwidth(UV.x), fwidth(UV.y));   // metres a pixel covers: fine detail fades out with distance

	if (is_end) {
		// End grain: growth rings round the heart, fine pores, drying cracks along the rays.
		float r = length(uv) + (fbm(uv * 14.0 + seed * 50.0) - 0.5) * 0.02;
			float ring = fract(r * 120.0 + noise(vec2(r * 40.0, seed * 9.0)) * 1.5);
		ring = mix(smoothstep(0.0, 0.75, ring) * (1.0 - smoothstep(0.85, 1.0, ring)), 0.5, smoothstep(0.002, 0.006, px));
		float years = noise(vec2(r * 45.0, seed * 23.0));     // fat and lean years: broad bands, seen from afar
		float pores = mix(noise(uv * 900.0), 0.5, smoothstep(0.0004, 0.0015, px));
		ridge = ring;
		col = mix(oak_dark, oak_light, 0.2 + 0.25 * ring + 0.3 * years + 0.1 * pores);
		col *= mix(0.75, 1.0, smoothstep(0.02, 0.12, r));
		float crack = 0.0;
		for (int i = 0; i < 5; i++) {
			float ca = 6.2832 * (float(i) + hash(vec2(seed * 31.0, float(i)))) / 5.0 + (noise(vec2(r * 30.0, float(i) * 5.0)) - 0.5) * 0.12;
			vec2 dir = vec2(cos(ca), sin(ca));
			float along = dot(uv, dir);
			float reach = mix(0.08, 0.3, hash(vec2(seed * 47.0, float(i) + 9.0)));
			float w = 0.0022 * smoothstep(0.0, 0.03, along) * (1.0 - smoothstep(reach * 0.4, reach, along));
			crack = max(crack, step(0.0001, w) * (1.0 - smoothstep(w * 0.5, w + px, abs(dot(uv, vec2(-dir.y, dir.x))))));
		}
		cavity *= 1.0 - 0.8 * crack;
		tilt += vec2(ring - 0.5, pores - 0.5) * 0.25;
		rough = 0.95;
	} else {
		// A knot on some boards: the grain flows round it.
		float knot = 0.0;
		if (min(face.z, face.w) > 0.05 && face.w < 5.0 && hash(vec2(seed * 91.0, 2.0)) > 0.35) {
			vec2 k = vec2((hash(vec2(seed * 37.0, 5.0)) - 0.5) * 1.5 * face.z, (hash(vec2(seed * 53.0, 8.0)) - 0.5) * 1.1 * face.w);
			float kr = mix(0.010, 0.020, hash(vec2(seed * 71.0, 1.0)));
			vec2 d = (face.xy - k) * vec2(0.6, 1.0);
			d += (vec2(noise(face.xy * 60.0), noise(face.xy * 60.0 + 9.0)) - 0.5) * 0.006;
			float q = length(d) / kr;
			uv.y += sign(d.y) * kr * 0.9 * exp(-q * q * 0.18);
			knot = 1.0 - smoothstep(0.75, 1.25, q);
			cavity *= 1.0 - 0.55 * (smoothstep(0.75, 1.0, q) * (1.0 - smoothstep(1.0, 1.5, q)));
			cavity *= mix(1.0, 0.55 + 0.3 * sin(q * 16.0), knot);
		}
		uv.y += (noise(uv * vec2(2.5, 6.0)) - 0.5) * 0.012;
		vec2 st = uv / tile_m;
		float l = dot(texture(scan, st).rgb, vec3(0.35, 0.4, 0.25));
		ridge = smoothstep(0.012, 0.075, l);
		col = mix(oak_dark, oak_mid, 0.55 + 0.45 * smoothstep(0.0, 0.7, ridge));
		col = mix(col, oak_light, smoothstep(0.6, 1.0, ridge) * 0.35);
		vec3 n = texture(scan_normal, st).xyz * 2.0 - 1.0;
		tilt += n.xy * bump;
		rough = mix(0.68, 0.95, texture(scan_rough, st).r);
		// Oak's open pores: short dark hairlines along the grain.
		float pore = noise(uv * vec2(55.0, 1100.0)) * noise(uv * vec2(24.0, 480.0) + 4.0);
		cavity *= 1.0 - 0.3 * smoothstep(0.38, 0.62, pore) * (1.0 - smoothstep(0.0006, 0.002, px));
		// Drying cracks: thin splits that open and close along the grain.
		for (int i = 0; i < 2; i++) {
			float fi = float(i);
			float cy = (hash(vec2(seed * 29.0, 11.0 + fi)) - 0.5) * 1.5 * min(face.w, 0.3);
			cy += (noise(vec2(face.x * 9.0, seed * 40.0 + fi)) - 0.5) * 0.016 + (noise(vec2(face.x * 70.0, seed * 60.0)) - 0.5) * 0.003;
			float open = smoothstep(0.5, 0.8, noise(vec2(face.x * 3.2 + seed * 80.0, fi * 7.0)));
			float dy = face.y - cy;
			float w = 0.0026 * open;
			float c = open * (1.0 - smoothstep(w * 0.4, w + px, abs(dy)));
			cavity *= 1.0 - 0.85 * c;
			tilt.y -= sign(dy) * open * 0.5 * (1.0 - smoothstep(0.0, w * 2.5 + 0.0001, abs(dy)));
		}
		col = mix(col, oak_dark * 0.75, knot * 0.8);
	}

	float broad = fbm(face.xy * 5.0 + seed * 20.0);
	if (painted) {
		// Old limewash-and-ochre paint: worn off the ridges, the edges and wherever hands went.
		vec2 e = face.zw - abs(face.xy);
		float hold = 0.62 + (broad - 0.5) * 1.5 - ridge * 0.38 + (noise(uv * vec2(18.0, 160.0)) - 0.5) * 0.3;
		hold *= smoothstep(0.0, 0.022, min(e.x, e.y));
		float paint = smoothstep(0.34, 0.44, hold) * mix(0.55, 1.0, cavity);
		vec3 pc = pow(COLOR.rgb, vec3(2.2)) * mix(0.10, 0.24, broad);
		col = mix(col * 0.9, pc, paint * 0.88);
		rough = mix(rough, 0.92, paint);
	} else {
		col *= COLOR.rgb * 2.0;
		col *= mix(0.78, 1.14, broad);
		// Dry, silvered wood in patches.
		float grey = smoothstep(0.5, 0.75, fbm(face.xy * vec2(3.0, 9.0) + seed * 33.0));
		col = mix(col, oak_grey * dot(col, vec3(0.3, 0.5, 0.2)) * 3.4, grey * 0.5);
	}

	// Worn, rounded edges: the light catches them, and hands have rubbed them paler and smoother.
	vec2 ed = face.zw - abs(face.xy);
	float bev = 0.005 + 0.006 * noise(face.xy * 28.0 + seed * 12.0);
	vec2 rim = 1.0 - smoothstep(vec2(0.0), vec2(bev), ed);
	tilt += sign(face.xy) * rim * 0.75;
	float worn = max(rim.x, rim.y);
	col = mix(col, col * 1.3 + oak_light * 0.03, worn * 0.35 * noise(face.xy * 19.0 + seed * 5.0));
	rough -= worn * 0.12;

	// Centuries of dirt. Greasy black blotches and old spills:
	float fade = 1.0 - smoothstep(0.003, 0.012, length(fwidth(op)));
	float blotch = smoothstep(0.46, 0.72, fbm3(op * 5.5 + seed * 9.0) + (noise3(op * 48.0) - 0.5) * 0.2);
	col *= mix(vec3(1.0), vec3(0.48, 0.44, 0.39), blotch * 0.75);
	// Muck packed into the joints, under the edges and into every crack:
	float joint = 1.0 - smoothstep(0.0, 0.035, min(ed.x, ed.y) + (noise3(op * 40.0) - 0.5) * 0.03);
	col = mix(col, vec3(0.022, 0.017, 0.012), clamp(joint * 0.65 + (1.0 - cavity) * 0.5, 0.0, 0.85) * (1.0 - worn * 0.5));
	// Runs of water stain down the upright faces:
	float run = smoothstep(0.55, 0.8, noise3(vec3(op.x * 38.0, op.y * 3.0, op.z * 38.0))) * (1.0 - abs(up));
	col *= 1.0 - 0.35 * run;
	// Grit and fly specks:
	col *= 1.0 - 0.55 * smoothstep(0.68, 0.82, noise3(op * 210.0)) * fade;
	// Fine knife nicks and scratches, a little paler than the dirty skin:
	vec2 sc = mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92)) * face.xy;
	float scratch = smoothstep(0.80, 0.88, noise(sc * vec2(24.0, 520.0) + seed * 70.0)) * fade;
	col = mix(col, oak_light * 0.8, scratch * 0.45);
	// Grey-brown dust lying on whatever faces up:
	float dust = smoothstep(0.55, 0.95, up) * smoothstep(0.32, 0.72, fbm3(op * 9.0 + 3.0));
	col = mix(col, vec3(0.085, 0.072, 0.056), dust * 0.4);
	rough = mix(rough, 0.97, max(dust, blotch * 0.3));
	// Damp rot and dried mud creeping up from the floor.
	float low = UV2.x + (fbm3(op * 14.0 + 21.0) - 0.5) * 0.2;
	col *= mix(vec3(1.0), vec3(0.45, 0.42, 0.36), 1.0 - smoothstep(0.03, 0.30, low));
	float mud = (1.0 - smoothstep(0.0, 0.17, low)) * smoothstep(0.30, 0.75, fbm3(op * 31.0 + noise3(op * 70.0) * 1.6));
	col = mix(col, vec3(0.052, 0.040, 0.027), mud * 0.7);
	rough = mix(rough, 1.0, mud);

	ALBEDO = col * cavity;
	ROUGHNESS = clamp(rough, 0.5, 1.0);
	SPECULAR = 0.28;
	AO = mix(1.0, cavity, 0.6);
	NORMAL = normalize(NORMAL + normalize(TANGENT) * tilt.x + normalize(BINORMAL) * tilt.y);
}
