shader_type spatial;
// The Martial's face: the painted skin plus what the character creator adds to it (skin colour, stubble, scars...).
// The marks cover the head's half of the skin texture. COLOR.r fades everything out down the neck, where the body's
// own skin takes over.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_marks_a : hint_default_black, filter_linear_mipmap_anisotropic; // ruddy, nose, beard shadow, wrinkles
uniform sampler2D tex_marks_b : hint_default_black, filter_linear_mipmap_anisotropic; // eye scar, cheek scar, freckles, soot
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

void fragment() {
	vec3 c = texture(tex_albedo, UV).rgb;
	vec3 orm = texture(tex_orm, UV).rgb;
	vec2 muv = vec2(UV.x, UV.y * 2.0 - 1.0);
	vec4 a = UV.y > 0.5 ? texture(tex_marks_a, muv) : vec4(0.0);
	vec4 b = UV.y > 0.5 ? texture(tex_marks_b, muv) : vec4(0.0);
	float on = COLOR.r;
	float rough = orm.g;
	c *= tint;
	float lum = dot(c, vec3(0.30, 0.59, 0.11));
	c = mix(c, vec3(0.60, 0.58, 0.48) * (0.35 + lum * 1.9), pale * on * 0.8);
	c = mix(c, vec3(1.35, 0.52, 0.42) * lum, clamp(a.r * ruddy * 0.75, 0.0, 0.8) * on);
	c = mix(c, vec3(1.55, 0.50, 0.40) * lum, clamp(a.g * nose_red * 0.8, 0.0, 0.85) * on);
	c = mix(c, c * vec3(0.50, 0.36, 0.28), clamp(b.b * freckles, 0.0, 1.0) * 0.65 * on);
	c *= 1.0 - 0.38 * a.a * wrinkles * on;
	c = mix(c, hair * 0.7 + c * 0.10, clamp(a.b * stubble, 0.0, 0.8) * on);
	b.rg = smoothstep(vec2(0.10), vec2(0.55), b.rg);
	c = mix(c, vec3(1.75, 0.98, 0.86) * lum, b.r * scar_eye * 0.92 * on);
	c = mix(c, vec3(0.92, 0.32, 0.27) * lum, b.g * scar_cheek * 0.92 * on);
	c = mix(c, vec3(0.022, 0.019, 0.016), clamp(b.a * soot * 1.7, 0.0, 0.78) * on);
	rough = mix(rough, 0.95, clamp(b.a * soot * 1.7, 0.0, 1.0) * on);
	rough = mix(rough, 0.42, max(b.r * scar_eye, b.g * scar_cheek) * on);
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.32;
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.15;
}
