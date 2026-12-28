shader_type spatial;
// Beaten and gilded copper: the crown of lights. The shape's maps come from tools/keep/sculpt.py (as in carved.gdshader); on top the gold
// seems to mirror what is round it: the candles over it, the cold windows beside it, the dark floor below.

uniform sampler2D carve : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D marks : hint_default_black, filter_linear_mipmap_anisotropic;
uniform sampler2D macro : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 gold : source_color = vec3(0.96, 0.66, 0.28);
uniform vec3 enamel_a : source_color = vec3(0.10, 0.20, 0.52);
uniform vec3 enamel_b : source_color = vec3(0.55, 0.08, 0.09);
uniform vec3 middle = vec3(0.0, 67.9, -84.5);
uniform float mirror = 1.0;
uniform float day = 1.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 c = texture(carve, UV);
	vec4 k = texture(marks, UV);
	vec3 n = normalize((MODEL_MATRIX * vec4(c.xyz * 2.0 - 1.0, 0.0)).xyz);
	vec3 w = texture(macro, wp.xz * 0.9 + wp.y * 0.7).rgb;
	float hollow = 1.0 - c.a;
	float edge = smoothstep(0.52, 0.75, k.r);
	float old = clamp(hollow * 1.5 - 0.15 + 0.5 * smoothstep(0.45, 0.8, w.g), 0.0, 1.0) * (1.0 - edge);
	vec3 col = mix(gold, vec3(0.16, 0.085, 0.035), old * 0.85);
	float a = smoothstep(0.4, 0.6, k.g);
	float b = smoothstep(0.4, 0.6, k.b);
	col = mix(mix(col, enamel_a, a), enamel_b, b);
	float glass = max(a, b);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v, n);
	vec3 in_ = normalize(middle + vec3(0.0, 0.9, 0.0) - wp);
	float fire = pow(max(dot(r, in_), 0.0), 5.0) * 1.5 + 0.16 * smoothstep(0.2, 0.9, r.y);
	float low = 0.10 * smoothstep(0.1, -0.7, r.y);
	float sky = pow(abs(r.x), 6.0) * smoothstep(-0.5, 0.1, r.y) * day * 0.55;
	vec3 seen = vec3(1.0, 0.72, 0.38) * fire + vec3(1.0, 0.55, 0.28) * low + vec3(0.5, 0.65, 1.0) * sky;
	ALBEDO = col;
	METALLIC = mix(0.92, 0.0, glass) * (1.0 - 0.6 * old);
	ROUGHNESS = mix(mix(0.24, 0.6, old), 0.12, glass);
	SPECULAR = 0.5;
	AO = c.a;
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = col * seen * mirror * c.a * mix(1.0, 0.35, glass);
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? n : -n, 0.0)).xyz);
}
