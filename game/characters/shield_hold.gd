extends RefCounted
## Holds a shield clear of the arm behind it. Every player shield is modelled with its board 4 cm from
## the grip, but a forearm is 6 cm thick (10 cm in steel guards), so the arm came out through the face.
## fit() moves the board out from the fist, tips its elbow side a little further away, and puts a
## handle in the fist with a bracket to the board at each end.
##
## In the shield's own space the grip is at the origin, the handle runs along Y, the face is -X and the
## forearm goes back along +Z (tests/measure_shield_arm.gd prints where the arm is).
##
## Not a class_name: loaded with preload, so it needs no rescan of the project.

## The back of the board, as every shield is modelled.
const BOARD_BACK := -0.04
## How much further out the board is held (m).
const STAND_OFF := 0.07
## ... and how far it tips away from the elbow (degrees).
const TILT := 8.0

const HANDLE := 0.15   # grip length between the brackets


## The player's shields (data/shields/), by root node. Enemy shields (BD_shield, WK_heater_shield) are
## modelled for their own arms and stay as they are.
static func is_shield(item: Node3D) -> bool:
	var n := String(item.name)
	return n.begins_with("Weapon_shield_") or n in ["ShieldPlaceholder", "KiteShieldPlaceholder", "BucklerPlaceholder"]


## Moves everything in the shield but its grip point. Safe to call twice.
static func fit(item: Node3D) -> void:
	if item.has_meta(&"held_clear"):
		return
	item.set_meta(&"held_clear", true)
	var board := Transform3D(Basis(Vector3.UP, deg_to_rad(-TILT)), Vector3(-STAND_OFF, 0.0, 0.0))
	for c in item.get_children():
		if c is Node3D:
			c.transform = board * c.transform
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.20, 0.13, 0.08)
	wood.roughness = 0.9
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.25, 0.24, 0.23)
	iron.metallic = 0.8
	iron.roughness = 0.5
	var bar := CylinderMesh.new()
	bar.top_radius = 0.017
	bar.bottom_radius = 0.017
	bar.height = HANDLE
	bar.radial_segments = 8
	bar.rings = 0
	_add(item, "Handle", bar, wood, Vector3.ZERO)
	var reach := STAND_OFF - BOARD_BACK
	for s in [1.0, -1.0]:
		var b := BoxMesh.new()
		b.size = Vector3(reach + 0.025, 0.014, 0.03)
		_add(item, "Bracket", b, iron, Vector3(0.0125 - reach * 0.5, s * HANDLE * 0.5, 0.0))


static func _add(item: Node3D, n: String, mesh: Mesh, mat: Material, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	item.add_child(mi)
