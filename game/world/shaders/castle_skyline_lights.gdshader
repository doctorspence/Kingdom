shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, cull_back, shadows_disabled, depth_draw_never;
// The skyline castle's lit windows and tower beacons.

#include "castle_skyline_depth.gdshaderinc"

uniform float energy = 1.0;
uniform vec3 lamp = vec3(1.0, 0.6, 0.25);

varying vec3 lit;

void vertex() {
	float phase = float(INSTANCE_ID) * 2.4;
	float flicker = 0.88 + 0.12 * sin(TIME * 5.3 + phase) * sin(TIME * 2.1 + phase * 1.7);
	lit = lamp * flicker;
	POSITION = skyline_clip(PROJECTION_MATRIX, VIEW_MATRIX, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	ALBEDO = lit * energy;
}
