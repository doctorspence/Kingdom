class_name MapPanel
extends PanelContainer
## The map (M): a zone seen from above, hidden under fog until you've been
## there. Shows the shrines you found, your party, and you (DESIGN.md 11.4).
## At a shrine it doubles as the fast-travel screen: click a found shrine, in
## this zone or any other zone you've found shrines in.
##
## Mouse wheel (or the zoom buttons) zooms in and out; drag to pan when zoomed in.
## Zoom out past the whole zone and you see the realm: every zone laid out north to
## south as they join up. Click (or zoom in on) a zone there to open its map.

signal travel_chosen(shrine: Shrine)
## A shrine in another zone (the whole party travels there).
signal zone_travel_chosen(zone_id: String, shrine_id: String)

const MAP_PX := 600.0
const ZOOM_MAX := 5.0
const ZOOM_STEP := 1.25
## Every zone's map picture (tools/render_minimaps.gd), so zones you aren't in can be
## shown; CACHE_DIR keeps a fresh one of each zone you open the map in, as a fallback.
const MINIMAP := "res://maps/minimap_%s.png"
const CACHE_DIR := "user://map_cache"
## Zone id -> name (the zone you stand in uses its own ZoneTerrain.zone_name).
const ZONE_NAMES := {
	"tithelands": "The Tithelands",
	"highcrown": "Highcrown",
	"sallow_mire": "The Sallow Mire",
	"witch_hunter": "Blackthorn Vale",
}
## The realm view: zone id -> [centre x, centre z, size] in realm metres, as in
## Net.ZONE_ORIGINS (the Tithelands' village road runs straight on into Highcrown's
## war camp; the Mire lies north beyond the North Postern).
const REALM := {
	"sallow_mire": [38.0, -634.0, 400.0],
	"witch_hunter": [350.0, -675.0, 360.0],
	"highcrown": [0.0, -376.0, 460.0],
	"tithelands": [0.0, 0.0, 364.0],
}
## What the realm view leaves off each picture, in metres [west, north, east, south]: the sides the zones
## trim so that they touch (ZoneTerrain.trim_*; the zone next door is there instead).
const REALM_TRIM := {
	"sallow_mire": [0.0, 0.0, 68.0, 60.0],
	"highcrown": [0.0, 112.0, 0.0, 36.0],
}
const REALM_VIEW := ""
## Unexplored ground is hidden completely: a zone's map is only what you've uncovered,
## and a zone you've never set foot in isn't on the map at all (no name, no ground).
const FOG := 1.0

var player: Player
## True when opened from a shrine's "Travel" button.
var travel_mode := false

## The zone being looked at, or REALM_VIEW for the whole realm.
var view := REALM_VIEW
var _zoom := 1.0
var _pan := Vector2.ZERO  # top-left of the zone picture inside the canvas (px)

var _title: Label
var _hint: Label
var _tabs: HBoxContainer
var _canvas: Control
var _drawing: Control
var _travel_buttons: VBoxContainer
var _ground := {}  # zone id -> Texture2D (null: never seen)
var _fog := {}     # zone id -> ImageTexture
var _fog_stamp := {}  # zone id -> Exploration.fog_stamp its picture was made from
## Zone pictures being drawn on another thread, so the map opens at once: zone id -> {"task", "key", "image", "terrain"}.
var _painting := {}
var _fresh := {}   # zone id -> true: _ground holds the land as it is now
var _hits := []    # [canvas pos, zone id, shrine id] drawn this frame, for clicks
var _dragging := false
var _drag_moved := 0.0
var _refresh_timer := 0.0
var _say_time := 0.0


