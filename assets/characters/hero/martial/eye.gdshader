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

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	d.x -= look_aside * 0.35;
	float r = length(d);
	float a = atan(d.y, d.x);
	vec3 white = mix(vec3(0.52, 0.46, 0.38), vec3(0.42, 0.20, 0.15), smoothstep(0.55, 0.95, r) * 0.7);
	vec3 ir = iris * (1.35 + 1.5 * grain(a) * smoothstep(0.16, 0.34, r)) + iris * 1.2 * smoothstep(0.3, 0.18, r);
	ir = mix(ir, iris * 0.18, smoothstep(0.34, 0.455, r));
	vec3 pupil = vec3(0.003);
	float is_blind = COLOR.r > 0.5 ? 0.0 : blind;   // the scarred side
	ir = mix(ir, vec3(0.36, 0.41, 0.40) * (0.85 + 0.2 * grain(a)), is_blind * 0.9);
	pupil = mix(pupil, vec3(0.30, 0.34, 0.34), is_blind * 0.9);
	vec3 c = mix(ir, pupil, 1.0 - smoothstep(0.165, 0.195, r));
	c = mix(c, white, smoothstep(0.455, 0.50, r));
	c = mix(c, vec3(0.010, 0.007, 0.006), dark);
	c *= mix(0.42, 1.0, smoothstep(0.42, 0.02, d.y));   // the upper lid's shadow
	ALBEDO = c;
	ROUGHNESS = 0.10;
	SPECULAR = 0.5;
}
