shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, blend_mix;
// A ring of light lying on the ground, whatever its slope, for abilities (Pyre, Mend, Hex): drawn inside a box, on the
// ground seen through it. Upright surfaces are left out, so it never paints the bodies standing in it.

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 colour : source_color = vec3(1.0, 0.45, 0.15);
uniform float radius = 6.0;
uniform float rim = 0.45;     // metres, how wide the bright edge is
uniform float amount = 0.6;   // how solid the edge is
uniform float fill = 0.08;    // how solid the middle is
uniform float height = 1.2;   // metres above and below its middle it still finds the ground

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	vec3 up = normalize(cross(dFdx(world), dFdy(world)));
	vec3 p = world - NODE_POSITION_WORLD;
	float r = length(p.xz);
	float a = atan(p.z, p.x);
	float lick = 0.5 + 0.5 * sin(a * 9.0 + TIME * 1.7 + sin(a * 5.0 - TIME * 2.3) * 1.6);
	float edge = smoothstep(radius - rim * (1.0 + lick), radius - rim * 0.25, r) * (1.0 - smoothstep(radius - rim * 0.25, radius, r));
	float inside = 1.0 - smoothstep(radius - rim, radius, r);
	float flat_here = smoothstep(0.45, 0.75, abs(up.y)) * (1.0 - smoothstep(height * 0.7, height, abs(p.y)));
	ALBEDO = colour * (0.9 + 0.5 * lick);
	ALPHA = (edge * amount * (0.7 + 0.3 * lick) + inside * fill * smoothstep(0.0, radius, r)) * flat_here;
}
