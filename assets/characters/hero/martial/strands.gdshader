shader_type spatial;
// Real strand hair, eyebrows and beards: a grey picture of single hairs tinted with the hair colour, with soft see-through
// ends. COLOR.r = shade (dark close to the skin), COLOR.a = how much shows.
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_strands : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(0.07, 0.03, 0.015);
uniform float solid = 0.80;	// how see-through a strand still is when it counts as solid
uniform float relief = 0.0;

void fragment() {
	vec4 t = texture(tex_strands, UV);
	// single hairs do not vanish in the distance
	vec2 px = UV * vec2(textureSize(tex_strands, 0));
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = smoothstep(0.03, solid, t.a * (1.0 + mip * 0.22)) * COLOR.a;
	float shade = COLOR.r * 1.2;
	float strand = clamp(t.r / 0.214, 0.0, 3.0);   // 1 = the middle grey of the picture
	ALBEDO = tint * mix(0.30, 1.05, strand) * shade * shade;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = 0.58;
	SPECULAR = 0.25;
	AO = clamp(shade, 0.0, 1.0);
}