func _ready() -> void:
	visible = false
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 24)
	root.add_child(_title)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	root.add_child(_tabs)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	root.add_child(row)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(MAP_PX, MAP_PX)
	_canvas.clip_contents = true
	_canvas.gui_input.connect(_on_canvas_input)
	row.add_child(_canvas)
	_drawing = Control.new()
	_drawing.size = Vector2(MAP_PX, MAP_PX)
	_drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # soft fog edges
	_drawing.draw.connect(_draw_map)
	_canvas.add_child(_drawing)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(220, 0)
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	var zoom_row := HBoxContainer.new()
	zoom_row.add_theme_constant_override("separation", 6)
	side.add_child(zoom_row)
	for z in [["Zoom in", func() -> void: _zoom_by(ZOOM_STEP, _focus_point())],
			["Zoom out", func() -> void: _zoom_by(1.0 / ZOOM_STEP, _focus_point())]]:
		var b := Button.new()
		b.text = z[0]
		b.pressed.connect(z[1])
		zoom_row.add_child(b)
	var legend := Label.new()
	legend.text = "◆ shrine you found\n▲ you\n● party\n● raiders (camp Watchfires II)\n\nThe fog lifts as you explore."
	side.add_child(legend)
	_travel_buttons = VBoxContainer.new()
	_travel_buttons.add_theme_constant_override("separation", 6)
	side.add_child(_travel_buttons)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.modulate = Color(1, 1, 1, 0.7)
	root.add_child(_hint)
	Net.travel_started.connect(func(_z: String) -> void: _cache_here())


func open(p: Player, for_travel := false) -> void:
	player = p
	travel_mode = for_travel
	if p.zone() == null:
		return
	_show_zone(_here())
	_cache_here()
	_build_tabs()
	_build_travel_list()
	visible = true
	if travel_mode:
		for b in travel_buttons():
			b.grab_focus()
			break


func close() -> void:
	visible = false
	_dragging = false


## The fast-travel buttons on the right (one per found shrine, every zone).
func travel_buttons() -> Array[Button]:
	var out: Array[Button] = []
	for c in _travel_buttons.get_children():
		if c is Button and not c.is_queued_for_deletion():
			out.append(c)
	return out


## Look at a zone (its whole map), or REALM_VIEW.
func _show_zone(zone_id: String) -> void:
	view = zone_id
	_zoom = 1.0
	_pan = Vector2.ZERO
	_dragging = false
	if zone_id != REALM_VIEW:
		_load_zone(zone_id)
	else:
		for id: String in REALM:
			_load_zone(id)
	_refresh()


func _here() -> String:
	var z := player.zone() if player and is_instance_valid(player) else null
	return String(z.zone_id) if z else ""


func _key(zone_id: String) -> String:
	return "%s/%s" % [Net.world_name, zone_id]


func _zone_name(zone_id: String) -> String:
	if zone_id == _here():
		return player.zone().zone_name
	return ZONE_NAMES.get(zone_id, zone_id.capitalize())


func _zone_size(zone_id: String) -> float:
	if zone_id == _here():
		return player.zone().size
	var s := player.exploration.zone_size(_key(zone_id))
	if s > 0.0:
		return s
	return float(REALM[zone_id][2]) if REALM.has(zone_id) else 400.0


## Has the player been in this zone at all (any fog lifted, or a shrine found)?
func _visited(zone_id: String) -> bool:
	var key := _key(zone_id)
	return zone_id == _here() or player.exploration.revealed_fraction(key) > 0.0 \
			or not player.exploration.found_shrines(key).is_empty()


func _load_zone(zone_id: String) -> void:
	if _ground.get(zone_id) == null:
		var path := "%s/%s.png" % [CACHE_DIR, zone_id]
		var tex: Texture2D = null
		if ResourceLoader.exists(MINIMAP % zone_id):
			tex = load(MINIMAP % zone_id)
			if Net.ZONE_YAW.has(zone_id):
				var drawn := tex.get_image()
				if drawn.is_compressed():
					drawn.decompress()
				tex = ImageTexture.create_from_image(_north_up(drawn, zone_id))
		elif FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			if img:
				tex = ImageTexture.create_from_image(_north_up(img, zone_id))
		_ground[zone_id] = tex
	_update_fog(zone_id)


