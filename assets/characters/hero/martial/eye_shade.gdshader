shader_type spatial;
// The shadow the lids and lashes throw on the eyeball: a thin skin over the ball, darkest at its rim.
// It moves with the lids, so the shade is right however far they are open.
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float strength = 1.0;

void fragment() {
	float top = smoothstep(0.42, 1.0, UV.y);
	float low = smoothstep(0.22, 0.0, UV.y);
	float side = smoothstep(0.24, 0.0, UV.x) + smoothstep(0.80, 1.0, UV.x);
	float s = clamp(top * 0.80 + low * 0.42 + side * 0.45, 0.0, 0.86) * strength;
	ALBEDO = mix(vec3(1.0), vec3(0.20, 0.10, 0.08), s);
}
