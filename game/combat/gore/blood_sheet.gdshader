shader_type spatial;
// Torn ropes and sheets of blood just off the blade: liquid that holds together for a moment,
// stretches along its flight, then comes apart into holes and threads. mist = 1 draws the fine
// red haze instead.
render_mode skip_vertex_transform, cull_disabled, depth_draw_never, specular_schlick_ggx, shadows_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.42, 0.016, 0.012);
uniform float mist = 0.0;
uniform float opacity = 1.0;
varying vec3 v_right;
varying vec3 v_up;
varying vec3 v_out;
varying flat vec4 v_life;

void vertex() {
	v_life = INSTANCE_CUSTOM;
	vec3 up = MODEL_MATRIX[1].xyz;
	float len = length(up);
	float wide = length(MODEL_MATRIX[0].xyz);
	vec3 pos = MODEL_MATRIX[3].xyz;
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - pos);
	vec3 flat_up = up / max(len, 0.0001);
	vec3 right = cross(flat_up, to_cam);
	float side_on = length(right);
	right = side_on > 0.05 ? right / side_on : normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 seen_up = normalize(cross(to_cam, right));
	vec3 w = pos + right * VERTEX.x * 2.0 * wide + seen_up * VERTEX.y * 2.0 * max(len * side_on, wide);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	v_right = (VIEW_MATRIX * vec4(right, 0.0)).xyz;
	v_up = (VIEW_MATRIX * vec4(seen_up, 0.0)).xyz;
	v_out = (VIEW_MATRIX * vec4(to_cam, 0.0)).xyz;
	NORMAL = v_out;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float age = clamp(v_life.y, 0.0, 1.0);
	vec2 shift = vec2(v_life.x * 7.31, v_life.x * 3.17);
	if (mist > 0.5) {
		float puff = max(0.0, 1.0 - dot(p, p));
		float n = texture(noise_tex, UV * 0.55 + shift).g;
		float fine = texture(noise_tex, UV * 1.6 + shift).b;
		ALPHA = puff * puff * smoothstep(0.25, 0.8, n * 0.75 + fine * 0.35) * (1.0 - age) * (1.0 - age) * opacity;
		ALBEDO = tint;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		BACKLIGHT = tint;
	} else {
		// strings run along the flight: the noise is squeezed that way
		vec2 q = vec2(UV.x * 0.42, UV.y * 0.16) + shift;
		float bend = texture(noise_tex, vec2(UV.y * 0.3, 0.0) + shift).g - 0.5;
		q.x += bend * 0.22;
		float h = texture(noise_tex, q).r;
		float taper = 1.0 - abs(p.x + bend * 0.7) * 1.15;
		float ends = smoothstep(0.0, 0.25, UV.y) * smoothstep(0.0, 0.3, 1.0 - UV.y);
		float body = h * 0.75 + texture(noise_tex, q * 3.1).r * 0.25;
		float cut = mix(0.42, 0.98, pow(age, 0.6));
		float v = body * clamp(taper, 0.0, 1.0) * ends * 1.35;
		ALPHA = smoothstep(cut, cut + 0.07, v) * opacity;
		float thick = smoothstep(cut, cut + 0.4, v);
		vec2 e = vec2(0.012, 0.0);
		float hx = texture(noise_tex, q + e.xy).r - texture(noise_tex, q - e.xy).r;
		float hy = texture(noise_tex, q + e.yx).r - texture(noise_tex, q - e.yx).r;
		NORMAL = normalize(v_out - v_right * hx * 4.0 + v_up * hy * 2.0);
		ALBEDO = tint * mix(1.0, 0.4, thick);
		BACKLIGHT = tint * (1.0 - thick);
		EMISSION = tint * 0.012;
		ROUGHNESS = 0.1;
		SPECULAR = 0.6;
	}
}
