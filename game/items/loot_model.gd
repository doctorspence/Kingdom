extends RefCounted
## The 3D model of an item as it lies on the ground (used by loot_drop.gd).
##
## Where the shape comes from, first that exists:
##   1. assets/loot_models/<item id>.scn: the model behind its inventory icon, for
##      items with no proper model of their own (tools/build_loot_models.gd);
##   2. the weapon or shield as you hold it;
##   3. the armor piece as you wear it, without a body in it.
## Weapons, shields and clothes are laid flat; potions, helms and boots stand.
##
## Not a class_name: loaded with preload, so it needs no rescan of the project.

const STAND_INS := "res://assets/loot_models/%s.scn"
## Nothing is shown smaller than this across (meters), so rings can be seen.
const MIN_SIZE := 0.38
## Gap above the ground, so flat things don't flicker into it.
const LIFT := 0.015


## A node whose origin is on the ground under the middle of the item.
## null if the item has no model at all.
static func build(base: ItemData) -> Node3D:
	var scene: PackedScene = null
	var path := STAND_INS % base.id
	if ResourceLoader.exists(path):
		scene = load(path)
	elif base.weapon and base.weapon.visual_scene:
		scene = base.weapon.visual_scene
	elif base.shield and base.shield.visual_scene:
		scene = base.shield.visual_scene
	else:
		scene = base.model_scene
	if scene == null:
		return null
	var source := scene.instantiate()
	# Only the shapes: worn armor drops its skin and skeleton and lies as it was built.
	var shapes := Node3D.new()
	var found: Array = source.find_children("*", "MeshInstance3D", true, false)
	if source is MeshInstance3D:
		found.append(source)
	var box := AABB()
	var first := true
	for n in found:
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		copy.material_override = mi.material_override
		for s in mi.get_surface_override_material_count():
			copy.set_surface_override_material(s, mi.get_surface_override_material(s))
		copy.transform = _within(mi, source)
		shapes.add_child(copy)
		var b := copy.transform * copy.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	source.free()
	if first:
		shapes.free()
		return null

	var turn := _lay(base, box)
	var turned := Transform3D(turn, Vector3.ZERO) * box
	var longest := maxf(turned.size.x, maxf(turned.size.y, turned.size.z))
	var grow := maxf(1.0, MIN_SIZE / maxf(longest, 0.01))
	# bottom on the ground, middle over the origin
	var middle := turned.get_center()
	var offset := Vector3(-middle.x, -turned.position.y, -middle.z) * grow + Vector3.UP * LIFT
	shapes.transform = Transform3D(turn.scaled(Vector3.ONE * grow), offset)
	var out := Node3D.new()
	out.add_child(shapes)
	return out


## The turn that lays the item down. Handles run along +Y, so a weapon, shield or
## piece of clothing is tipped onto whichever of its other two sides is thinner.
static func _lay(base: ItemData, box: AABB) -> Basis:
	var flat := base.weapon != null or base.shield != null \
			or base.slot in [ItemData.Slot.CHEST, ItemData.Slot.LEGS, ItemData.Slot.CLOAK]
	if not flat:
		return Basis.IDENTITY
	if box.size.x < box.size.z:
		return Basis(Vector3.BACK, -PI * 0.5)   # the pack's shields face -X: face up
	return Basis(Vector3.RIGHT, -PI * 0.5)      # +Z (a blade's flat, a shirt's front) up


static func _within(n: Node, root_: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root_:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
