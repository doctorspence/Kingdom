shader_type spatial;
// Hair locks: grey painted strands tinted with the hair colour. COLOR.rgb = shade (dark at the roots), COLOR.a = how
// much of the lock shows.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_strands : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(0.07, 0.03, 0.015);
uniform float cut = 0.42;

void fragment() {
	vec4 t = texture(tex_strands, UV);
	// strands stay as thick in the distance as they are up close
	vec2 px = UV * vec2(textureSize(tex_strands, 0));
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = t.a * COLOR.a * (1.0 + mip * 0.22);
	ALPHA_SCISSOR_THRESHOLD = cut;
	float shade = COLOR.r * 1.2;
	float strand = clamp(t.r / 0.50, 0.0, 2.0);   // dark gaps between the strands, light along each one
	ALBEDO = tint * mix(0.22, 1.25, strand * strand * 0.62) * shade * shade * 1.15;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;   // both sides are lit as the outside of the head
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = 0.66;
	SPECULAR = 0.20;
	AO = clamp(shade * (0.35 + strand * 0.65), 0.0, 1.0);
}
