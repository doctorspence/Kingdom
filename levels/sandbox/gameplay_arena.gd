extends Node3D
## Standalone F6 scene. Keep all training equipment and combat out of real saves.
const WEAPONS := ["iron_sword", "iron_dagger", "iron_mace", "iron_2h_sword", "boar_spear", "iron_bow"]
const FLOOR := preload("res://levels/common/graybox_wall.tres")
var player: Player
var yard: Node3D
var _pick := -1
var _saving := false
var _active := false
var _lines := ImmediateMesh.new()
var _ink := StandardMaterial3D.new()
var _readout := Label.new()
var _hint := Label.new()
var _last := Vector3.ZERO
var _accel := 0.0
var _platform: AnimatableBody3D
var _clock := 0.0


func _ready() -> void:
	if not OS.is_debug_build() or Net.mode != Net.Mode.OFFLINE:
		queue_free()
		return
	_saving = Net.save_settings_enabled
	_active = true
	Net.save_settings_enabled = false
	yard = preload("res://levels/sandbox/combat_test.tscn").instantiate()
	var partner := preload("res://game/enemies/marauder.tscn").instantiate()
	partner.position = Vector3(18, 0, -22)
	yard.get_node("Enemies").add_child(partner)
	add_child(yard)
	_build_course()
	_build_overlay()
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group(&"local_player") as Player


func _exit_tree() -> void:
	if _active:
		Net.save_settings_enabled = _saving


func _build_course() -> void:
	for i in 10:
		var height := (i + 1) * 0.20
		_block(Vector3(10.0, height / 2.0, 10.0 - i * 0.58), Vector3(3, height, 0.58))
	_block(Vector3(10, 1, 2.5), Vector3(3, 2, 4))
	_block(Vector3(15, 1.0, 7.4), Vector3(3, 0.18, 6.6), 18.0)
	_block(Vector3(15, 1, 2.4), Vector3(3, 2, 4))
	_block(Vector3(5, 0.095, 8), Vector3(3, 0.19, 0.55))
	_block(Vector3(5, 1.4, 3), Vector3(3, 2.8, 0.4))
	_platform = _block(Vector3(20, 0.08, 8), Vector3(3, 0.25, 3), 0.0, true) as AnimatableBody3D
	_mark(Vector3(10, 3, 3), "Steps    /    20 cm")
	_mark(Vector3(15, 3, 3), "Incline    /    18 degrees")
	_mark(Vector3(5, 3.2, 3), "Low step")
	_mark(Vector3(20, 3.6, 8), "Lift")
	_mark(Vector3(16, 3, -24), "Pair")
	_mark(Vector3(0, 3, -6), "Duel")


func _block(at: Vector3, size: Vector3, slope := 0.0, moving := false) -> PhysicsBody3D:
	var body: PhysicsBody3D = AnimatableBody3D.new() if moving else StaticBody3D.new()
	add_child(body)
	body.position = at
	body.rotation_degrees.x = slope
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = FLOOR
	var visible_box := MeshInstance3D.new()
	visible_box.mesh = mesh
	body.add_child(visible_box)
	return body


func _mark(at: Vector3, title: String) -> void:
	var sign := Label3D.new()
	sign.text = title
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = at
	sign.pixel_size = 0.009
	sign.modulate = Color("ffe1a5")
	add_child(sign)


func _build_overlay() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 45
	add_child(ui)
	ui.add_child(_hint)
	_hint.position = Vector2(465, 23)
	_hint.text = "PRACTICE     /     F12  Tuning      V  Diagnostics      B  Weapon      J  Refill      K  Reset foes      F4  Reset player"
	_hint.add_theme_font_size_override("font_size", 19)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.modulate = Color("ffe1a5")
	ui.add_child(_readout)
	_readout.position = Vector2(36, 355)
	_readout.add_theme_font_size_override("font_size", 21)
	_readout.add_theme_constant_override("outline_size", 6)
	_readout.visible = false
	var wire := MeshInstance3D.new()
	wire.mesh = _lines
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire)
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.vertex_color_use_as_albedo = true
	_ink.no_depth_test = true


func _unhandled_input(event: InputEvent) -> void:
	if not player or Net.typing or Net.in_menu or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_V:
			_readout.visible = not _readout.visible
			_lines.clear_surfaces()
		KEY_K:
			for enemy in yard.get_node("Enemies").get_children():
				enemy.reset_from_rest()
		KEY_J:
			if not player.is_out_of_fight():
				player.heal_from(player.max_health(), "Practice")
				player.restore_stamina(player.max_stamina())
				player._poise = player.max_poise()
		KEY_B:
			cycle_weapon()
		_:
			return
	get_viewport().set_input_as_handled()


