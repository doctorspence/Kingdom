shader_type spatial;
// Cloth worn under other cloth (the shirt's shoulders under the hood, the top of the trousers under the shirt). It is
// drawn as if it lay `depth` metres further from the eye, so it never pokes through what covers it, yet it is there
// when a raised arm lifts the cover. Looks the same as the clothes material otherwise.
render_mode skip_vertex_transform, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform float depth = 0.05;
// the cloak uses a negative depth on its outer side only: from behind it is drawn a little nearer than the belt and bag
// under it, from the front (its lining) it stays where it is
uniform bool outer_side_only = false;
uniform vec3 tint = vec3(1.0);
uniform float shine = 0.12;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	TANGENT = normalize(MODELVIEW_NORMAL_MATRIX * TANGENT);
	BINORMAL = normalize(MODELVIEW_NORMAL_MATRIX * BINORMAL);
	float push = depth * COLOR.r;   // the foot of the leg wraps stays where it is, over the shoe (tools/build_martial.gd)
	if (outer_side_only) {
		push *= smoothstep(0.05, 0.45, -dot(NORMAL, normalize(VERTEX)));
	}
	vec3 away = PROJECTION_MATRIX[3][3] > 0.5 ? vec3(0.0, 0.0, -1.0) : normalize(VERTEX);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX + away * push, 1.0);
}

void fragment() {
	vec3 orm = texture(tex_orm, UV).rgb;
	ALBEDO = texture(tex_albedo, UV).rgb * tint;
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	ROUGHNESS = orm.g;
	METALLIC = 0.0;
	SPECULAR = shine;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.15;
}
