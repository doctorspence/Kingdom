shader_type spatial;
// Eyelashes: single dark hairs with soft ends.
render_mode cull_disabled, depth_prepass_alpha, shadows_disabled;

uniform sampler2D tex_strands : filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(0.03, 0.018, 0.012);

void fragment() {
	if (IN_SHADOW_PASS) {
		discard;
	}
	vec2 px = UV * vec2(textureSize(tex_strands, 0));
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = clamp(texture(tex_strands, UV).a * (1.0 + mip * 0.30), 0.0, 1.0) * COLOR.a * 0.68 * mix(0.35, 1.0, smoothstep(0.0, 0.30, 1.0 - fract(UV.y * 2.0 - 0.0001))) * mix(0.45, 1.0, smoothstep(0.0, 0.16, min(UV.x, 1.0 - UV.x)));
	ALBEDO = tint;
	NORMAL = normalize(VIEW * 0.4 + (FRONT_FACING ? NORMAL : -NORMAL));
	ROUGHNESS = 0.6;
	SPECULAR = 0.15;
	AO = 0.5;
}
