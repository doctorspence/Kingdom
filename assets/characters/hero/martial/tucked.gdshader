shader_type spatial;
// Cloth worn under other cloth (the shirt's shoulders under the hood, the top of the trousers under the shirt). It is
// drawn as if it lay `depth` metres further from the eye, so it never pokes through what covers it, yet it is there
// when a raised arm lifts the cover. Looks the same as the clothes material otherwise. With depth 0 it is also the
// material of dyed clothes.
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
uniform float metal = 0.0;
// Dyes (game/characters/looks/style_kit.gd): each channel of tex_dye marks one garment; dye_x = its new colour (linear)
// and whether it is dyed, own_x = the mean colour it was painted in.
uniform sampler2D tex_dye : hint_default_black, filter_linear_mipmap_anisotropic;
uniform vec4 dye_a = vec4(0.0);
uniform vec4 dye_b = vec4(0.0);
uniform vec4 dye_c = vec4(0.0);
uniform vec4 dye_d = vec4(0.0);
uniform vec3 own_a = vec3(0.1);
uniform vec3 own_b = vec3(0.1);
uniform vec3 own_c = vec3(0.1);
uniform vec3 own_d = vec3(0.1);

// The painter's light and dark stay, and half of the colour changes (patches, grime); the garment's own colour goes.
vec3 dyed(vec3 c, vec4 dye, vec3 own, float here) {
	const vec3 LUM = vec3(0.30, 0.59, 0.11);
	float was = dot(own, LUM);
	float light = dot(c, LUM) / was;
	vec3 odd = c - own * light;
	// dark cloth takes a dye darker
	vec3 to = dye.rgb * mix(1.0, was / dot(dye.rgb, LUM), 0.35);
	to = mix(vec3(dot(to, LUM)), to, 0.80);   // worn and washed out
	vec3 fresh = max(to * light + odd * 0.4 * dot(to, LUM) / was, vec3(0.0));
	return mix(c, fresh, dye.a * here);
}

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
	vec3 c = texture(tex_albedo, UV).rgb * tint;
	if (dye_a.a + dye_b.a + dye_c.a + dye_d.a > 0.0) {
		vec4 where = texture(tex_dye, UV);
		c = dyed(c, dye_a, own_a, where.r);
		c = dyed(c, dye_b, own_b, where.g);
		c = dyed(c, dye_c, own_c, where.b);
		c = dyed(c, dye_d, own_d, where.a);
	}
	ALBEDO = c;
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	ROUGHNESS = orm.g;
	METALLIC = orm.b * metal;
	SPECULAR = shine;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.15;
}
