shader_type spatial;
// Highcrown's outside window glass: small lead-lined panes, no two quite alike, over a room with a fire in it. Laid by
// its place in the castle like the stone (castle_stone.gdshader), so it needs no UVs. `hour` is turned down by day and up
// at night by keep_daylight.gd, on the shared materials assets/castle/stone/leaded*.tres.

uniform float glow = 0.3;
uniform float hour = 1.0;
uniform vec3 fire : source_color = vec3(1.0, 0.60, 0.29);

varying vec3 op;
varying vec3 on;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

void fragment() {
	vec3 n = normalize(on);
	vec2 p = vec2(dot(op, normalize(vec3(n.z, 0.0, -n.x) + vec3(1e-5, 0.0, 0.0))), op.y);
	// Diamond panes, 13 cm across and 18 cm tall.
	vec2 q = vec2(p.x / 0.13 + p.y / 0.18, p.x / 0.13 - p.y / 0.18);
	vec2 cell = floor(q);
	vec2 f = abs(fract(q) - 0.5);
	float w = max(fwidth(q.x), 0.001);
	float lead = smoothstep(0.445 - w, 0.445 + w * 0.5, max(f.x, f.y));
	lead = mix(lead, 0.2, smoothstep(0.25, 0.8, w));   // far off the lines melt into the glass
	float a = hash(cell);
	float b = hash(cell + 17.0);
	// The light behind is uneven: brighter low down where the fire is, a few panes nearly blind with dirt.
	float lit = (0.15 + 1.0 * a * a) * (b > 0.75 ? 0.3 : 1.0);
	ALBEDO = mix(mix(vec3(0.045, 0.055, 0.05), vec3(0.06, 0.055, 0.035), b), vec3(0.05), lead);
	EMISSION = mix(fire, fire * vec3(0.85, 1.05, 0.75), b * 0.6) * glow * hour * lit * (1.0 - lead);
	ROUGHNESS = mix(0.18, 0.7, lead);
	SPECULAR = 0.5;
	// Each pane sits a little crooked in its lead, so they catch the sky one by one.
	vec3 tilt = vec3(a - 0.5, b - 0.5, hash(cell + 5.0) - 0.5) * 0.16;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n + tilt, 0.0)).xyz);
}
