shader_type spatial;
// Knife-cut grooves in the chests' oak (game/world/chest_models.gd). Each groove is a flat strip on the board,
// shaded as a V cut. UV.x = metres along the cut, UV.y = -1 to 1 across it.
uniform vec3 wood : source_color = vec3(0.25, 0.185, 0.125);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float a = abs(UV.y);
	if (a > 0.72 + 0.28 * noise(vec2(UV.x * 260.0, UV.y * 1.5))) {
		discard;
	}
	ALBEDO = wood * mix(0.22, 1.05, smoothstep(0.0, 0.85, a)) * mix(0.75, 1.2, noise(UV * vec2(400.0, 3.0)));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	AO = mix(0.35, 1.0, a);
	NORMAL = normalize(NORMAL - normalize(BINORMAL) * sign(UV.y) * 0.9 * smoothstep(0.0, 0.2, a));
}
