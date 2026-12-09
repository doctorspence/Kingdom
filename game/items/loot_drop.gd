extends Node3D
## An item lying on the ground: its own 3D model with a faint shimmer, a light
## beam colored by rarity (Uncommon and up), and its name when you're close.
## Interact to pick it up. A won roll reserves it for the winner.

const LootModel := preload("res://game/items/loot_model.gd")

var drop_id := 0
var item: ItemInstance
var rolling := false
var owner_peer := 0
var owner_name := ""

var _label: Label3D
var _model: Node3D
var _shimmer: StandardMaterial3D
var _time := 0.0


func _ready() -> void:
	add_to_group(&"interactables")
	var color := item.color()
	_add_model(color)
	if item.rarity >= ItemInstance.Rarity.UNCOMMON:
		var beam := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.06
		cyl.bottom_radius = 0.12
		cyl.height = 3.0 + item.rarity
		var bmat := StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.albedo_color = Color(color.r, color.g, color.b, 0.35)
		bmat.emission_enabled = true
		bmat.emission = color
		bmat.emission_energy_multiplier = 2.0
		cyl.material = bmat
		beam.mesh = cyl
		beam.position.y = cyl.height * 0.5
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.25 + 0.4 * item.rarity
	light.omni_range = 2.5
	light.position.y = 0.8
	add_child(light)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.004
	_label.font_size = 40
	_label.outline_size = 8
	_label.modulate = color
	_label.position.y = 0.7
	_label.no_depth_test = true
	add_child(_label)


## The item itself, lying at a random angle (the same on every player's screen).
func _add_model(color: Color) -> void:
	_model = LootModel.build(item.base)
	if _model == null:  # no model at all: a plain bundle
		var bundle := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.35, 0.2, 0.35)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = item.base.icon_color
		mesh.material = mat
		bundle.mesh = mesh
		bundle.position.y = 0.1
		_model = Node3D.new()
		_model.add_child(bundle)
	_shimmer = StandardMaterial3D.new()
	_shimmer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shimmer.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shimmer.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shimmer.albedo_color = Color(color.r, color.g, color.b, 0.02)
	for m in _model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_overlay = _shimmer
	add_child(_model)
	_model.rotation.y = fposmod(drop_id * 2.39996, TAU)
	_settle.call_deferred()


## Rest the model on the ground under it, tipped with the slope.
func _settle() -> void:
	if not is_inside_tree():
		return
	var from := global_position + Vector3.UP * 0.8
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var normal: Vector3 = hit.normal
	if normal.y < 0.6:
		return  # a wall or an edge: leave it level
	var yaw := _model.rotation.y
	_model.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal.normalized())) * Basis(Vector3.UP, yaw),
			Vector3(global_position.x, (hit.position as Vector3).y, global_position.z))
	_model.reset_physics_interpolation()


func _process(delta: float) -> void:
	_time += delta
	# a glint that comes and goes, so the item still reads as itself most of the time
	_shimmer.albedo_color.a = 0.01 + 0.09 * pow(maxf(0.0, sin(_time * 2.2)), 6.0)
	var me := get_tree().get_first_node_in_group(&"local_player") as Node3D
	_label.visible = me != null and me.global_position.distance_to(global_position) < 8.0
	_label.text = item.display_name() + ("  (rolling...)" if rolling else ("  (%s's)" % owner_name if owner_peer != 0 else ""))


func get_interact_text() -> String:
	if rolling:
		return "%s: waiting for the roll" % item.display_name()
	if owner_peer != 0 and owner_peer != multiplayer.get_unique_id():
		return "%s: won by %s" % [item.display_name(), owner_name]
	return "Pick up %s" % item.display_name()


func interact(player: Node3D) -> void:
	if rolling or (owner_peer != 0 and owner_peer != multiplayer.get_unique_id()):
		return
	Loot.request_pickup(drop_id, player as Player)
