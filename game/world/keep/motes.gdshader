shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// The dust that shows in those beams, in the glass's colours: every mote belongs to one beam and drifts in it. UV: its corner, UV2: its number, its window.

uniform sampler2D small : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 east_ray = vec3(-0.7, -0.65, -0.2);
uniform vec3 west_ray = vec3(0.7, -0.65, 0.2);
uniform vec3 east = vec3(0.0);
uniform vec3 west = vec3(0.0);
uniform float strength = 7.0;
uniform float floor_y = 57.0;

varying vec3 col;
varying vec2 c;

vec3 r3(float n) {
	return fract(sin(vec3(n * 12.9898, n * 78.233, n * 37.719) + n) * 43758.5453);
}

void vertex() {
	float side = UV2.y < 3.5 ? 1.0 : -1.0;
	vec3 ray = side > 0.0 ? east_ray : west_ray;
	vec3 sun = side > 0.0 ? east : west;
	ray *= 13.95 / max(-ray.y, 0.05);
	vec3 h = r3(UV2.x + UV2.y * 371.0);
	vec3 g = r3(UV2.x * 3.1 + 17.0);
	vec3 q = vec3(fract(h.x + 0.05 * sin(TIME * 0.11 + h.y * 40.0) + TIME * 0.003 * (g.x - 0.5)), fract(h.y - TIME * 0.0016 * (0.4 + g.y)), h.z);
	vec3 p = vec3(side * 11.05, floor_y + 6.3, -91.4 + 4.0 * mod(UV2.y, 4.0)) + vec3(0.0, q.y * 7.4, q.x * 1.8) + ray * q.z;
	p += vec3(sin(TIME * 0.31 + h.z * 50.0), sin(TIME * 0.23 + h.x * 50.0), sin(TIME * 0.27 + h.y * 50.0)) * 0.12;
	float u = side > 0.0 ? q.x : 1.0 - q.x;
	vec3 k = textureLod(small, vec2((UV2.y + (2.0 + u * 60.0) / 64.0) / 8.0, 1.0 - q.y), 2.0 + q.z).rgb;
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	float d = -v.z;
	float near = smoothstep(0.5, 1.5, d) * (1.0 - smoothstep(13.0, 20.0, d));
	float glint = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * (0.8 + 2.0 * g.z) + g.x * 60.0), 3.0);
	col = (k + 0.25 * dot(k, vec3(0.33))) * sun * strength * near * glint;
	float big = mix(0.003, 0.0085, g.y * g.y);
	float seen = max(big, d * 0.0009);
	col *= min(1.0, big * big / (seen * seen) * 2.2);
	c = UV * 2.0 - 1.0;
	v.xy += c * seen * (near * dot(sun, vec3(1.0)) > 0.003 && p.y > floor_y ? 1.0 : 0.0);
	VERTEX = v;
}

void fragment() {
	ALBEDO = col * (1.0 - smoothstep(0.2, 1.0, length(c)));
}
