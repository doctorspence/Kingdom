shader_type spatial;
// An eye with depth: a wet clear dome (the mesh bulges there) over an iris that lies a few millimetres behind it.
// UV is the direction from the middle of the ball (x and y), NORMAL the same direction, TANGENT the head's sideways axis.
// tex_eye: left half the iris (light and dark, amber, height), right half the white with its veins.
// COLOR.r = 1 for the character's left eye.
render_mode cull_back;

uniform sampler2D tex_eye : filter_linear_mipmap_anisotropic;
uniform vec3 iris = vec3(0.04, 0.023, 0.012);
uniform float dark = 0.0;
uniform float blind = 0.0;
uniform float look_aside = 0.0;
uniform float push = 0.0012;

const float BALL = 15.7;	// millimetres
const float IRIS = 6.15;
const float DOME = 8.4;

varying vec3 bowl;		// which way the iris under this point faces
varying vec3 ball_n;
varying float in_iris;

vec3 linear(vec3 c) {
	return pow(c, vec3(2.2));
}

void vertex() {
	// Seen as if it lay a millimetre deeper, so the lids, lashes and lid shadow always win over the ball
	// whatever the shape of the face. The picture itself does not move.
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 deeper = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) - vec4(0.0, 0.0, push, 0.0));
	p.z = deeper.z / deeper.w * p.w;
	POSITION = p;
}

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	d.x -= look_aside * 0.13;
	float dz = sqrt(max(1.0 - dot(d, d), 0.05));
	vec3 full = normalize(NORMAL);
	vec3 x = normalize(TANGENT);
	vec3 c0 = full - (UV.x * 2.0 - 1.0) * x;
	vec3 e0 = cross(x, c0);
	float d1 = UV.y * 2.0 - 1.0;
	float dz1 = sqrt(max(1.0 - dot(UV * 2.0 - 1.0, UV * 2.0 - 1.0), 0.05));
	float q0 = d1 * d1 + dz1 * dz1;
	vec3 z = normalize((dz1 * c0 + d1 * e0) / q0);
	vec3 y = normalize((d1 * c0 - dz1 * e0) / q0);
	vec2 mm = d * BALL;
	float r = length(mm);
	// the dome's own shape
	vec2 q = mm / DOME;
	vec3 dome = vec3(q, sqrt(max(1.0 - dot(q, q), 0.05)));
	float edge = smoothstep(IRIS * 1.10, IRIS * 0.86, r);
	vec3 nl = normalize(mix(vec3(d, dz), dome, edge * 0.85));
	vec3 v = normalize(VIEW);
	vec3 vl = vec3(dot(v, x), dot(v, y), dot(v, z));
	// look through the dome: where does the bent ray meet the iris
	vec3 bent = refract(-vl, nl, 1.0 / 1.336);
	float deep = 0.35 + 2.45 * max(1.0 - (r * r) / (IRIS * IRIS), 0.0);
	vec2 at = mm + bent.xy / max(-bent.z, 0.35) * deep;
	float ir = length(at) / IRIS;
	vec3 grain = texture(tex_eye, vec2(clamp(at.x / IRIS, -0.985, 0.985) * 0.25 + 0.25, 0.5 - clamp(at.y / IRIS, -0.985, 0.985) * 0.5)).rgb;
	vec3 white = linear(texture(tex_eye, vec2(clamp(d.x, -0.985, 0.985) * 0.25 + 0.75, 0.5 - d.y * 0.5)).rgb);
	float is_blind = COLOR.r > 0.5 ? 0.0 : blind;
	vec3 col = iris * (0.35 + 2.6 * grain.r * grain.r + 0.9 * grain.r);
	col = mix(col, col * vec3(1.55, 1.10, 0.62), grain.g * 0.55);
	col *= mix(1.0, 0.16, smoothstep(0.80, 1.0, ir));
	col = mix(col, vec3(0.36, 0.41, 0.40) * (0.7 + 0.4 * grain.r), is_blind * 0.9);
	vec3 pupil = mix(vec3(0.0015), vec3(0.30, 0.34, 0.34), is_blind * 0.9);
	col = mix(pupil, col, smoothstep(0.315, 0.365, ir));
	in_iris = smoothstep(IRIS * 1.055, IRIS * 0.93, r);
	// the rim where white and iris grow into each other is soft and a little grey-blue
	white = mix(white, vec3(0.20, 0.20, 0.21), 0.55 * smoothstep(IRIS * 1.20, IRIS * 1.0, r));
	vec3 c = mix(white * 0.92, col, in_iris);
	c = mix(c, vec3(0.012, 0.009, 0.008), dark);
	ALBEDO = c;
	ball_n = normalize(d.x * x + d.y * y + dz * z);
	bowl = normalize(z * 1.6 - (at.x * x + at.y * y) / IRIS * 0.55 + (grain.b - 0.4) * 0.25 * x);
	NORMAL = normalize(nl.x * x + nl.y * y + nl.z * z);
	ROUGHNESS = mix(0.16, 0.05, edge);
	SPECULAR = 0.5;
	AO = mix(0.82, 1.0, in_iris);
}

void light() {
	float wrap = 0.22;
	float w = clamp((dot(ball_n, LIGHT) + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
	// light bent by the dome gathers on the far side of the iris
	float i = clamp(dot(bowl, LIGHT) * 1.15 + 0.10, 0.0, 1.4);
	vec3 soft = mix(vec3(pow(w, 0.92), w, w * 1.0), vec3(i), in_iris);
	DIFFUSE_LIGHT += soft * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS + 0.004;
	float t = nh * nh * (a * a - 1.0) + 1.0;
	float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += min(a * a / (PI * t * t) * f * 0.25 * nl, 12.0) * ATTENUATION * LIGHT_COLOR;
}
