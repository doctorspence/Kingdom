shader_type particles;
// Blood in the air: thrown in a flat fan (the plane of the cut), slowed by the air, pulled down.
// The emitter's -Z is the way it flies, its X the width of the fan; its scale is the force.
// Each particle's Y axis follows its flight and stretches with speed (blood_drop / blood_sheet
// turn it to the camera).

uniform float speed_min = 1.5;
uniform float speed_max = 6.0;
uniform float speed_bias = 1.7;       // above 1: most are slow, a few fly far
uniform float fan_side = 0.6;         // half width of the fan (radians)
uniform float fan_up = 0.28;          // half thickness (radians)
uniform float size_min = 0.005;
uniform float size_max = 0.022;
uniform float size_bias = 2.5;        // above 1: mostly fine drops
uniform float stretch = 0.35;         // longer by this much per m/s
uniform float stretch_max = 5.0;
uniform float drag = 0.6;
uniform float fall = 9.8;
uniform float grow = 0.0;             // size added over its life (times its size)
uniform float emit_radius = 0.03;

float rnd(uint n) {
	n = (n ^ 61u) ^ (n >> 16u);
	n *= 9u;
	n = n ^ (n >> 4u);
	n *= 0x27d4eb2du;
	n = n ^ (n >> 15u);
	return float(n) / 4294967295.0;
}

void start() {
	uint s = NUMBER * 16u + RANDOM_SEED;
	mat3 em = mat3(EMISSION_TRANSFORM);
	float force = length(em[2]);
	em = em / max(force, 0.001);
	float a = (rnd(s) + rnd(s + 1u) - 1.0) * fan_side;
	float b = (rnd(s + 2u) + rnd(s + 3u) - 1.0) * fan_up;
	vec3 dir = normalize(em * vec3(sin(a), sin(b), -cos(a) * cos(b)));
	float speed = mix(speed_min, speed_max, pow(rnd(s + 4u), speed_bias)) * force;
	VELOCITY = dir * speed;
	vec3 at = em * ((vec3(rnd(s + 5u), rnd(s + 6u), rnd(s + 7u)) - 0.5) * 2.0 * emit_radius);
	CUSTOM = vec4(rnd(s + 8u), 0.0, mix(size_min, size_max, pow(rnd(s + 9u), size_bias)), mix(0.7, 1.0, rnd(s + 10u)));
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + at;
}

void process() {
	CUSTOM.y += DELTA / (LIFETIME * CUSTOM.w);
	if (CUSTOM.y > 1.0) {
		ACTIVE = false;
	}
	float size = CUSTOM.z;
	// small drops are held back more by the air
	VELOCITY *= max(0.0, 1.0 - drag * DELTA * (1.0 + 0.004 / max(size, 0.002)));
	VELOCITY.y -= fall * DELTA;
	size *= 1.0 + grow * CUSTOM.y;
	float v = length(VELOCITY);
	vec3 y = v > 0.01 ? VELOCITY / v : vec3(0.0, 1.0, 0.0);
	vec3 x = normalize(cross(y, abs(y.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 z = cross(x, y);
	TRANSFORM[0].xyz = x * size;
	TRANSFORM[1].xyz = y * size * min(1.0 + v * stretch, stretch_max);
	TRANSFORM[2].xyz = z * size;
}
