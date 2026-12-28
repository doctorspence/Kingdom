shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Daylight falling through the Throne Hall's eight windows: each beam is a slanted box from its window to the floor; the light in the dusty air is
// added up along the eye's ray, coloured by the glass it came through. All beams are one mesh. UV: across and up the window, UV2: along the beam, which window.
// keep_daylight.gd turns `east_ray` / `west_ray` with the sun and sets the colours (black: no beam on that side).

uniform sampler2D small : source_color, filter_linear_mipmap, repeat_disable;   // the eight windows side by side, blurred
uniform sampler2D haze : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 east_ray = vec3(-0.7, -0.65, -0.2);
uniform vec3 west_ray = vec3(0.7, -0.65, 0.2);
uniform vec3 east = vec3(0.0);
uniform vec3 west = vec3(0.0);
uniform float strength = 0.18;
uniform float floor_y = 57.0;

varying flat vec3 origin;
varying flat vec3 ray;
varying flat vec3 colour;
varying flat vec2 which;   // the window's number, its side
varying vec3 wp;

void vertex() {
	float k = floor(UV2.y + 0.5);
	float side = k < 4.0 ? 1.0 : -1.0;
	ray = side > 0.0 ? east_ray : west_ray;
	colour = side > 0.0 ? east : west;
	ray *= 13.95 / max(-ray.y, 0.05);
	origin = (MODEL_MATRIX * vec4(side * 11.05, floor_y + 6.3, -91.4 + 4.0 * mod(k, 4.0), 1.0)).xyz;
	which = vec2(k, side);
	wp = origin + vec3(0.0, UV.y * 7.4, UV.x * 1.8) + ray * UV2.x;
	if (dot(colour, vec3(1.0)) < 0.003) {
		wp = origin;
	}
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
}

vec3 into(vec3 p) {   // where a point lies: across the window, up it, along the beam (all 0..1 inside)
	float w = p.x / ray.x;
	return vec3((p.z - w * ray.z) / 1.8, (p.y - w * ray.y) / 7.4, w);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 dir = normalize(wp - eye);
	vec3 a = into(eye - origin);
	vec3 d = into(dir);
	vec3 s = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-6);
	vec3 n0 = -a * s;
	vec3 n1 = (1.0 - a) * s;
	vec3 lo = min(n0, n1);
	vec3 hi = max(n0, n1);
	float t0 = max(max(lo.x, max(lo.y, lo.z)), 0.05);
	float t1 = min(hi.x, min(hi.y, hi.z));
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	t1 = min(t1, length(v.xyz / v.w));
	if (t1 <= t0) {
		discard;
	}
	const int STEPS = 12;
	float step_ = (t1 - t0) / float(STEPS);
	float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		float t = t0 + step_ * (float(i) + jit);
		vec3 q = a + d * t;
		vec3 p = eye + dir * t;
		float u = which.y > 0.0 ? q.x : 1.0 - q.x;
		vec3 c = textureLod(small, vec2((which.x + (2.0 + u * 60.0) / 64.0) / 8.0, 1.0 - q.y), 1.2 + 3.0 * q.z).rgb;
		float l = dot(c, vec3(0.35, 0.45, 0.2));
		c = mix(vec3(l) * vec3(1.0, 0.96, 0.90), c * c * 5.0 + c * 0.25, 0.80);
		float smoke = textureLod(haze, p.xz * 0.055 + vec2(TIME * 0.004, p.y * 0.03), 0.0).r * textureLod(haze, vec2(p.y * 0.09 - TIME * 0.006, (p.x + p.z) * 0.07), 0.0).r;
		float soft = 0.05 + 0.16 * q.z;
		float edge = smoothstep(0.0, soft, q.x) * smoothstep(0.0, soft, 1.0 - q.x) * smoothstep(0.0, soft * 0.3, q.y) * smoothstep(0.0, soft * 0.3, 1.0 - q.y);
		sum += c * edge * (0.25 + 3.0 * smoke) * mix(1.2, 0.8, q.z) * smoothstep(0.0, 0.14, q.z);
	}
	float toward = 0.5 + 0.5 * dot(normalize(ray), -dir);
	vec3 lit = sum * step_ * colour * strength * (0.65 + 0.85 * toward * toward * toward);
	ALBEDO = lit / (1.0 + 0.9 * dot(lit, vec3(0.33)));   // looking straight up a beam must not blind

}
