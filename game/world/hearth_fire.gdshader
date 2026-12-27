shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A log fire seen from the front: a few upright sheets one behind another (castle_dressing.gd, _hearth), each a tongue of
// flame that climbs and tears. UV.x runs along the fire (whole numbers apart from sheet to sheet), UV.y from its foot (1) up.

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float sheet = floor(UV.x);
	float x = fract(UV.x) * 2.0 - 1.0;
	float up = 1.0 - UV.y;
	float t = TIME * (1.0 + 0.13 * sheet) + sheet * 7.3;
	float sway = (noise(vec2(up * 2.2 - t * 1.6, sheet * 5.0)) - 0.5) * 0.45 * up;
	float n = noise(vec2((x + sway) * 4.5 + sheet * 9.0, up * 3.2 - t * 2.6)) * 0.62 + noise(vec2((x + sway) * 11.0, up * 7.5 - t * 4.4)) * 0.38;
	float tongues = 0.50 + 0.50 * noise(vec2((x + sway) * 3.2 + sheet * 3.0, t * 0.9));
	float tall = tongues * (1.0 - pow(abs(x), 2.4));
	float body = tall - up + (n - 0.5) * 0.62 * smoothstep(0.0, 0.45, up);
	float heat = smoothstep(0.0, 0.42, body) * smoothstep(0.0, 0.05, up) * smoothstep(1.0, 0.86, abs(x));
	vec3 col = mix(vec3(0.75, 0.10, 0.01), vec3(1.0, 0.42, 0.06), smoothstep(0.05, 0.45, heat));
	col = mix(col, vec3(1.0, 0.80, 0.38), smoothstep(0.55, 1.0, heat) * (1.0 - 0.6 * up));
	ALBEDO = col * heat * 0.95;
}
