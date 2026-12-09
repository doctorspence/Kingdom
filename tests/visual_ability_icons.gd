extends Node
## Screenshot of all ability icons side by side (not a pass/fail check), big and
## at tile size, on each ability's own tile colour. Needs a window:
##   Godot_console.exe --path . --resolution 1920x1080 --script res://tests/run.gd -- visual_ability_icons
## Saves user://shots/ability_icons.png (%APPDATA%\Godot\app_userdata\Kingdom\shots).

var _abilities: Array[AbilityData] = []


func _ready() -> void:
	for c in Classes.ALL:
		_abilities.append_array(c.abilities)
	for s in Subclasses.ALL:
		_abilities.append_array(s.abilities)
	var canvas := Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(_draw_sheet.bind(canvas))
	add_child(canvas)
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/ability_icons.png")
	print("shot ability_icons")
	var missing := []
	for a in _abilities:
		if AbilityIcons.get_icon(a) == null:
			missing.append(a.id)
	print("abilities without an icon: ", missing)
	get_tree().quit()


func _draw_sheet(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), Color(0.07, 0.062, 0.055))
	for i in _abilities.size():
		var a := _abilities[i]
		var col := i % 6
		var row := int(i / 6.0)
		var cell := Vector2(80 + col * 300, 60 + row * 330)
		# big
		var big := Rect2(cell, Vector2(140, 140))
		c.draw_rect(big, a.icon_color.darkened(0.25))
		AbilityIcons.draw(c, a, big.grow(-14))
		# tile size (as in the menu book) and hotbar size
		var small := Rect2(cell + Vector2(160, 0), Vector2(48, 48))
		c.draw_rect(small, a.icon_color.darkened(0.25))
		AbilityIcons.draw(c, a, small.grow(-3))
		var tiny := Rect2(cell + Vector2(160, 60), Vector2(40, 40))
		c.draw_rect(tiny, a.icon_color.darkened(0.25))
		AbilityIcons.draw(c, a, tiny)
		UiStyle.text(c, cell + Vector2(0, 175), a.display_name, 22)
		UiStyle.text(c, cell + Vector2(0, 200), String(a.id), 15, UiStyle.MUTED)
