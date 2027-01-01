shader_type spatial;
// The body's bare skin, lit like the face's (skin_light.gdshaderinc). Skin that runs in under collars and cuffs is drawn
// as if it lay `depth` metres further from the eye, so it never pokes through them (see tucked.gdshader).
render_mode skip_vertex_transform, cull_back;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap_anisotropic;	// shade, roughness, thinness
uniform sampler2D tex_pores : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform float depth = 0.0;

#include "res://assets/characters/hero/martial/skin_light.gdshaderinc"

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	TANGENT = normalize(MODELVIEW_NORMAL_MATRIX * TANGENT);
	BINORMAL = normalize(MODELVIEW_NORMAL_MATRIX * BINORMAL);
	vec3 away = PROJECTION_MATRIX[3][3] > 0.5 ? vec3(0.0, 0.0, -1.0) : normalize(VERTEX);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX + away * depth, 1.0);
}

void fragment() {
	vec3 orm = texture(tex_orm, UV).rgb;
	smooth_n = NORMAL;
	thin = orm.b * 0.8;
	scatter = 0.8;
	ALBEDO = texture(tex_albedo, UV).rgb * tint * pow(vec3(mix(orm.r, 1.0, 0.35)), vec3(0.42, 0.56, 0.62));
	ROUGHNESS = dry_skin(orm.g);
	SPECULAR = SKIN_SPECULAR;
	vec3 n = texture(tex_normal, UV).rgb;
	n.rg += (texture(tex_pores, UV * 34.0).rg - 0.5) * 0.40;
	NORMAL_MAP = n;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.30;
}

void light() {
	skin_light(NORMAL, VIEW, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, ROUGHNESS, ALBEDO, SKIN_SHINE, DIFFUSE_LIGHT, SPECULAR_LIGHT);
}
