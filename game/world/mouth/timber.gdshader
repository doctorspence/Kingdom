shader_type spatial;
// Weathered hewn oak of the Gullet's mouth. UV in metres: u across, v along the grain.
// Vertex colour, white = plain wood: r = how light this piece is, 1-g = dark and wet (feet), 1-b = rubbed pale (edges, fresh breaks).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; // r occlusion, g roughness
uniform float tile_m = 1.6;
uniform vec2 uv_offset = vec2(0.0);
uniform vec3 tint : source_color = vec3(1.0);
uniform float dust = 0.35;
uniform float saturation = 0.82;

varying vec3 world_n;
varying vec3 world_p;
varying vec4 vcol;

void vertex() {
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vcol = COLOR;
}

void fragment() {
	vec2 uv = UV / tile_m + uv_offset;
	vec3 c = texture(albedo_tex, uv).rgb * tint;
	float blot = texture(albedo_tex, uv * vec2(0.37, 0.21) + 0.31).g;
	c *= 0.85 + blot * 1.1;
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, saturation) * vcol.r;
	float wear = 1.0 - vcol.b;
	float grain = smoothstep(0.03, 0.16, c.g);
	c = mix(c, c * 1.45 + vec3(0.03, 0.027, 0.022), wear * (0.35 + 0.65 * grain));
	float up = smoothstep(0.55, 0.95, world_n.y);
	c = mix(c, vec3(0.19, 0.16, 0.12), up * dust * (0.6 + blot));
	float wet = clamp((1.0 - vcol.g) * (0.75 + blot * 1.6), 0.0, 1.0);
	c *= mix(vec3(1.0), vec3(0.3, 0.27, 0.23), wet);
	ALBEDO = c;
	vec3 arm = texture(arm_tex, uv).rgb;
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = mix(clamp(arm.g, 0.6, 1.0), 0.45, wet);
	SPECULAR = 0.3;
	NORMAL_MAP = texture(normal_tex, uv).rgb;
	NORMAL_MAP_DEPTH = 1.2;
}
