class_name ShadowBudget
extends Node
## Point and spot lights that cast shadows multiply the geometry drawn (every
## shadowing campfire or torch re-draws everything around it). Only the nearest
## few get shadows; the rest keep their light but not their shadow. Lights that
## never had shadows on (the player's lantern) are left alone.

## How many lights may cast shadows at once.
@export var budget := 3
## Lights farther from the camera than this never cast shadows (meters).
@export var max_distance := 40.0

var _lights: Array[Light3D] = []
var _scope: Node
var _tick := 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_find_lights()


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.25
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_apply_budget(cam.global_position)


func _apply_budget(camera_position: Vector3) -> void:
	var ranked: Array = []
	for i in range(_lights.size() - 1, -1, -1):
		var light := _lights[i]
		if not is_instance_valid(light) or not _scope.is_ancestor_of(light) or light.get_viewport() != get_viewport():
			_lights.remove_at(i)
			continue
		ranked.append([light.global_position.distance_to(camera_position), light])
	ranked.sort_custom(func(a, b): return a[0] < b[0])
	var used := 0
	for r in ranked:
		var l: Light3D = r[1]
		# A light that already has shadows keeps them a little longer, so two lights at
		# a similar distance don't swap shadows back and forth as you run past.
		var had: bool = l.shadow_enabled
		var on: bool = used < budget and r[0] <= max_distance + (6.0 if had else 0.0)
		if on:
			used += 1
		if l.shadow_enabled != on:
			l.shadow_enabled = on


func _find_lights() -> void:
	# In the realm the zones are siblings of Core. In a standalone zone the
	# parent is already the whole scene. Scan once, then track streamed lights.
	_scope = get_parent()
	if _scope.get_parent() and _scope.get_parent().is_in_group(&"realm"):
		_scope = _scope.get_parent()
	for light in _scope.find_children("*", "Light3D", true, false):
		_remember(light)
	get_tree().node_added.connect(_remember)


func _remember(node: Node) -> void:
	if not node is Light3D or node is DirectionalLight3D:
		return
	var light := node as Light3D
	if not light.shadow_enabled and not light.has_meta(&"shadow_wanted"):
		return
	if light.get_viewport() != get_viewport() or not _scope.is_ancestor_of(light) or _lights.has(light):
		return
	light.set_meta(&"shadow_wanted", true)
	_lights.append(light)
