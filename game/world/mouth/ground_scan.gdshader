shader_type spatial;
// Scanned stones and roots on the ground before the Gullet (Poly Haven, CC0): their own maps, graded to the cliff's
// brown-grey, with dust on top and dark earth round the foot. COLOR: this copy's tint.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap;
uniform float gain = 1.0;
uniform float colour = 0.35;   // how much of the scan's own colour stays
uniform float foot = 0.07;     // metres over its own middle where the dirt of the ground ends
global uniform float wetness;

varying float above;

void vertex() {
	above = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
}

void fragment() {
	vec3 c = texture(albedo, UV).rgb;
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 col = mix(vec3(l), c, colour) * gain * COLOR.rgb;
	float up = dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	col = mix(col, vec3(0.12, 0.1, 0.078), smoothstep(0.5, 0.95, up) * 0.22);
	col *= mix(0.45, 1.0, smoothstep(-0.02, foot, above));
	vec3 a = texture(arm, UV).rgb;
	ALBEDO = col * mix(1.0, 0.65, wetness);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 1.3;
	ROUGHNESS = clamp(a.g - wetness * 0.3, 0.2, 1.0);
	SPECULAR = 0.25;
	AO = a.r;
	AO_LIGHT_AFFECT = 0.4;
}
