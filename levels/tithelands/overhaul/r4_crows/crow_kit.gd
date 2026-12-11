extends RefCounted
## The round-2 crow, shared (moved verbatim from r2_crows.gd in round 4): a chunky low-poly crow mesh with its wings
## flapped by a vertex shader from per-instance custom data (phase, open, amp), and the day and night materials.
## Used by OverhaulCrows (r2_crows.gd) and OverhaulPerchCrows (r4_crows.gd). Same look and behaviour as before.
## Custom data per instance: x = flap phase, y = wing open (0 folded .. 1 spread), z = flap amplitude.


static func material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

varying float v_shade;
varying float v_beak;

void vertex() {
	float span = COLOR.r;
	v_shade = COLOR.g;
	v_beak = COLOR.b;
	if (span > 0.0) {
		float s = VERTEX.x >= 0.0 ? 1.0 : -1.0;
		float ax = abs(VERTEX.x) - 0.06;
		float phase = INSTANCE_CUSTOM.x;
		float open = INSTANCE_CUSTOM.y;
		float amp = INSTANCE_CUSTOM.z;
		// folded: the wing lies back along the body
		vec3 f = vec3(s * (0.085 + ax * 0.10), VERTEX.y * 0.4 + 0.05, VERTEX.z - ax * 0.62);
		// spread: swing about the shoulder, the tip lags behind the root
		float th = 0.12 + sin(phase - span * 1.1) * 0.75 * amp;
		vec3 w = vec3(s * (0.06 + ax * cos(th)), VERTEX.y + ax * sin(th), VERTEX.z);
		VERTEX = mix(f, w, smoothstep(0.0, 1.0, open));
	}
}

void fragment() {
	vec3 dark = vec3(0.025, 0.022, 0.022);
	vec3 warm = vec3(0.07, 0.058, 0.055);
	vec3 beak = vec3(0.30, 0.27, 0.22);
	vec3 c = mix(dark, warm, v_shade);
	c = mix(c, beak, v_beak);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.85, v_beak);
	SPECULAR = 0.04;
	METALLIC = 0.0;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## Round 3 (T8): the night look. Same wing shader, but unshaded and fog-free, so ambient light and fog cannot lift the
## near-black feathers to grey; a faint rim keeps the outline readable and the body is 30 % larger so a bird is still
## a speck at 30 m. No emission.
static func night_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;

varying float v_beak;

