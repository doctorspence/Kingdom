shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_back, shadows_disabled, depth_draw_always;
// First pass of the skyline castle: paints nothing, only marks how near each wall is, so the second pass
// (castle_skyline.gdshader) darkens every spot once and walls behind walls don't show through.

#include "castle_skyline_depth.gdshaderinc"

void vertex() {
	POSITION = skyline_clip(PROJECTION_MATRIX, VIEW_MATRIX, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