## The zone you're in: its map picture as the land is now. Drawing it takes a second or more, so it's drawn on another
## thread (it only reads the finished terrain) while the picture that came with the game shows, and kept on disk.
func _cache_here() -> void:
	var id := _here()
	if id == "" or _fresh.has(id) or _painting.has(id):
		return
	var terrain := player.zone()
	var key: String = terrain.call(&"_cache_key") if terrain.has_method(&"_cache_key") else ""
	if key != "":
		key = (key + (terrain.get_script() as Script).resource_path + "map1").sha256_text()
	var kept: Variant = BakeCache.fetch("map_" + id, key)
	if kept is Dictionary:
		_take_picture(id, Image.create_from_data(kept.w, kept.h, false, Image.FORMAT_RGB8, kept.data))
		return
	var job := {"key": key, "image": null, "terrain": terrain}
	job.task = WorkerThreadPool.add_task(func() -> void: job.image = terrain.map_image(256), false, "map picture")
	_painting[id] = job
	terrain.tree_exiting.connect(_finish_painting.bind(id), CONNECT_ONE_SHOT)  # never while the zone is taken away


func _exit_tree() -> void:
	for id: String in _painting.keys():
		_finish_painting(id)


## Waits for a zone's picture if it isn't done, and uses it.
func _finish_painting(id: String) -> void:
	if not _painting.has(id):
		return
	var job: Dictionary = _painting[id]
	_painting.erase(id)
	WorkerThreadPool.wait_for_task_completion(job.task)
	if is_instance_valid(job.terrain) and (job.terrain as Node).tree_exiting.is_connected(_finish_painting.bind(id)):
		(job.terrain as Node).tree_exiting.disconnect(_finish_painting.bind(id))
	var img: Image = job.image
	if img == null:
		return
	if job.key != "":
		BakeCache.store("map_" + id, job.key, {"w": img.get_width(), "h": img.get_height(), "data": img.get_data()})
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	img.save_png("%s/%s.png" % [CACHE_DIR, id])  # (kept in the zone's own metres, like what you've explored)
	_take_picture(id, img)


func _take_picture(id: String, img: Image) -> void:
	_fresh[id] = true
	_ground[id] = ImageTexture.create_from_image(_north_up(img, id))
	_drawing.queue_redraw()


## A picture drawn in a zone's own metres, turned as the zone stands in the realm.
func _north_up(img: Image, zone_id: String) -> Image:
	for i in posmod(roundi(-float(Net.ZONE_YAW.get(zone_id, 0.0)) / (PI / 2.0)), 4):
		img.rotate_90(CLOCKWISE)
	return img


## Fog as a picture: dim where you haven't been, clear where you have.
func _update_fog(zone_id: String) -> void:
	var key := _key(zone_id)
	var stamp := player.exploration.fog_stamp(key)
	if _fog.has(zone_id) and _fog_stamp.get(zone_id) == stamp:
		return
	_fog_stamp[zone_id] = stamp
	var img := Image.create_from_data(Exploration.GRID, Exploration.GRID, false, Image.FORMAT_RGBA8,
			player.exploration.fog_pixels(key, Color(0.03, 0.03, 0.035, FOG)))
	_fog[zone_id] = ImageTexture.create_from_image(_north_up(img, zone_id))


func _refresh() -> void:
	if view == REALM_VIEW:
		_title.text = "The realm"
	else:
		_title.text = "%s   —   %d%% explored" % [_zone_name(view), roundi(player.exploration.revealed_fraction(_key(view)) * 100.0)]
	if _say_time <= 0.0:
		var how := "Wheel: zoom (out far enough to see every zone)   Drag: move the map"
		if view == REALM_VIEW:
			how = "Click a zone to open its map   Wheel: zoom"
		_hint.text = ("Click a shrine to travel there.   Esc: close.   " if travel_mode else "M / Esc: close.   ") + how
	for b in _tabs.get_children():
		(b as Button).set_pressed_no_signal(String(b.get_meta(&"zone")) == view)
	_drawing.queue_redraw()


