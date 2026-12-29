shader_type spatial;
render_mode cull_disabled;
// Dry grass, weeds and twiggy brush before the Gullet. COLOR.rgb: painted colour, COLOR.a: how far it gives to the wind.
// The multimesh's custom data tints each clump.

uniform float sway = 0.05;
global uniform float wetness;

varying vec3 tint;

void vertex() {
	tint = INSTANCE_CUSTOM.rgb;
	vec3 root = MODEL_MATRIX[3].xyz;
	float w = sin(TIME * 1.4 - dot(root.xz, vec2(0.34, 0.2))) * 0.6 + 0.4 + sin(TIME * 3.3 + VERTEX.x * 11.0 + root.x) * 0.25;
	VERTEX.x += w * sway * COLOR.a;
	VERTEX.z += w * sway * 0.55 * COLOR.a;
}

void fragment() {
	// both sides lit from above, or half the blades go black
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(n, up, 0.65));
	ALBEDO = COLOR.rgb * tint * mix(1.0, 0.7, wetness);
	BACKLIGHT = COLOR.rgb * 0.25;
	ROUGHNESS = 0.92;
	SPECULAR = 0.1;
}
