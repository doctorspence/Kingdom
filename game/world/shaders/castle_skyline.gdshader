shader_type spatial;
render_mode unshaded, fog_disabled, blend_mul, cull_back, shadows_disabled, depth_draw_always;
// Highcrown on the skyline (castle_skyline.gd): a dark shape rising out of the mist. It darkens whatever haze
// is behind it instead of having a colour of its own, so it matches day, dusk, night and rain by itself.
// The first pass (castle_skyline_depth.gdshader) has already marked which face is nearest.

#include "castle_skyline_depth.gdshaderinc"

uniform float strength = 1.0;    // 0 = not there, 1 = the full shape
uniform float dark = 0.42;       // how much of the haze is left at the top of the walls
uniform float foot = 30.0;       // world height where the shape starts to come out of the mist
uniform float head = 120.0;      // world height where it is fully dark

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	POSITION = skyline_clip(PROJECTION_MATRIX, VIEW_MATRIX, wp);
}

void fragment() {
	// Faces turned east catch a little more of the light; roofs and wall tops a little too.
	float face = 1.0 + 0.16 * wn.x + 0.10 * wn.y;
	float rise = mix(0.3, 1.0, smoothstep(foot, head, wp.y));   // even the foot is a little darker than the haze
	ALBEDO = vec3(mix(1.0, clamp(dark * face, 0.0, 1.0), rise * strength));
}
