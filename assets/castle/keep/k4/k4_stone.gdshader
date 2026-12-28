shader_type spatial;
// The Throne Hall's masonry (game/world/keep/k4_make.gd builds the shapes). One material for all of it: UV in metres, and per point
// COLOR = old paint (a: 0 bare stone, 0.5 paint, 1 gilding), UV2.x = how clean the stone is there (0 deep in a cut .. 1),
// UV2.y = what the face is: 0 one stone, 1 stones set along UV.y (ribs, arches, shafts), 2 squared blocks, 3 limewash sown
// with painted flowers, 4 the gallery's back wall, lit by the candle at UV (0, 0).

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tile = 1.4;
uniform float paint_left : hint_range(0.0, 1.0) = 0.72;
uniform float shine = 0.35;   // what the gilding seems to reflect
uniform float candle = 1.0;

uniform vec3 home = vec3(0.0);   // where the castle stands in the world (keep_floors.gd)
varying vec3 wp;
varying flat float mode;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - home;
	mode = floor(UV2.y + 0.5);
}

float h1(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void fragment() {
	vec2 p = UV;
	vec2 wide = max(fwidth(p), vec2(1e-5));
	vec3 big = texture(macro, (wp.xy + wp.zz * vec2(0.73, 0.31)) / 6.1).rgb;
	vec3 mid = texture(macro, (wp.zy + wp.xx * vec2(0.61, 0.27)) / 1.7).rgb;
	vec3 col = mix(textureLod(stone, p / tile, 9.0).rgb, texture(stone, p / tile).rgb, 0.62);
	col = mix(vec3(dot(col, vec3(0.34))), col, 0.45) * tint;
	vec3 nm = vec3(texture(stone_n, p / tile).xy * 2.0 - 1.0, 0.0);
	float joint = 0.0;   // 1 in a joint
	vec2 lip = vec2(0.0);
	float who = 0.5;
	if (mode == 1.0) {
		float l = 0.58;
		float c = p.y / l;
		float d = abs(fract(c) - 0.5);
		d = (0.5 - d) * l;
		joint = (1.0 - smoothstep(0.004, 0.004 + max(0.006, wide.y), d)) * clamp(0.012 / wide.y, 0.0, 1.0);
		who = h1(vec2(floor(c), 3.0));
	} else if (mode == 2.0 || mode == 3.0) {
		vec2 s = vec2(0.92, 0.40);
		// Courses of different heights and stones of different lengths, as they came from the quarry.
		float up = p.y + 0.085 * sin(p.y * 4.7) + 0.05 * sin(p.y * 7.9 + 1.7);
		float row = floor(up / s.y);
		s.x *= mix(0.62, 1.38, h1(vec2(row, 19.0)));
		vec2 q = vec2(p.x / s.x + h1(vec2(row, 7.0)), up / s.y);
		q.x += 0.17 * sin(floor(q.x) * 2.4 + row) * smoothstep(0.0, 0.5, fract(q.x)) * smoothstep(1.0, 0.5, fract(q.x));
		vec2 f = fract(q);
		vec2 e = min(f, 1.0 - f) * s;
		vec2 a = max(vec2(0.007), wide);
		vec2 j = (1.0 - smoothstep(vec2(0.004), vec2(0.004) + a, e)) * clamp(0.012 / wide, 0.0, 1.0);
		joint = max(j.x, j.y);
		who = h1(floor(q));
		lip = -sign(f - 0.5) * -(1.0 - smoothstep(0.006, 0.03, e)) * 0.5;
	}
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	float kind = COLOR.a;
	col *= mix(0.74, 1.22, smoothstep(0.25, 0.75, big.r)) * mix(vec3(1.05, 1.0, 0.92), vec3(0.94, 1.0, 1.05), smoothstep(0.3, 0.7, big.b));
	col *= mix(0.86, 1.12, who);
	float grey = dot(col, vec3(0.34));
	float flake = smoothstep(-0.05, 0.10, paint_left - mix(mid.g, big.g, 0.35) + 0.12 * (1.0 - UV2.x));
	if (mode == 3.0) {
		// Limewash sown with small painted flowers, red and ochre by turns; the wall's own stones ghost through it.
		vec2 g = p / vec2(0.62, 0.56);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 o = (fract(g) - 0.5) * vec2(0.62, 0.56);
		float r = length(o);
		float petal = 0.088 * (0.52 + 0.48 * abs(cos(atan(o.y, o.x) * 3.0)));
		float soft = max(0.004, wide.x + wide.y);
		float leaf = (1.0 - smoothstep(petal - soft, petal + soft, r)) * smoothstep(0.016 - soft, 0.016 + soft, r);
		vec3 lime = vec3(0.58, 0.53, 0.42) * mix(0.80, 1.1, mid.r) * mix(0.9, 1.06, who);
		vec3 dye = mod(floor(g.y), 2.0) < 0.5 ? vec3(0.30, 0.045, 0.035) : vec3(0.42, 0.22, 0.06);
		lime = mix(lime, dye, leaf * 0.88);
		col = mix(col * 0.85, lime, flake * 0.95);
		joint *= 1.0 - flake * 0.62;
		lip *= 1.0 - flake * 0.5;
	}
	float gilt = 0.0;
	if (kind > 0.25) {
		float keep = kind > 0.75 ? smoothstep(-0.12, 0.0, paint_left - mid.g * 0.9) : flake;
		vec3 c = paint * mix(0.62, 1.22, clamp(grey * 1.6, 0.0, 1.0)) * mix(0.8, 1.12, mid.r);
		col = mix(col, c, keep * 0.95);
		gilt = kind > 0.75 ? keep : 0.0;
	}
	col *= mix(1.0, 0.36, joint);
	// Age: hands, boots and damp along the foot of the walls, and the soot of the four wall torches above each of them.
	col *= mix(0.55, 1.0, smoothstep(0.0, 1.5, wp.y - 57.0 + 0.9 * (mid.r - 0.5)));
	vec3 s3 = vec3(abs(wp.x) - 9.95, wp.y - 60.45, abs(wp.z + 84.5) - 4.0);
	float rise = smoothstep(-0.1, 0.5, s3.y) * exp(-max(s3.y, 0.0) * 0.42);
	float smut = rise * exp(-dot(s3.xz, s3.xz) / pow(0.24 + 0.13 * max(s3.y, 0.0), 2.0)) * (0.75 + 0.5 * mid.b);
	col *= 1.0 - 0.80 * clamp(smut, 0.0, 1.0);
	float clean = clamp(UV2.x, 0.0, 1.0);
	col *= mix(vec3(0.17, 0.145, 0.12), vec3(1.0), clean);
	nm.xy = nm.xy * mix(0.42, 0.15, gilt) + lip;
	nm.z = sqrt(max(0.05, 1.0 - dot(nm.xy, nm.xy)));
	vec3 n = normalize(NORMAL);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	vec3 t = cross(dy, n) * ux.x + cross(n, dx) * uy.x;
	vec3 b = cross(dy, n) * ux.y + cross(n, dx) * uy.y;
	float m = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	n = normalize(t * m * nm.x + b * m * nm.y + n * nm.z);
	NORMAL = n;
	ALBEDO = col;
	METALLIC = gilt * 0.55 * clean;
	ROUGHNESS = mix(0.9, mix(0.34, 0.5, mid.r), gilt);
	SPECULAR = mix(0.25, 0.5, gilt);
	AO = mix(0.35, 1.0, clean);
	AO_LIGHT_AFFECT = 0.3;
	vec3 glow = vec3(0.0);
	if (gilt > 0.01 && shine > 0.0) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
		float up = smoothstep(-0.2, 0.9, r.y) * 0.6 + pow(max(0.0, 1.0 - abs(r.y - 0.25) * 2.2), 3.0);
		glow += col * vec3(1.0, 0.78, 0.5) * up * shine * gilt * clean;
	}
	if (mode == 4.0) {
		float r = length(p * vec2(1.0, 0.75) - vec2(0.0, 0.05));
		glow += col * vec3(1.0, 0.50, 0.17) * candle * (1.5 * exp(-r * r * 22.0) + 0.55 * exp(-r * 2.6));
	}
	EMISSION = glow;
}
