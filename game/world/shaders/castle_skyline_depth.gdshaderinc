// Shared by the skyline shaders. The castle reaches past the camera's draw distance (600 m), so everything
// farther than `near_edge` is pulled in toward the camera in depth only: it looks exactly the same size and in
// the same place, hills in front still hide it, and its own walls keep their order.
uniform float near_edge = 400.0;   // metres in front of the camera; nothing of the castle is nearer
const float SQUEEZE = 0.1;

vec4 skyline_clip(mat4 projection, mat4 view, vec3 world) {
	vec3 v = (view * vec4(world, 1.0)).xyz;
	float d = -v.z;
	if (d > near_edge) {
		v *= (near_edge + (d - near_edge) * SQUEEZE) / d;
	}
	return projection * vec4(v, 1.0);
}
