shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled;
// Hanging cloth that sways in the wind (Tithelands overhaul round 2, item 4). No physics: a vertex wobble.
// Vertex data: UV.y = 0 at the line the cloth hangs from, 1 at the free hem (so the top stays put);
// COLOR.rgb = the cloth colour, COLOR.a = how torn the hem is (0 clean, 1 ragged).
// The wind blows along `wind_dir` in WORLD space (the same way for every piece, so the whole village leans together);
// MODEL_MATRIX is a rotation + uniform scale (1.3 on the Tithelands cottages) + move for these meshes, so its transpose takes the push back into mesh space.

uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 wind_dir = vec2(0.8, 0.6);
uniform float sway = 0.11;        // metres of push at the hem in a steady breeze
uniform float gust = 0.10;        // extra push in a gust
uniform float speed = 1.15;
uniform float flutter = 0.035;    // small fast ripple
uniform float weave_scale = 1.6;

varying float v_hang;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * speed;
	float h = UV.y;
	v_hang = h;
	float lag = h * 0.9;
	// a slow breeze that comes and goes, different at every spot
	float slow = 0.5 + 0.5 * sin(t * 0.9 + wp.x * 0.23 + wp.z * 0.19 - lag);
	float g = vnoise(vec2(t * 0.45 + wp.x * 0.11, wp.z * 0.13)) ;
	float push = (sway * slow + gust * g * g) * h * h;
	vec3 dir = vec3(wind_dir.x, 0.0, wind_dir.y);
	vec3 side = vec3(-wind_dir.y, 0.0, wind_dir.x);
	float ripple = sin(t * 3.7 + wp.x * 2.3 + wp.y * 3.1 + wp.z * 1.7 - lag * 2.0) * flutter * h;
	vec3 off = dir * push + side * (ripple + 0.35 * push * sin(t * 1.7 + wp.y * 2.0)) - vec3(0.0, 1.0, 0.0) * push * 0.35;
	// round 6: the cottages are scaled 1.3, so a rotation + uniform scale: the inverse is the transpose over the squared scale
	float k2 = max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.0001);
	VERTEX += (transpose(mat3(MODEL_MATRIX)) * off) / k2;
}

void fragment() {
	// ragged hem: bites out of the lower edge
	float tear = COLOR.a;
	if (tear > 0.01) {
		float n = vnoise(vec2(UV.x * 9.0, 3.0)) * 0.7 + vnoise(vec2(UV.x * 23.0, 7.0)) * 0.3;
		float edge = 1.0 - tear * (0.04 + 0.2 * n);
		if (UV.y > edge) {
			discard;
		}
	}
	vec3 tex = texture(weave, UV * weave_scale + vec2(0.0, 0.0)).rgb;
	float shade = mix(0.82, 1.0, v_hang);
	ALBEDO = COLOR.rgb * (0.3 + 0.5 * tex.r) * shade;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