void vertex() {
	float span = COLOR.r;
	v_beak = COLOR.b;
	if (span > 0.0) {
		float s = VERTEX.x >= 0.0 ? 1.0 : -1.0;
		float ax = abs(VERTEX.x) - 0.06;
		float phase = INSTANCE_CUSTOM.x;
		float open = INSTANCE_CUSTOM.y;
		float amp = INSTANCE_CUSTOM.z;
		vec3 f = vec3(s * (0.085 + ax * 0.10), VERTEX.y * 0.4 + 0.05, VERTEX.z - ax * 0.62);
		float th = 0.12 + sin(phase - span * 1.1) * 0.75 * amp;
		vec3 w = vec3(s * (0.06 + ax * cos(th)), VERTEX.y + ax * sin(th), VERTEX.z);
		VERTEX = mix(f, w, smoothstep(0.0, 1.0, open));
	}
	VERTEX *= 1.3;
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	vec3 c = vec3(0.003, 0.003, 0.004) + vec3(0.010, 0.011, 0.014) * rim;
	ALBEDO = mix(c, vec3(0.012, 0.011, 0.010), v_beak * 0.6);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func _ring_pts(z: float, hw: float, hh: float, cy: float, sides: int) -> Array:
	var out := []
	for i in sides:
		var a := TAU * float(i) / float(sides) + PI / float(sides)
		out.append(Vector3(cos(a) * hw, cy + sin(a) * hh, z))
	return out


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


static func build_mesh(mat: Material = null) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lift := 0.11  # body centre above the feet
	var body := Color(0, 0.0, 0)
	var belly := Color(0, 0.6, 0)
	# body rings: z, half width, half height, centre y, shade
	var rings := [
		[-0.20, 0.025, 0.02, 0.0, 0.0],
		[-0.12, 0.065, 0.055, 0.0, 0.0],
		[-0.02, 0.105, 0.095, 0.01, 0.2],
		[0.08, 0.095, 0.09, 0.025, 0.4],
		[0.15, 0.06, 0.06, 0.075, 0.1],
		[0.21, 0.07, 0.07, 0.105, 0.0],
		[0.265, 0.045, 0.045, 0.10, 0.0],
	]
	var sides := 6
	var prev := _ring_pts(rings[0][0], rings[0][1], rings[0][2], rings[0][3] + lift, sides)
	for r in range(1, rings.size()):
		var q: Array = rings[r]
		var cur := _ring_pts(q[0], q[1], q[2], q[3] + lift, sides)
		for i in sides:
			var j := (i + 1) % sides
			# lower half is lighter (belly): shade by ring and side
			var sa := Color(0, float(rings[r - 1][4]) + (0.25 if prev[i].y < lift else 0.0), 0)
			var sb := Color(0, float(q[4]) + (0.25 if cur[i].y < lift else 0.0), 0)
			var sa2 := Color(0, float(rings[r - 1][4]) + (0.25 if prev[j].y < lift else 0.0), 0)
			var sb2 := Color(0, float(q[4]) + (0.25 if cur[j].y < lift else 0.0), 0)
			_tri(st, prev[i], cur[i], cur[j], sa, sb, sb2)
			_tri(st, prev[i], cur[j], prev[j], sa, sb2, sa2)
		prev = cur
	# close the tail end
	var first := _ring_pts(rings[0][0], rings[0][1], rings[0][2], rings[0][3] + lift, sides)
	for i in range(1, sides - 1):
		_tri(st, first[0], first[i + 1], first[i], body, body, body)
	# head cap
	for i in range(1, sides - 1):
		_tri(st, prev[0], prev[i], prev[i + 1], body, body, body)
	# beak: a short four-sided cone, lighter, slightly down-curved
	var bk := Color(0, 0.2, 1.0)
	var bz := 0.262
	var by := 0.098 + lift
	var bb := [Vector3(-0.026, by + 0.022, bz), Vector3(0.026, by + 0.022, bz), Vector3(0.022, by - 0.026, bz), Vector3(-0.022, by - 0.026, bz)]
	var tip := Vector3(0.0, by - 0.012, bz + 0.14)
	for i in 4:
		_tri(st, bb[i], bb[(i + 1) % 4], tip, bk, bk, bk)
	# tail: a flat fan, slightly drooping
	var tc := Color(0, 0.0, 0)
	var t0 := Vector3(-0.045, 0.01 + lift, -0.13)
	var t1 := Vector3(0.045, 0.01 + lift, -0.13)
	var t2 := Vector3(0.075, -0.02 + lift, -0.40)
	var t3 := Vector3(0.0, -0.025 + lift, -0.43)
	var t4 := Vector3(-0.075, -0.02 + lift, -0.40)
	_tri(st, t0, t1, t3, tc, tc, tc)
	_tri(st, t0, t3, t4, tc, tc, tc)
	_tri(st, t1, t2, t3, tc, tc, tc)
	# legs: two thin prisms down to the ground
	var leg := Color(0, 0.0, 0.7)
	for s in [-1.0, 1.0]:
		var lx: float = s * 0.045
		var top := lift - 0.03
		var l0 := Vector3(lx - 0.012, top, 0.02)
		var l1 := Vector3(lx + 0.012, top, 0.02)
		var l2 := Vector3(lx, top, 0.045)
		var f0 := Vector3(lx - 0.012, 0.0, 0.0)
		var f1 := Vector3(lx + 0.012, 0.0, 0.0)
		var f2 := Vector3(lx, 0.0, 0.07)
		_tri(st, l0, f0, f1, leg, leg, leg)
		_tri(st, l0, f1, l1, leg, leg, leg)
		_tri(st, l1, f1, f2, leg, leg, leg)
		_tri(st, l1, f2, l2, leg, leg, leg)
		_tri(st, l2, f2, f0, leg, leg, leg)
		_tri(st, l2, f0, l0, leg, leg, leg)
	# wings: five spans out to 0.52 m each side, a leading edge and a ragged trailing edge
	for s in [-1.0, 1.0]:
		var xs := [0.06, 0.19, 0.32, 0.43, 0.54]
		var lead := [0.07, 0.06, 0.03, -0.01, -0.06]
		var trail := [-0.13, -0.17, -0.20, -0.23, -0.17]
		for k in range(4):
			var sp0 := float(k) / 4.0 + 0.001
			var sp1 := float(k + 1) / 4.0
			var cw0 := Color(sp0, 0.0, 0)
			var cw1 := Color(sp1, 0.0, 0)
			var a0 := Vector3(s * xs[k], 0.03 + lift, lead[k])
			var a1 := Vector3(s * xs[k + 1], 0.03 + lift, lead[k + 1])
			var d0 := Vector3(s * xs[k], 0.03 + lift, trail[k])
			var d1 := Vector3(s * xs[k + 1], 0.03 + lift, trail[k + 1])
			if s > 0.0:
				_tri(st, a0, a1, d1, cw0, cw1, cw1)
				_tri(st, a0, d1, d0, cw0, cw1, cw0)
			else:
				_tri(st, a0, d1, a1, cw0, cw1, cw1)
				_tri(st, a0, d0, d1, cw0, cw0, cw1)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat if mat else material())
	return mesh
