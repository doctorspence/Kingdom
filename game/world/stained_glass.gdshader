shader_type spatial;
// The Chapel's 12th-century windows from inside: round medallions one above another on a red and blue ground, small
// pieces of thick glass held in lead, a beaded border. UV is in meters from the middle of the sill; UV2 is the window's
// (width, height). `hour` is turned down at night by keep_daylight.gd, like assets/castle/hall/glass.tres.

uniform float glow = 1.0;
uniform float hour = 1.0;

varying flat vec2 size;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

// Distance to a cross pattee of half-size s.
float cross_of(vec2 q, float s) {
	vec2 a = abs(q);
	float l = max(a.x, a.y);
	float m = min(a.x, a.y);
	return max(m - 0.16 * s - 0.30 * l, l - s);
}

void vertex() {
	size = UV2;
}

void fragment() {
	const vec3 ruby = vec3(0.62, 0.045, 0.05);
	const vec3 blue = vec3(0.06, 0.16, 0.58);
	const vec3 gold = vec3(0.90, 0.58, 0.16);
	const vec3 green = vec3(0.08, 0.34, 0.16);
	const vec3 pale = vec3(0.78, 0.78, 0.62);
	vec2 p = UV;
	float hw = size.x * 0.5;
	float px = max(fwidth(p.x), fwidth(p.y));
	float spring = size.y - hw;
	// How far in from the window's edge.
	float edge = p.y > spring ? hw - length(p - vec2(0.0, spring)) : min(hw - abs(p.x), p.y);
	float border = hw * 0.16;
	float lead = 1e3;   // distance to the nearest lead
	vec3 col;
	vec2 cell;
	if (edge < border) {
		float run = p.y > spring ? atan(p.y - spring, abs(p.x)) * hw + spring : p.y;
		float k = floor(run / (border * 1.3));
		float f = fract(run / (border * 1.3));
		col = mod(k, 2.0) < 0.5 ? gold : (mod(k, 4.0) < 1.5 ? green : ruby);
		cell = vec2(k, sign(p.x) + 7.0);
		lead = min(min(f, 1.0 - f) * border * 1.3, min(border - edge, edge));
	} else {
		float r0 = hw - border * 1.35;
		float step_ = r0 * 2.12;
		float n = max(1.0, floor((size.y - border * 2.0) / step_));
		float pitch = (size.y - border * 2.0) / n;
		float k = clamp(floor((p.y - border) / pitch), 0.0, n - 1.0);
		vec2 q = vec2(p.x, p.y - border - (k + 0.5) * pitch);
		float r = length(q);
		float a = atan(q.y, q.x);
		if (r < r0) {
			if (r > r0 * 0.80) {   // a beaded ring
				float g = a / 6.2831853 * 20.0;
				col = mod(floor(g), 2.0) < 0.5 ? pale : gold;
				cell = vec2(floor(g), k + 30.0);
				lead = min(min(r0 - r, r - r0 * 0.80), min(fract(g), 1.0 - fract(g)) * r0 * 0.28);
			} else if (mod(k, 2.0) < 0.5) {   // the Order's cross on blue
				float c = cross_of(q, r0 * 0.60);
				float g = floor((a + 0.7853982) / 1.5707963);
				col = c < 0.0 ? ruby * 1.25 : blue;
				cell = c < 0.0 ? vec2(step(abs(q.x), abs(q.y)), k + 40.0) : vec2(g, k + 50.0);
				lead = min(abs(c), r0 * 0.80 - r);
				if (c > 0.0) {
					lead = min(lead, min(abs(q.x - q.y), abs(q.x + q.y)) * 0.707);
				} else {
					lead = min(lead, abs(max(abs(q.x), abs(q.y)) - r0 * 0.17));
				}
			} else {   // a flower of eight petals on ruby
				float s = fract(a / 6.2831853 * 8.0) - 0.5;
				float pet = r0 * (0.42 + 0.20 * cos(s * 6.2831853));
				bool in_pet = r < pet && r > r0 * 0.17;
				col = r < r0 * 0.17 ? gold : (in_pet ? (mod(floor(a / 6.2831853 * 8.0), 2.0) < 0.5 ? pale : green * 1.3) : ruby);
				cell = vec2(floor(a / 6.2831853 * 8.0), k + (in_pet ? 60.0 : 70.0));
				lead = min(min(abs(r - pet), abs(r - r0 * 0.17)), r0 * 0.80 - r);
				if (r > r0 * 0.17) {
					lead = min(lead, (0.5 - abs(s)) * r * 0.785);
				}
			}
		} else {   // the ground between: small lozenges
			vec2 g = vec2(p.x + p.y, p.x - p.y) / (r0 * 0.36);
			cell = floor(g) + 90.0;
			col = mod(cell.x + cell.y, 2.0) < 0.5 ? blue : (mod(cell.x, 3.0) < 0.5 ? green : ruby);
			vec2 f = min(fract(g), 1.0 - fract(g)) * r0 * 0.25;
			lead = min(min(f.x, f.y), min(r - r0, edge - border));
		}
		lead = min(lead, abs(p.y - border - pitch * (k + 1.0)) + (k > n - 1.5 ? 1.0 : 0.0));
	}
	// Iron bars across, every 60 cm.
	float bar = abs(fract(p.y / 0.6) - 0.5) * 0.6;
	float w = 0.006 + px * 0.5;
	float dark = 1.0 - smoothstep(w, w + px + 0.002, lead);
	dark = max(dark, 1.0 - smoothstep(0.010, 0.014 + px, bar));
	dark = mix(dark, 0.22, smoothstep(0.02, 0.09, px));
	// No two pieces alike; streaks and bubbles in the thick glass; dirt gathering against the lead.
	float h = hash(cell);
	float h2 = hash(cell + 13.0);
	col *= 0.55 + 0.75 * h;
	col = mix(col, col.gbr, 0.05 * h2);
	col *= 0.86 + 0.14 * sin(p.x * 90.0 * (0.5 + h) + p.y * 40.0 * (h2 - 0.5) + h * 6.0);
	col *= mix(0.55, 1.0, smoothstep(0.0, 0.03, lead));
	ALBEDO = mix(col * 0.12, vec3(0.03), dark);
	EMISSION = col * glow * hour * (1.0 - dark);
	ROUGHNESS = mix(0.2, 0.7, dark);
	SPECULAR = 0.4;
}
