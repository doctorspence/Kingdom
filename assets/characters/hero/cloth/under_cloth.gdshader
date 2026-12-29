shader_type spatial;
// Mail worn under draped cloth (tools/build_class_look.gd): the mail armor's own look, but where COLOR.a says so it is drawn
// as if it lay `depth` metres further from the eye, so a lifted knee never comes through the coat over it.
render_mode skip_vertex_transform, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float depth = 0.09;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	TANGENT = normalize(MODELVIEW_NORMAL_MATRIX * TANGENT);
	BINORMAL = normalize(MODELVIEW_NORMAL_MATRIX * BINORMAL);
	vec3 away = PROJECTION_MATRIX[3][3] > 0.5 ? vec3(0.0, 0.0, -1.0) : normalize(VERTEX);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX + away * depth * COLOR.a, 1.0);
}

void fragment() {
	vec3 orm = texture(tex_orm, UV).rgb;
	ALBEDO = texture(tex_albedo, UV).rgb * clamp(COLOR.rgb, 0.0, 1.0);
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	SPECULAR = 0.45;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.25;
}