## One tab for the realm, and one per zone you've been to.
func _build_tabs() -> void:
	for c in _tabs.get_children():
		c.queue_free()
	var zones: Array[String] = [REALM_VIEW]
	for id: String in Net.ZONES:
		if _visited(id):
			zones.append(id)
	for id in zones:
		var b := Button.new()
		b.toggle_mode = true
		b.text = "The realm" if id == REALM_VIEW else _zone_name(id)
		b.set_meta(&"zone", id)
		b.set_pressed_no_signal(id == view)
		b.pressed.connect(func() -> void: _show_zone(id))
		_tabs.add_child(b)


func _build_travel_list() -> void:
	for c in _travel_buttons.get_children():
		c.queue_free()
	if not travel_mode:
		return
	var header := Label.new()
	header.text = "Travel to:"
	_travel_buttons.add_child(header)
	var here := _here()
	for s in player.found_shrines():
		var b := Button.new()
		b.text = s.shrine_name
		b.pressed.connect(func() -> void: travel_chosen.emit(s))
		_travel_buttons.add_child(b)
	for id: String in Net.ZONES:
		var found: Array = player.exploration.found_shrines(_key(id))
		if id == here or found.is_empty():
			continue
		var zone_label := Label.new()
		zone_label.text = _zone_name(id) + " (the whole party goes):"
		zone_label.modulate = Color(0.85, 0.78, 0.6)
		_travel_buttons.add_child(zone_label)
		for sid: String in found:
			var b := Button.new()
			b.text = _shrine_name(id, sid)
			b.pressed.connect(func() -> void: zone_travel_chosen.emit(id, sid))
			_travel_buttons.add_child(b)


func _shrine_name(zone_id: String, shrine_id: String) -> String:
	var info := player.exploration.shrine_info(_key(zone_id), shrine_id)
	return String(info[0]) if not info.is_empty() else shrine_id.capitalize()


## Show a short message under the map (instead of the big banner, which the map covers).
func say(text: String) -> void:
	_hint.text = text
	_say_time = 3.0


func _process(delta: float) -> void:
	for id: String in _painting.keys():
		if WorkerThreadPool.is_task_completed(_painting[id].task):
			_finish_painting(id)
	if not visible or player == null or not is_instance_valid(player):
		return
	_say_time -= delta
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 0.5
		if view == _here() or view == REALM_VIEW:
			_update_fog(_here())
		_refresh()


# --- Zoom and pan ---------------------------------------------------------------

## Where the zoom buttons zoom about: you, if you're on this map, else the middle.
func _focus_point() -> Vector2:
	if view != REALM_VIEW and view == _here():
		return _to_map(player.global_position)
	return Vector2(MAP_PX, MAP_PX) * 0.5


func _zoom_by(factor: float, about: Vector2) -> void:
	if view == REALM_VIEW:
		if factor > 1.0:
			var id := _zone_at(about)
			if id == "" or not _visited(id):
				id = _here() if _here() != "" else "tithelands"
			_show_zone(id)
		return
	var z := _zoom * factor
	if z < 0.999:
		_show_zone(REALM_VIEW)  # zoomed out past the whole zone: the realm
		return
	z = minf(z, ZOOM_MAX)
	# Keep the point under the cursor where it is.
	_pan = about - (about - _pan) * (z / _zoom)
	_zoom = z
	_clamp_pan()
	_drawing.queue_redraw()


func _clamp_pan() -> void:
	var s := MAP_PX * _zoom
	_pan = _pan.clamp(Vector2.ONE * (MAP_PX - s), Vector2.ZERO)


# --- Drawing --------------------------------------------------------------------

## Position (metres, in `zone_id`; default the zone on view) -> pixel on the canvas.
func _to_map(pos: Vector3, zone_id := "") -> Vector2:
	if zone_id == "":
		zone_id = view
	# Live things (you, the party, shrines here) are at world positions: into the zone's own
	# metres (the open world loads zones side by side). Saved shrine places already are.
	if zone_id == _here():
		pos = player.zone().to_zone(pos)
	pos = pos.rotated(Vector3.UP, float(Net.ZONE_YAW.get(zone_id, 0.0)))  # the picture has north at the top
	var r := _zone_rect(zone_id)
	var size := _zone_size(zone_id)
	return r.position + Vector2(pos.x / size + 0.5, pos.z / size + 0.5) * r.size