func cycle_weapon() -> void:
	if player.state != Player.State.MOVE:
		return
	_pick = (_pick + 1) % WEAPONS.size()
	var item := ItemDB.get_item("item_" + WEAPONS[_pick])
	if item:
		var gear := player.inventory
		var set_id := str(gear.active_set)
		gear.equipped["main" + set_id] = ItemInstance.make(item, 1, ItemInstance.Rarity.COMMON)
		if item.weapon.two_handed:
			gear.equipped.erase("off" + set_id)
		else:
			gear.equipped["off" + set_id] = ItemInstance.make(ItemDB.get_item(&"item_iron_shield"), 1, ItemInstance.Rarity.COMMON)
		gear.changed.emit()
		_hint.text = _hint.text.split("     |     ")[0] + "     |     " + player.weapon.display_name


func _physics_process(delta: float) -> void:
	if not player:
		return
	_clock += delta
	_platform.position.y = 0.08 + 1.15 * (1.0 - cos(_clock * 1.4))
	_accel = (player.velocity - _last).length() / delta
	_last = player.velocity
	if not _readout.visible:
		return
	var p := player
	var state := p.state_name()
	var window := "Ready"
	if p.state == Player.State.ATTACK:
		window = "Active" if p._attack.in_hit_window() else ("Startup" if p._attack.t < p._attack.attack.hit_start else "Recovery")
		window += "  %.2f s" % p._attack.t
	var target := p.targeting.target
	var info := str(target.name) if is_instance_valid(target) else "Free"
	if target is Enemy:
		info += "   Poise %.0f   %s" % [target._poise, Enemy.State.keys()[target.state]]
	_readout.text = "\n".join([
		"%s   /   %s" % [state, p.model.current_anim()],
		"%s   /   %s" % [p.weapon.display_name, window],
		"Stamina %.0f   Poise %.0f   Last hit %.1f" % [p.stamina, p._poise, p.last_damage_dealt],
		"Invulnerable %.2f s   Parry %s   Stun %.2f s" % [p._iframe_timer, p.is_parrying(), maxf(p._stun_time - p._state_time, 0.0) if state in ["STAGGER", "GUARD_BREAK"] else 0.0],
		"Floor %s   Velocity %s   Accel %.1f" % [p.is_on_floor(), p.velocity.snapped(Vector3.ONE * 0.1), _accel],
		"Target   " + info,
		"%d FPS   Physics %.2f ms" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]])
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES, _ink)
	_outline(p, p._attack if p.state == Player.State.ATTACK else null, Color.CYAN if p.is_invulnerable() else Color.GREEN)
	for n in get_tree().get_nodes_in_group(&"hittable"):
		if n is Node3D and n.has_method("hit_radius") and p.global_position.distance_to(n.global_position) < 25:
			_outline(n, n._attack if n is Enemy and n.state == Enemy.State.ATTACK else null, Color.YELLOW if n == target else Color.CORAL)
	_lines.surface_end()


func _outline(actor: Node3D, attack: AttackRunner, color: Color) -> void:
	var radius: float = actor.call(&"hit_radius")
	var base := actor.global_position + Vector3.UP * 0.12
	for h in [0.0, 1.55]:
		_arc(base + Vector3.UP * h, Vector3.FORWARD, radius, TAU, color)
	for dir in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_line(base + dir * radius, base + dir * radius + Vector3.UP * 1.55, color)
	if attack and attack.attack:
		_arc(base + Vector3.UP * 0.85, actor.model.forward(), attack.attack.reach,
				deg_to_rad(attack.attack.arc_degrees), Color.RED if attack.in_hit_window() else Color.ORANGE)


func _arc(origin: Vector3, facing: Vector3, radius: float, angle: float, color: Color) -> void:
	var last := origin
	for i in 25:
		var point := origin + facing.rotated(Vector3.UP, (i / 24.0 - 0.5) * angle) * radius
		_line(last, point, color)
		last = point
	_line(last, origin, color)


func _line(a: Vector3, b: Vector3, color: Color) -> void:
	_lines.surface_set_color(color)
	_lines.surface_add_vertex(a)
	_lines.surface_set_color(color)
	_lines.surface_add_vertex(b)
