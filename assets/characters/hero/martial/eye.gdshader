shader_type spatial;
// An eye drawn from its shape: UV is the direction from the middle of the ball. COLOR.r = 1 for the character's left eye.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 iris = vec3(0.04, 0.023, 0.012);
uniform float dark = 0.0;
uniform float blind = 0.0;
uniform float look_aside = 0.0;

float grain(float a) {
	return 0.5 + 0.5 * sin(a * 23.0 + 1.7 * sin(a * 7.0)) * sin(a * 11.0 + 0.6);
}

float fibre(float a, float r) {
	return 0.5 + 0.5 * sin(a * 61.0 + 2.3 * sin(a * 9.0) + r * 9.0);
}

void fragment() {
	vec2 d = (UV * 2.0 - 1.0) * 1.24;   // the ball is this much bigger than the one the numbers below were made for
	d.x -= look_aside * 0.35;
	float r = length(d);
	float a = atan(d.y, d.x);
	float is_blind = COLOR.r > 0.5 ? 0.0 : blind;   // the scarred side
	// the white: ivory in the middle, red and thin-veined toward the corners
	float corner = smoothstep(0.50, 1.0, abs(d.x));
	float vein = smoothstep(0.88, 1.0, abs(sin(d.y * 19.0 + 2.6 * sin(d.x * 8.0) + 1.3 * sin(d.x * 21.0)))) * smoothstep(0.52, 0.80, r);
	vec3 white = mix(vec3(0.44, 0.39, 0.33), vec3(0.45, 0.24, 0.18), corner * 0.75);
	white = mix(white, vec3(0.42, 0.10, 0.07), vein * 0.40);
	// the iris: threads round the pupil, a paler ring inside, lit from above so the lower half glows, a soft dark rim
	float ring = smoothstep(0.17, 0.25, r) * smoothstep(0.36, 0.26, r);
	vec3 ir = iris * (0.62 + 0.95 * grain(a) * fibre(a, r) + 1.3 * ring);
	ir += iris * vec3(1.35, 1.15, 0.85) * 1.0 * smoothstep(0.10, -0.38, d.y) * smoothstep(0.46, 0.28, r);
	ir = mix(ir, iris * 0.10, smoothstep(0.33, 0.45, r));
	ir = mix(ir, vec3(0.36, 0.41, 0.40) * (0.85 + 0.2 * grain(a)), is_blind * 0.9);
	vec3 pupil = mix(vec3(0.002), vec3(0.30, 0.34, 0.34), is_blind * 0.9);
	vec3 c = mix(ir, pupil, 1.0 - smoothstep(0.165, 0.205, r));
	c = mix(c, white, smoothstep(0.435, 0.505, r));
	c = mix(c, vec3(0.010, 0.007, 0.006), dark);
	// the ball turns away under the lids: darkest beneath the upper one
	c *= mix(0.22, 1.0, smoothstep(0.46, -0.04, d.y));
	c *= mix(0.62, 1.0, smoothstep(1.0, 0.55, abs(d.x)));
	// a painted spark on the edge of the pupil: it keeps the eye alive under a heavy brow
	float spark = smoothstep(0.098, 0.050, length((d - vec2(0.150, 0.105)) * vec2(1.0, 1.15)));
	c = mix(c, vec3(1.0, 0.97, 0.90), spark * 0.60 * (1.0 - is_blind * 0.7) * (1.0 - dark * 0.5));
	ALBEDO = c;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
