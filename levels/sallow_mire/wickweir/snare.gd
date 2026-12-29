extends Node3D
## Thorn sigils close in time with the cast. The outer circle stays fixed.
## Keep the danger boundary stationary until impact.

# Matches Cast order in witch.gd.
const INKS = [Color("ffce75"), Color("bcea35"), Color("f24fff")]
var _thorns := MeshInstance3D.new()
var _edge := MeshInstance3D.new()
var _cord := MeshInstance3D.new()
var _stain := MeshInstance3D.new()
var _thread := StandardMaterial3D.new()
var _film := StandardMaterial3D.new()


func _ready() -> void:
	top_level = true
	for mat in [_thread, _film]:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for piece in [_edge, _cord, _stain, _thorns]:
		add_child(piece)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.material_override = _thread
	var rim := TorusMesh.new()
	rim.inner_radius = 0.94
	rim.outer_radius = 1
	rim.rings = 40
	rim.ring_segments = 5
	_edge.mesh = rim
	_cord.mesh = rim
	_cord.position.y = 0.035
	var pool := CylinderMesh.new()
	pool.top_radius = 1
	pool.bottom_radius = 1
	pool.height = 0.012
	pool.radial_segments = 40
	_stain.mesh = pool
	_stain.material_override = _film
	var tips := SurfaceTool.new()
	tips.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var outward := Vector3.FORWARD.rotated(Vector3.UP, TAU*i/12)
		var across := outward.cross(Vector3.UP)
		var foot := outward * 0.86
		var elbow := outward * 0.74 + Vector3.UP * 0.45 + across * 0.095
		var tip := outward * (0.43 if i % 2 == 0 else 0.64) + Vector3.UP
		for signum in [-1, 1]:
			var p: Vector3 = foot + across * 0.067 * signum
			for vertex in [p, foot, elbow, p, elbow, tip]:
				tips.add_vertex(vertex)
	_thorns.mesh = tips.commit()
	_thread.cull_mode = BaseMaterial3D.CULL_DISABLED


func draw_trap(circle: Vector3, floor_y: float, windup: float, strike: float, kind: int) -> void:
	global_position = Vector3(circle.x, floor_y + 0.085, circle.y)
	scale = Vector3(circle.z, 1, circle.z)
	var ink: Color = INKS[kind]
	_thread.albedo_color = Color(ink, 0.95 if windup > 0 else strike)
	_film.albedo_color = Color(ink, 0.08 + windup * 0.22 if windup > 0 else strike * 0.52)
	_cord.scale = Vector3.ONE * maxf(0.01, 1.0 - windup)
	_cord.visible = strike <= 0
	_thorns.scale.y = 0.014 + windup * 0.15 + sin(PI * sqrt(strike)) * 1.34
	_thorns.rotation.y = windup * 0.5 if strike <= 0 else 0.5