## Where a zone's picture is drawn on the canvas.
func _zone_rect(zone_id: String) -> Rect2:
	if view != REALM_VIEW:
		return Rect2(_pan, Vector2.ONE * MAP_PX * _zoom)
	# The realm: fit the zones you've been to in the canvas, north at the top.
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for id: String in REALM:
		if not _visited(id) and _here() != "":
			continue
		var r: Array = REALM[id]
		lo = lo.min(Vector2(r[0] - r[2] * 0.5, r[1] - r[2] * 0.5))
		hi = hi.max(Vector2(r[0] + r[2] * 0.5, r[1] + r[2] * 0.5))
	var k := (MAP_PX - 40.0) / maxf(hi.x - lo.x, hi.y - lo.y)
	var origin := Vector2(MAP_PX, MAP_PX) * 0.5 - (lo + hi) * 0.5 * k
	var z: Array = REALM.get(zone_id, [0.0, 0.0, 1.0])
	return Rect2(origin + Vector2(z[0] - z[2] * 0.5, z[1] - z[2] * 0.5) * k, Vector2.ONE * float(z[2]) * k)


## The part of a zone's picture the realm view shows (0..1 across it).
func _part(zone_id: String) -> Rect2:
	var t: Array = REALM_TRIM.get(zone_id, [0.0, 0.0, 0.0, 0.0])
	var size: float = REALM[zone_id][2]
	return Rect2(t[0] / size, t[1] / size, 1.0 - (t[0] + t[2]) / size, 1.0 - (t[1] + t[3]) / size)


func _zone_at(p: Vector2) -> String:
	for id: String in REALM:
		var r := _zone_rect(id)
		var part := _part(id)
		if Rect2(r.position + part.position * r.size, part.size * r.size).has_point(p):
			return id
	return ""


func _draw_map() -> void:
	_hits.clear()
	if player == null or not is_instance_valid(player):
		return
	_drawing.draw_rect(Rect2(Vector2.ZERO, Vector2(MAP_PX, MAP_PX)), Color(0.05, 0.05, 0.06))
	if view == REALM_VIEW:
		for id: String in REALM:
			_draw_zone(id, true)
	else:
		_draw_zone(view, false)


