shader_type spatial;
// The head's skin: a scanned man's skin (assets/CREDITS.md) plus what the character creator adds to it (skin colour,
// stubble, scars...). COLOR.r fades the marks out down the neck, where the body's own skin takes over; COLOR.g = inside the mouth.
render_mode cull_back;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic;	// alpha = the scalp
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap_anisotropic;	// shade, roughness, thinness
uniform sampler2D tex_marks_a : hint_default_black, filter_linear_mipmap_anisotropic; // ruddy, nose, beard shadow, wrinkles
uniform sampler2D tex_marks_b : hint_default_black, filter_linear_mipmap_anisotropic; // eye scar, cheek scar, freckles, soot
uniform sampler2D tex_pores : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform vec3 hair = vec3(0.07, 0.03, 0.015);
uniform float ruddy = 0.0;
uniform float nose_red = 0.0;
uniform float stubble = 0.15;
uniform float wrinkles = 0.0;
uniform float scar_eye = 0.0;
uniform float scar_cheek = 0.0;
uniform float freckles = 0.0;
uniform float soot = 0.0;
uniform float pale = 0.0;
uniform float scalp = 0.0;

varying float oil;

#include "res://assets/characters/hero/martial/skin_light.gdshaderinc"

void fragment() {
	vec4 paint = texture(tex_albedo, UV);
	vec3 orm = texture(tex_orm, UV).rgb;
	vec4 a = texture(tex_marks_a, UV);
	vec4 b = texture(tex_marks_b, UV);
	float on = COLOR.r;
	vec3 c = paint.rgb * tint;
	float rough = orm.g;
	float lum = dot(c, vec3(0.30, 0.59, 0.11));
	c = mix(c, vec3(0.60, 0.58, 0.48) * (0.30 + lum * 1.5), pale * on * 0.8);
	c = mix(c, vec3(1.75, 0.78, 0.66) * lum, clamp(a.r * ruddy * 0.75, 0.0, 0.8) * on);
	c = mix(c, vec3(1.85, 0.72, 0.60) * lum, clamp(a.g * nose_red * 0.8, 0.0, 0.85) * on);
	c = mix(c, c * vec3(0.66, 0.50, 0.40), clamp(b.b * freckles, 0.0, 1.0) * 0.8 * on);
	c *= 1.0 - 0.30 * a.a * wrinkles * on;
	c = mix(c, hair * 0.55 + c * 0.16, clamp(a.b * stubble, 0.0, 0.85) * on);
	c = mix(c, hair * mix(0.22, 0.66, smoothstep(0.05, 0.65, dot(NORMAL, VIEW))) + c * 0.02, clamp(paint.a * scalp, 0.0, 0.98));
	b.rg = smoothstep(vec2(0.10), vec2(0.55), b.rg);
	c = mix(c, vec3(1.55, 0.92, 0.82) * lum, b.r * scar_eye * 0.85 * on);
	c = mix(c, vec3(1.45, 0.70, 0.62) * lum, b.g * scar_cheek * 0.85 * on);
	c = mix(c, vec3(0.022, 0.019, 0.016), clamp(b.a * soot * 1.1, 0.0, 0.70) * on);
	rough = mix(rough, 0.95, clamp(b.a * soot * 1.1, 0.0, 1.0) * on);
	rough = mix(rough, 0.36, max(b.r * scar_eye, b.g * scar_cheek) * on);
	float hairy = clamp(paint.a * scalp, 0.0, 1.0);
	rough = mix(rough, 0.95, hairy);
	float ear = smoothstep(0.35, 0.75, orm.b);	// the thin skin of the ears is dry
	rough = mix(rough, max(rough, 0.66), ear);
	oil = SKIN_SHINE * (1.0 - hairy * 0.9) * (1.0 - ear * 0.9);
	float inside = COLOR.g;
	c = mix(c, vec3(0.10, 0.018, 0.014) * (1.0 - inside * 0.75), min(inside * 1.6, 1.0));
	smooth_n = NORMAL;
	float deep = smoothstep(0.08, 0.42, orm.r);	// nostrils and ear holes are dark
	c *= mix(0.16, 1.0, deep);
	thin = orm.b * (1.0 - inside) * 0.8 * deep;
	scatter = 1.0;
	// shade in folds is red-brown, not grey
	ALBEDO = c * pow(vec3(mix(orm.r, 1.0, 0.35)), vec3(0.42, 0.56, 0.62));
	ROUGHNESS = dry_skin(rough);
	SPECULAR = SKIN_SPECULAR * (1.0 - hairy * 0.9);
	vec3 n = texture(tex_normal, UV).rgb;
	vec2 pore = texture(tex_pores, UV * vec2(28.0, 21.0)).rg - 0.5;
	n.rg += pore * 0.55 * (1.0 - inside);
	NORMAL_MAP = n;
	AO = orm.r * (1.0 - inside * 0.9);
	AO_LIGHT_AFFECT = 0.30;
}

void light() {
	skin_light(NORMAL, VIEW, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL, ROUGHNESS, ALBEDO, oil, DIFFUSE_LIGHT, SPECULAR_LIGHT);
}
