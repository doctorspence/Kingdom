shader_type spatial;
// The wet line where the lids meet the eye: it only adds shine.
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.13;
	SPECULAR = 0.5;
	ALPHA = 0.55;
}
