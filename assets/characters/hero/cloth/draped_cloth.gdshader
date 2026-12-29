shader_type spatial;
// Draped cloth of the class looks (tools/build_class_look.gd): a weave that repeats every 16 cm, coloured here, so it stays
// sharp up close. UV is in metres. COLOR.r = shadow in the folds, g = dirt, b = worn edge.
render_mode skip_vertex_transform, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_stains : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(0.35, 0.26, 0.18);
uniform vec3 worn : source_color = vec3(0.55, 0.46, 0.36);
uniform vec3 dirt : source_color = vec3(0.13, 0.10, 0.07);
uniform float stains = 0.3;
uniform float weave_size = 0.16;
uniform float fuzz = 0.35;	// soft light on the hairs at the rim of the shape
uniform float bump = 0.6;
uniform float depth = 0.0;	// drawn this much further away where COLOR.a says so: for cloth lying under (or, below 0, over) other pieces

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	TANGENT = normalize(MODELVIEW_NORMAL_MATRIX * TANGENT);
	BINORMAL = normalize(MODELVIEW_NORMAL_MATRIX * BINORMAL);
	vec3 away = PROJECTION_MATRIX[3][3] > 0.5 ? vec3(0.0, 0.0, -1.0) : normalize(VERTEX);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX + away * depth * COLOR.a, 1.0);
}

void fragment() {
	vec4 paint = clamp(COLOR, 0.0, 1.0);	// at the rim of a shape the values run a little past the ends
	vec2 uv = UV / weave_size;
	float w = texture(tex_weave, uv).r;
	vec3 s = texture(tex_stains, UV / 0.95 + 0.13).rgb;
	vec3 s2 = texture(tex_stains, UV.yx / 0.37 + 0.41).rgb;
	vec3 c = color * (0.42 + w * 0.97) * (0.80 + 0.40 * s.r);
	c = mix(c, worn * (0.4 + w), clamp(paint.b * (0.55 + 0.6 * s2.g), 0.0, 1.0) * 0.55 + smoothstep(0.62, 0.95, s2.r) * 0.16);
	float d = clamp(paint.g * (0.45 + 0.9 * s.g) + (smoothstep(0.55, 0.9, s.g) * 0.55 + s2.b * 0.45) * stains, 0.0, 0.88);
	c = mix(c, dirt * (0.6 + 0.7 * w), d);
	float shade = max(paint.r, 0.02);
	ALBEDO = c * pow(vec3(shade), vec3(0.85, 1.0, 1.05));
	NORMAL_MAP = texture(tex_weave_normal, uv).rgb;
	NORMAL_MAP_DEPTH = bump;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	RIM = fuzz;
	RIM_TINT = 0.8;
	AO = shade;
	AO_LIGHT_AFFECT = 0.35;
	if (!FRONT_FACING) {
		ALBEDO *= 0.55;
	}
}
