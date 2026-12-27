extends Node3D
## Hunter's Snare: iron jaws on the ground. The first enemy to step in is hurt,
## bleeds and is held in place. Only the owner's copy springs; friends see theirs
## snap shut when the owner says so (AbilityCaster._net_snare_sprung).

const ARM_TIME := 0.5
const REACH := 1.1

var caster: AbilityCaster
var ability: AbilityData
var owned := false
var life := 30.0

var _age := 0.0
var _sprung := false
var _jaws: Array[Node3D] = []


func _ready() -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.2, 0.19, 0.18)
	iron.metallic = 0.6
	iron.roughness = 0.55
	var plate := CylinderMesh.new()
	plate.top_radius = 0.13
	plate.bottom_radius = 0.15
	plate.height = 0.04
	_part(plate, iron, Vector3(0, 0.03, 0), self)
	for side in [-1.0, 1.0]:
		var jaw := Node3D.new()
		add_child(jaw)
		jaw.position.y = 0.04
		_jaws.append(jaw)
		for i in 9:
			var a := PI * i / 8.0
			var at := Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42 * side)
			var link := BoxMesh.new()
			link.size = Vector3(0.18, 0.03, 0.035)
			var seg := _part(link, iron, at, jaw)
			seg.rotation.y = -a * side + PI * 0.5
			var tooth := CylinderMesh.new()
			tooth.top_radius = 0.0
			tooth.bottom_radius = 0.022
			tooth.height = 0.1
			tooth.radial_segments = 5
			_part(tooth, iron, at + Vector3(0, 0.06, 0), jaw)


func _part(mesh: Mesh, mat: Material, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	_age += delta
	if _sprung:
		return
	if _age > life:
		queue_free()
		return
	if not owned or _age < ARM_TIME or not is_instance_valid(caster):
		return
	for e in caster.enemies_in(global_position, REACH):
		caster.snare_sprung(self, e, ability)
		return


## The jaws snap shut; the trap is spent.
func spring() -> void:
	if _sprung:
		return
	_sprung = true
	Audio.sfx(&"shield_clack", global_position)
	CombatFx.sparks(global_position + Vector3.UP * 0.3, Vector3.UP)
	var t := create_tween()
	t.set_parallel(true)
	for i in _jaws.size():
		t.tween_property(_jaws[i], "rotation:x", deg_to_rad(-78.0 if i == 1 else 78.0), 0.07)
	t.chain().tween_interval(3.0)
	t.chain().tween_callback(queue_free)