func _draw_zone(zone_id: String, small: bool) -> void:
	var c := _drawing
	var font: Font = ThemeDB.fallback_font
	var r := _zone_rect(zone_id)
	if not _visited(zone_id):
		return  # never been there: nothing on the map, not even its name
	var ground: Texture2D = _ground.get(zone_id)
	var part := _part(zone_id) if small else Rect2(0, 0, 1, 1)
	var on := Rect2(r.position + part.position * r.size, part.size * r.size)
	if ground:
		c.draw_texture_rect_region(ground, on, Rect2(part.position * ground.get_size(), part.size * ground.get_size()))
	else:
		c.draw_rect(on, Color(0.11, 0.11, 0.12))
	if _fog.has(zone_id):
		var fog: Texture2D = _fog[zone_id]
		c.draw_texture_rect_region(fog, on, Rect2(part.position * fog.get_size(), part.size * fog.get_size()))
	if small:
		var label := _zone_name(zone_id)
		c.draw_string(font, on.position + Vector2(6, 18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.88, 0.7))
	var here := zone_id == _here()
	# Shrines you found.
	var key := _key(zone_id)
	for sid: String in player.exploration.found_shrines(key):
		var pos := Vector3.ZERO
		var shrine_name := ""
		var node := Shrine.by_id(get_tree(), StringName(sid)) if here else null
		if node:
			pos = node.global_position
			shrine_name = node.shrine_name
		else:
			var info := player.exploration.shrine_info(key, sid)
			if info.is_empty():
				continue  # found before shrine places were kept: it's still in the list
			pos = Vector3(info[1], 0, info[2])
			shrine_name = info[0]
		var p := _to_map(pos, zone_id)
		var k := 0.7 if small else 1.0
		var diamond := PackedVector2Array([p + Vector2(0, -8) * k, p + Vector2(7, 0) * k, p + Vector2(0, 8) * k, p + Vector2(-7, 0) * k])
		c.draw_colored_polygon(diamond, Color(0.95, 0.72, 0.3))
		c.draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color(0, 0, 0, 0.8), 1.5)
		if not small:
			c.draw_string(font, p + Vector2(10, 5), shrine_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95, 0.88, 0.7))
		_hits.append([p, zone_id, sid])
	if not here:
		return
	if not small:
		# The cave entrance is always known.
		for n in get_tree().get_nodes_in_group(&"interactables"):
			var door := n as CaveDoor
			if door and door.beacon:
				var q := _to_map(door.global_position, zone_id)
				c.draw_circle(q, 7.0, Color(0, 0, 0, 0.85))
				c.draw_circle(q, 5.0, Color(1.0, 0.45, 0.15))
				c.draw_string(font, q + Vector2(10, 5), "The Gullet (cave)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.7, 0.45))
		# Watchfires level 2: raiders show on the map while the camp is raided.
		var camp := get_tree().get_first_node_in_group(&"camp") as Camp
		if camp and camp.raids and camp.raids.active and camp.level(&"watch") >= 2:
			for n in get_tree().get_nodes_in_group(&"enemies"):
				var raider := n as Enemy
				if raider and String(raider.name).begins_with("Raider_") and raider.state != Enemy.State.DEAD:
					c.draw_circle(_to_map(raider.global_position, zone_id), 4.0, Color(0.9, 0.15, 0.1))
		for n in get_tree().get_nodes_in_group(&"player"):
			var other := n as Player
			if other == null or other == player:
				continue
			var q := _to_map(other.global_position, zone_id)
			c.draw_circle(q, 5.0, Color(0.45, 0.75, 1.0))
			c.draw_string(font, q + Vector2(8, 4), other.player_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.88, 1.0))
	# You: an arrow pointing where you face.
	var me := _to_map(player.global_position, zone_id)
	var f := player.model.forward()
	var dir := Vector2(f.x, f.z).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.UP
	var side := Vector2(-dir.y, dir.x)
	var s := 0.7 if small else 1.0
	var arrow := PackedVector2Array([me + dir * 11.0 * s, me + (-dir * 7.0 + side * 7.0) * s, me - dir * 3.0 * s, me + (-dir * 7.0 - side * 7.0) * s])
	c.draw_colored_polygon(arrow, Color(1, 1, 1))
	c.draw_polyline(arrow + PackedVector2Array([arrow[0]]), Color(0, 0, 0), 1.5)


# --- Input ----------------------------------------------------------------------

func _on_canvas_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		_zoom_by(ZOOM_STEP if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP, mb.position)
		_canvas.accept_event()
		return
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_dragging = true
			_drag_moved = 0.0
		elif _dragging:
			_dragging = false
			if _drag_moved < 6.0:
				_click(mb.position)
		_canvas.accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm and _dragging and view != REALM_VIEW:
		_drag_moved += mm.relative.length()
		_pan += mm.relative
		_clamp_pan()
		_drawing.queue_redraw()
		_canvas.accept_event()


func _click(at: Vector2) -> void:
	# A shrine: travel there (from a shrine's Travel menu).
	if travel_mode:
		var best: Array = []
		var best_d := 14.0
		for h in _hits:
			var d := (h[0] as Vector2).distance_to(at)
			if d < best_d:
				best_d = d
				best = h
		if not best.is_empty():
			choose(best[1], best[2])
			return
	# The realm: open the zone you clicked.
	if view == REALM_VIEW:
		var id := _zone_at(at)
		if id != "" and _visited(id):
			_show_zone(id)


## Travel to a found shrine in any zone.
func choose(zone_id: String, shrine_id: String) -> void:
	if zone_id == _here():
		var s := Shrine.by_id(get_tree(), StringName(shrine_id))
		if s:
			travel_chosen.emit(s)
	else:
		zone_travel_chosen.emit(zone_id, shrine_id)
