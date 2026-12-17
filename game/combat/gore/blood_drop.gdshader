shader_type spatial;
// One drop of blood in flight: a wet bead with a thin tail, drawn on a quad that turns round its
// line of flight to face the camera.
render_mode skip_vertex_transform, cull_disabled, depth_draw_never, specular_schlick_ggx, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.45, 0.018, 0.014);
varying vec3 v_right;
varying vec3 v_up;
varying vec3 v_out;

void vertex() {
	vec3 up = MODEL_MATRIX[1].xyz;
	float len = length(up);
	float wide = length(MODEL_MATRIX[0].xyz);
	vec3 pos = MODEL_MATRIX[3].xyz;
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - pos);
	// seen end on, a stretched drop is still a round one
	vec3 flat_up = up / max(len, 0.0001);
	vec3 right = cross(flat_up, to_cam);
	float side_on = length(right);
	right = side_on > 0.05 ? right / side_on : normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 seen_up = normalize(cross(to_cam, right));
	float seen_len = max(len * side_on, wide);
	// never thinner than about a pixel far away, or drops flicker out of sight
	wide = max(wide, distance(CAMERA_POSITION_WORLD, pos) * 0.0011);
	vec3 w = pos + right * VERTEX.x * 2.0 * wide + seen_up * VERTEX.y * 2.0 * max(seen_len, wide);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	v_right = (VIEW_MATRIX * vec4(right, 0.0)).xyz;
	v_up = (VIEW_MATRIX * vec4(seen_up, 0.0)).xyz;
	v_out = (VIEW_MATRIX * vec4(to_cam, 0.0)).xyz;
	NORMAL = v_out;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);  // +y = the way it flies
	float w = p.y > 0.35 ? sqrt(max(0.0, 1.0 - pow((p.y - 0.35) / 0.65, 2.0))) : pow(clamp((p.y + 1.0) / 1.35, 0.0, 1.0), 0.8);
	float x = p.x / max(w, 0.001);
	float edge = 1.0 - abs(x);
	ALPHA = smoothstep(0.0, 0.35, edge) * step(0.02, w);
	float z = sqrt(max(0.0, 1.0 - x * x));
	NORMAL = normalize(v_right * x * 0.9 + v_up * max(p.y - 0.35, 0.0) + v_out * max(z, 0.2));
	ALBEDO = tint * mix(1.0, 0.45, z);   // thin at the edge: light comes through
	BACKLIGHT = tint * 0.9;
	EMISSION = tint * 0.012;
	ROUGHNESS = 0.14;
	SPECULAR = 0.55;
}
