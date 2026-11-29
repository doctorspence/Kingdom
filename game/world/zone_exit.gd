class_name ZoneExit
extends Node3D
## The way out of a zone into the next one (CASTLE_SWAMP_PLAN.md). The party
## gathers in the box; once every player in the game has stood in it for
## `gather_time` seconds, the host moves everyone (Net.travel). A sign above it
## says where it goes and how many have gathered, the same on every machine.

## Zone id to go to (a key of Net.ZONES).
@export var to_zone := "highcrown"
## The Arrivals child in the next zone where the party appears.
@export var arrival := "from_tithelands"
## What the sign calls the place.
@export var place_name := "Highcrown"
## The box players stand in: width (x), height (y), depth (z), centered on this node.
@export var size := Vector3(6, 4, 4)
@export var gather_time := 3.0
## Height of the sign above the node.
@export var sign_height := 2.6
## "culvert": also build a stone drain mouth with a torn grate at the back of the box
## (its -Z side), for exits that are not in a gate the map already has.
@export_enum("none", "culvert") var style := "none"

var _label: Label3D
var _held := 0.0
var _last_text := ""
var _gone := false


func _ready() -> void:
	add_to_group(&"zone_exits")
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.pixel_size = 0.006
	_label.outline_size = 10
	_label.modulate = Color(0.92, 0.86, 0.7)
	_label.no_depth_test = false
	_label.position = Vector3(0, sign_height, 0)
	_label.text = "To %s" % place_name
	_label.visible = false
	add_child(_label)
	if style == "culvert":
		_culvert()


## A low stone arch in a bank of earth, black inside, its grate torn open on one side.
func _culvert() -> void:
	var stone: Material = load("res://levels/common/materials/dark_stone.tres")
	var iron: Material = load("res://levels/common/materials/iron.tres")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.01, 0.01, 0.012)
	var back := -size.z * 0.5
	var w := size.x * 0.55
	for part: Array in [
		[Vector3(-w * 0.5 - 0.6, 1.3, back), Vector3(1.2, 2.6, 1.6), stone],
		[Vector3(w * 0.5 + 0.6, 1.3, back), Vector3(1.2, 2.6, 1.6), stone],
		[Vector3(0, 2.9, back), Vector3(w + 2.6, 0.8, 1.8), stone],
		[Vector3(0, 1.3, back - 0.7), Vector3(w, 2.6, 0.2), dark],
		[Vector3(0, 1.4, back - 2.0), Vector3(w + 6.0, 4.2, 2.6), stone],
	]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[1]
		mi.mesh = bm
		mi.material_override = part[2]
		mi.position = part[0]
		add_child(mi)
	for i in 6:
		var bar := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = 0.04
		cm.height = 2.6 if i < 3 else 0.9
		bar.mesh = cm
		bar.material_override = iron
		bar.position = Vector3(-w * 0.45 + i * w * 0.18, 2.6 - cm.height * 0.5, back - 0.4)
		bar.rotation.z = 0.0 if i < 3 else 0.35
		add_child(bar)


## Is `pos` (world) inside the gathering box?
func contains(pos: Vector3) -> bool:
	var local := to_local(pos)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5 \
			and local.y >= -1.0 and local.y <= size.y


func _physics_process(delta: float) -> void:
	# Everyone sees the sign when they are near it.
	var me := get_tree().get_first_node_in_group(&"local_player") as Node3D
	_label.visible = me != null and me.global_position.distance_to(global_position) < 18.0
	if _gone or not multiplayer.is_server():
		return
	var total := 0
	var inside := 0
	for p in get_tree().get_nodes_in_group(&"player"):
		# Everyone counts, dead or alive: a friend who has only just joined (their state
		# not synced yet) must not be left behind.
		if p.is_queued_for_deletion():
			continue
		total += 1
		if contains((p as Node3D).global_position):
			inside += 1
	if inside == 0:
		_held = 0.0
		_set_text("To %s" % place_name)
		return
	if inside < total:
		_held = 0.0
		_set_text("To %s\nWaiting for the party (%d/%d)" % [place_name, inside, total])
		return
	_held += delta
	var left := ceili(maxf(gather_time - _held, 0.0))
	_set_text("To %s\nTravelling in %d..." % [place_name, left])
	if _held >= gather_time:
		_gone = true
		_set_text("To %s\nTravelling..." % place_name)
		Net.travel(to_zone, arrival)


func _set_text(text: String) -> void:
	if text == _last_text:
		return
	_last_text = text
	_show_text(text)
	if multiplayer.has_multiplayer_peer() and not multiplayer.get_peers().is_empty():
		_net_text.rpc(text)


@rpc("authority", "call_remote", "unreliable_ordered")
func _net_text(text: String) -> void:
	_show_text(text)


func _show_text(text: String) -> void:
	_label.text = text
