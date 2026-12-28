shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// Sparks over the castle's fires, all in one mesh with nothing to simulate: each quad works out where it is from the clock.
// UV: its corner; UV2: how high it may climb and its number 0..1 (its vertex stands that share of the climb above the coals).

varying float life;
varying vec2 c;

float rnd(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	float n = UV2.y;
	vec3 src = (MODEL_MATRIX * vec4(VERTEX - vec3((UV.x - 0.5) * 0.02, UV2.x * n, 0.0), 1.0)).xyz;
	float own = rnd(n * 57.0 + dot(src, vec3(1.7, 0.9, 2.3)));
	float span = mix(1.6, 3.4, own);
	float t = TIME / span + own * 17.0;
	float turn = floor(t);
	life = fract(t);
	float r1 = rnd(turn + own * 31.0);
	float r2 = rnd(turn * 1.7 + own * 53.0);
	float sleep = step(0.45, rnd(turn * 2.3 + own * 11.0));   // more than half the time a spark rests
	float a = r1 * 6.283 + life * (r2 - 0.5) * 9.0;
	float high = UV2.x * (0.35 + 0.65 * r2) * (1.0 - pow(1.0 - life, 1.6));
	vec3 p = src + vec3(cos(a), 0.0, sin(a)) * (0.05 + 0.22 * life * UV2.x) * (0.4 + r1);
	p.y += high;
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	float big = max(mix(0.006, 0.012, r1), -v.z * 0.0011);   // never thinner than a pixel
	c = UV * 2.0 - 1.0;
	v.xy += c * vec2(big, big * (1.0 + 2.5 * (1.0 - life))) * sleep;
	VERTEX = v;
}

void fragment() {
	float d = 1.0 - smoothstep(0.25, 1.0, length(c));
	ALBEDO = mix(vec3(1.0, 0.55, 0.16) * 7.0, vec3(0.8, 0.09, 0.01) * 2.0, smoothstep(0.1, 0.9, life)) * d * smoothstep(1.0, 0.6, life) * smoothstep(0.0, 0.05, life);
}
