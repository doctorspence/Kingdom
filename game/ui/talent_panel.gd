class_name TalentPanel
extends PanelContainer
## Two pages of the menu book: medallions joined by bars, hung on the stone wall of a
## torchlit hall, with your character on a pedestal under an arch in the same room.
##   - Talents ("class"): your class's 12 talents, one point each, in 3 rows (row 2
##     opens after 3 points spent, row 3 after 6)
##   - Skill Tree ("path", from level 10): your path's tree, several points per skill
## Pointing at a medallion (or moving to it with keys or a gamepad) opens a box that
## tells everything about it. Free reset while standing at a shrine.

const PAGE := Vector2(1540, 880)
const BOARD := Rect2(34, 30, 900, 790)
const HALL := Rect2(972, 78, 534, 684)
const ROW_TOP := 66.0
const ROW_STEP := 150.0
const POINTS_AT := Vector2(812, 700)  # the round plate with the points left, on the board
const DISC := 88.0
const TABS_END := 71.0  # the tab strip ends here on the 1920 x 1080 stage
const BOX_WIDTH := 430.0
const ICONS := "res://assets/ui/skills/"
## Which drawing a class talent gets, from what it changes (first match wins).
const TALENT_ICONS := [["bleed", "claw"], ["crit", "crit"], ["cooldown", "hourglass"], ["duration", "hourglass"],
		["stamina", "wind"], ["health", "heart"], ["heal", "heart"], ["armor", "armor"], ["reduction", "armor"],
		["poise", "boot"], ["distance", "boot"], ["block", "shield"], ["parry", "shield"], ["threat", "skull"],
		["fury", "flame"], ["heavy", "fist"], ["range", "eye"], ["damage", "sword"]]

var player: Player

var _tab := "class"
var _canvas: Control
var _front: Control  # the title and the shade behind the tree, over the hall
var _shade: GradientTexture2D
var _nodes: Array[Medallion] = []
var _preview: CharacterPreview
var _reset: Button
var _close: Button
var _box: PanelContainer
var _box_text: RichTextLabel
var _shown: Resource  # the skill or talent the box describes
var _by_mouse := true  # the last thing used to move about: the mouse, or keys and gamepad

static var _icon_cache := {}


## One round button of the tree.
class Medallion:
	extends Button
	var panel: TalentPanel
	var entry: Resource  # SkillData or TalentData

	func _init(p: TalentPanel, e: Resource) -> void:
		panel = p
		entry = e
		custom_minimum_size = Vector2(DISC, DISC)
		size = custom_minimum_size
		for s in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		focus_entered.connect(func() -> void:
			if not panel._by_mouse:
				panel._describe(entry))
		mouse_entered.connect(func() -> void:
			panel._by_mouse = true
			panel._describe(entry))
		mouse_exited.connect(func() -> void:
			if panel._by_mouse and panel._shown == entry:
				panel._hide_box())

	func _draw() -> void:
		panel._draw_medallion(self)


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var page := Control.new()
	page.custom_minimum_size = PAGE
	add_child(page)

	# The hall fills the screen under the tabs; everything else lies on top of it.
	_preview = CharacterPreview.new()
	_preview.skill_hall = true
	page.add_child(_preview)
	_shade = UiStyle.radial([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0)], 0.45)
	_front = Control.new()
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	page.add_child(_front)

	_canvas = Control.new()
	_canvas.position = BOARD.position
	_canvas.size = BOARD.size
	_canvas.draw.connect(_draw_tree)
	page.add_child(_canvas)

	_reset = Button.new()
	_reset.position = Vector2(HALL.position.x, 786)
	_reset.size = Vector2(380, 44)
	_reset.pressed.connect(_on_reset)
	page.add_child(_reset)
	var close := Button.new()
	close.text = "Close"
	close.position = Vector2(HALL.position.x + 394, 786)
	close.size = Vector2(140, 44)
	close.pressed.connect(toggle)
	page.add_child(close)
	_close = close

	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", StoneStyle.box())
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.z_index = 10
	_box.visible = false
	_box_text = RichTextLabel.new()
	_box_text.bbcode_enabled = true
	_box_text.fit_content = true
	_box_text.scroll_active = false
	_box_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box_text.custom_minimum_size.x = BOX_WIDTH
	_box_text.add_theme_font_size_override("normal_font_size", 19)
	_box_text.add_theme_constant_override("line_separation", 2)
	_box.add_child(_box_text)
	page.add_child(_box)


## Keys and the gamepad move the choice about; the mouse points.
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	for a in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_focus_next", "ui_focus_prev"]:
		if event.is_action_pressed(a):
			_by_mouse = false


func toggle() -> void:
	if visible:
		visible = false
	else:
		open_page("path" if _has_tree() else "class")


func open_page(which: String) -> void:
	visible = true
	_fit_hall()
	_preview.show_player(player)
	_show_tab(which)


## Stretch the hall from the tabs down to the edges of the screen, whatever its shape.
func _fit_hall() -> void:
	var screen := get_viewport_rect().size
	var corner := (screen - Vector2(1920, 1080)) * 0.5 + Vector2(190, 115)  # where this page lies
	var top := (screen.y - 1080.0) * 0.5 + TABS_END
	_preview.position = Vector2(0, top) - corner
	_preview.size = Vector2(screen.x, screen.y - top)
	_preview.hall_spot = Rect2(HALL.position - _preview.position, HALL.size)


func _has_tree() -> bool:
	return player.stats.subclass != null and not player.stats.subclass.skills.is_empty()


# --- Building a tab ---------------------------------------------------------------

func _show_tab(which: String) -> void:
	_tab = which
	_hide_box()
	for m in _nodes:
		_canvas.remove_child(m)
		m.queue_free()
	_nodes.clear()
	var s := player.stats
	if which == "path":
		if _has_tree():
			for n in s.subclass.skills:
				_add_node(n, Vector2(BOARD.size.x * n.across, ROW_TOP + ROW_STEP * n.row))
	else:
		var seen := {}
		for t in s.class_data.talents:
			var i: int = seen.get(t.row, 0)
			seen[t.row] = i + 1
			_add_node(t, Vector2(BOARD.size.x * (0.14 + 0.24 * i), 96.0 + 210.0 * (t.row - 1)))
	_refresh()
	if not _nodes.is_empty():
		_first_choice().grab_focus()
	else:
		_close.grab_focus()


## Where the cursor starts: the first thing a point can go into, else the top one.
func _first_choice() -> Medallion:
	for m in _nodes:
		if _why_not(m.entry) == "":
			return m
	return _nodes[0]


func _add_node(entry: Resource, center: Vector2) -> void:
	var m := Medallion.new(self, entry)
	m.name = String(entry.get(&"id"))
	m.position = center - Vector2(DISC, DISC) * 0.5
	m.pressed.connect(_on_pick.bind(entry))
	_canvas.add_child(m)
	_nodes.append(m)


func _refresh() -> void:
	var at_shrine := _at_shrine()
	_reset.text = "Take all points back" if at_shrine else "Take points back (at a shrine)"
	_reset.disabled = not at_shrine
	_canvas.queue_redraw()
	_front.queue_redraw()
	for m in _nodes:
		m.queue_redraw()
	if _box.visible:
		_describe(_shown)


func _points_free() -> int:
	return player.stats.skill_points_free() if _tab == "path" else player.stats.talent_points_free()


# --- What a medallion knows ---------------------------------------------------------

func _rank_of(e: Resource) -> int:
	if e is SkillData:
		return player.stats.skill_rank(e.id)
	return 1 if (e as TalentData).id in player.stats.talents else 0


func _max_of(e: Resource) -> int:
	return (e as SkillData).max_rank if e is SkillData else 1


## Why a point can't go in ("" = it can).
func _why_not(e: Resource) -> String:
	var s := player.stats
	if e is SkillData:
		return s.why_not_raise(e)
	var t := e as TalentData
	if t.id in s.talents:
		return "Learned"
	if not s.row_open(t.row):
		return "Spend %d points in this tree first" % (CharacterStats.PROGRESSION.row2_points if t.row == 2 else CharacterStats.PROGRESSION.row3_points)
	return "" if s.talent_points_free() > 0 else "No talent points left"


func _hide_box() -> void:
	for m in _nodes:
		m.queue_redraw()
	_shown = null
	_box.visible = false


## Open the box beside this medallion with everything there is to know about it.
func _describe(e: Resource) -> void:
	for m in _nodes:
		m.queue_redraw()
	for m in _nodes:
		if m.entry == e:
			_shown = e
			_box_text.text = _box_lines(e)
			_box.visible = true
			_box.reset_size()
			_place_box.call_deferred(m)  # once the text has found its height
			return


func _place_box(m: Medallion) -> void:
	if not is_instance_valid(m) or not _box.visible:
		return
	_box.reset_size()
	var at := BOARD.position + m.position
	var x := at.x + DISC + 32.0
	if x + _box.size.x > PAGE.x - 20.0:
		x = at.x - 32.0 - _box.size.x
	_box.position = Vector2(x, clampf(at.y - 20.0, 10.0, maxf(10.0, PAGE.y - _box.size.y - 10.0)))


## The box's words, in BBCode.
func _box_lines(e: Resource) -> String:
	var s := player.stats
	var rank := _rank_of(e)
	var why := _why_not(e)
	var full := rank >= _max_of(e)
	var out := PackedStringArray([_line("Name", str(e.get(&"display_name")), UiStyle.IVORY)])
	if e is SkillData:
		var n := e as SkillData
		var a := n.ability
		out.append(_line("Rank", "%d of %d" % [rank, n.max_rank], UiStyle.IVORY))
		if not full:
			var need := n.level_for_next(rank)
			out.append(_line("Req'd level", str(need), UiStyle.BAD if s.level < need else UiStyle.IVORY))
		var details := n.text_at(rank)
		if a:
			details += " Cooldown %s s." % String.num(a.cooldown * s.mod_mult(String(a.id).trim_prefix("ability_") + "_cooldown_mult"), 1).trim_suffix(".0")
		else:
			details += " Always on."
		out.append(_line("Details", details, UiStyle.IVORY))
		if rank > 0 and not full:
			out.append(_line("Next rank", n.text_at(rank + 1), UiStyle.IVORY))
		for gain in [[5, n.bonus_5], [10, n.bonus_10]]:
			if gain[1] != "":
				out.append(_line("At rank %d" % gain[0], gain[1], UiStyle.GOOD if rank >= gain[0] else UiStyle.IVORY_DIM))
	else:
		out.append(_line("Details", (e as TalentData).description, UiStyle.IVORY))
	if full:
		out.append("[color=#%s]%s[/color]" % [UiStyle.GOLD_BRIGHT.to_html(false), "Fully learned"])
	elif why != "":
		out.append("[color=#%s]%s[/color]" % [UiStyle.BAD.to_html(false), why])
	else:
		out.append("[color=#%s]%s[/color]" % [UiStyle.GOOD.to_html(false), "Click to add a point" if _by_mouse else "Press to add a point"])
	return "\n".join(out)


static func _line(label: String, words: String, color: Color) -> String:
	return "[color=#f2cf4a]%s:[/color] [color=#%s]%s[/color]" % [label, color.to_html(false), words]


# --- Drawing ----------------------------------------------------------------------------

func _center(id: StringName) -> Vector2:
	for m in _nodes:
		if m.entry.get(&"id") == id:
			return m.position + m.size * 0.5
	return Vector2.INF


## The title over the character, and a soft shade that calms the wall behind the tree.
func _draw_front() -> void:
	if player == null or player.stats == null:
		return
	_front.draw_texture_rect(_shade, BOARD.grow_individual(150, 110, 90, 110), false)
	var s := player.stats
	var title := s.class_data.display_name
	if _tab == "path" and s.subclass:
		title = "%s, %s" % [s.subclass.display_name, s.subclass.tagline]
	elif _tab == "path":
		title = "Your path"
	StoneStyle.plate(_front, Rect2(HALL.position.x, 24, HALL.size.x, 44))
	UiStyle.text(_front, Vector2(HALL.position.x, 55), title, 25, UiStyle.GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_CENTER, HALL.size.x, UiStyle.serif_bold())


func _draw_tree() -> void:
	if player == null or player.stats == null:
		return
	if _tab == "path" and not _has_tree():
		_draw_no_tree()
		return
	if _tab == "path":
		for lit in [false, true]:  # unlit bars first, so lit ones lie on top
			for m in _nodes:
				for id in (m.entry as SkillData).requires:
					if (player.stats.skill_rank(id) > 0) == lit:
						_link(_center(id), m.position + m.size * 0.5, lit)
	else:
		var p := CharacterStats.PROGRESSION
		for gate in [[2, p.row2_points], [3, p.row3_points]]:
			var y: float = 96.0 + 210.0 * (gate[0] - 1) - 78.0
			var open := player.stats.row_open(gate[0])
			StoneStyle.bar(_canvas, PackedVector2Array([Vector2(30, y), Vector2(BOARD.size.x - 30, y)]), open)
			if not open:
				UiStyle.text(_canvas, Vector2(0, y - 12), "Opens after %d points" % gate[1], 17, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER, BOARD.size.x)
	# the points left, on a round plate
	var at := POINTS_AT
	StoneStyle.medal(_canvas, at, 72.0, Color(0.07, 0.065, 0.055), _points_free() > 0)
	UiStyle.text(_canvas, at + Vector2(-60, 8), str(_points_free()), 46, UiStyle.GOLD_BRIGHT if _points_free() > 0 else UiStyle.MUTED,
			HORIZONTAL_ALIGNMENT_CENTER, 120, UiStyle.serif_bold())
	UiStyle.text(_canvas, at + Vector2(-60, 28), "point" if _points_free() == 1 else "points", 16, UiStyle.IVORY_DIM, HORIZONTAL_ALIGNMENT_CENTER, 120)
	UiStyle.text(_canvas, at + Vector2(-60, 44), "left", 16, UiStyle.IVORY_DIM, HORIZONTAL_ALIGNMENT_CENTER, 120)


## The Skill Tree tab before there is a tree: say how to get one.
func _draw_no_tree() -> void:
	var s := player.stats
	var names := PackedStringArray()
	for sub in Subclasses.ALL:
		if sub.primary_class == s.class_data.id and sub.available:
			names.append(sub.display_name)
	var lines := ["Your skill tree opens at level %d" % Subclasses.CHOOSE_LEVEL, "Then rest at a shrine and choose a path:"]
	if s.subclass:
		names.clear()
		lines = ["The %s has no skill tree yet" % s.subclass.display_name, "Its abilities unlock by themselves as you gain levels."]
	elif s.level >= Subclasses.CHOOSE_LEVEL:
		lines = ["You are ready to choose a path", "Rest at a shrine and pick one:"]
	UiStyle.text(_canvas, Vector2(0, 330), lines[0], 34, UiStyle.GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_CENTER, BOARD.size.x)
	UiStyle.text(_canvas, Vector2(0, 380), lines[1], 22, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, BOARD.size.x)
	UiStyle.text(_canvas, Vector2(0, 416), ", ".join(names), 22, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, BOARD.size.x)


## A carved bar from a skill down to one that needs it, bent square.
func _link(a: Vector2, b: Vector2, lit: bool) -> void:
	var bend := b.y - DISC * 0.5 - 14.0
	var pts := PackedVector2Array([a, b]) if absf(a.x - b.x) < 1.0 \
			else PackedVector2Array([a, Vector2(a.x, bend), Vector2(b.x, bend), b])
	StoneStyle.bar(_canvas, pts, lit)
	StoneStyle.collar(_canvas, b - Vector2(0, DISC * 0.5 + 3.0), lit)


func _draw_medallion(m: Medallion) -> void:
	if player == null or player.stats == null:
		return
	var e := m.entry
	var c := m.size * 0.5
	var r := DISC * 0.5 - 6.0
	var rank := _rank_of(e)
	var ready_now := _why_not(e) == ""
	var lit := m.is_hovered() if _by_mouse else m.has_focus()  # only one glows
	var ability := (e as SkillData).ability if e is SkillData else null
	if ready_now and not lit:  # a faint shine where a point can go in
		for g in 3:
			m.draw_circle(c, r + 14.0 - g * 2.5, Color(UiStyle.GOLD_BRIGHT, 0.06))
	var fill := Color(0.24, 0.42, 0.36)  # always on: weathered green, an ability: red, the last skill: gold
	if ability:
		fill = Color(0.68, 0.17, 0.12)
	elif e is SkillData and (e as SkillData).max_rank == 1:
		fill = Color(0.66, 0.48, 0.16)
	if rank == 0:
		fill = fill.lerp(Color(0.13, 0.125, 0.11), 0.3 if ready_now else 0.72)
	if lit:
		fill = fill.lerp(Color(0.12, 0.85, 0.55), 0.6)
	StoneStyle.medal(m, c, r + 7.0, fill, rank > 0 or ready_now, lit)
	var flat := AbilityIcons.get_icon(ability) if ability else _icon(e)
	var tex := StoneStyle.relief(flat.resource_path.get_file().get_basename()) if flat else null
	if tex == null:
		tex = flat
	if tex:
		var s := r * 1.5
		m.draw_texture_rect(tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false,
				Color.WHITE if rank > 0 or lit else Color(0.72, 0.72, 0.7) if ready_now else Color(0.42, 0.42, 0.4))
	# the name, on a plate so the bar down to the next skill doesn't run through it
	var full := rank >= _max_of(e)
	var title := str(e.get(&"display_name"))
	var w := UiStyle.text_width(title, 17) + 16.0
	m.draw_style_box(StoneStyle.label(), Rect2(c.x - w * 0.5, m.size.y + 1.0, w, 23.0))
	UiStyle.text(m, Vector2(c.x - 110, m.size.y + 17), title, 17, UiStyle.IVORY if rank > 0 or ready_now else UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER, 220)
	# points spent, on a small black badge at the upper right
	var b := c + Vector2(r * 0.88, -r * 0.8)
	m.draw_circle(b + Vector2(1, 2), 16.0, Color(0, 0, 0, 0.5), true, -1.0, true)
	m.draw_circle(b, 15.0, Color(0.42, 0.37, 0.22) if rank > 0 else Color(0.2, 0.19, 0.15), true, -1.0, true)
	m.draw_circle(b, 13.0, Color(0.015, 0.015, 0.012), true, -1.0, true)
	UiStyle.text(m, b + Vector2(-16, 6), str(rank), 17, UiStyle.GOLD_BRIGHT if full else (UiStyle.IVORY if rank > 0 else UiStyle.MUTED),
			HORIZONTAL_ALIGNMENT_CENTER, 32, UiStyle.serif_bold())


static func _icon(e: Resource) -> Texture2D:
	var file := ""
	if e is SkillData:
		file = (e as SkillData).icon
	else:
		var keys := " ".join(PackedStringArray((e as TalentData).mods.keys()))
		file = "sword"
		for pair in TALENT_ICONS:
			if keys.contains(pair[0]):
				file = pair[1]
				break
	if not _icon_cache.has(file):
		var path := ICONS + file + ".svg"
		_icon_cache[file] = load(path) if ResourceLoader.exists(path) else null
	return _icon_cache[file]


# --- Spending and taking back -----------------------------------------------------------

func _on_pick(e: Resource) -> void:
	var learned := player.stats.raise_skill(e) if e is SkillData else player.stats.pick(e)
	if learned:
		Audio.sfx(&"gem_chime")
		player.save_character()
	_refresh()


func _on_reset() -> void:
	if not _at_shrine():
		return
	if _tab == "path":
		player.stats.reset_skills()
	else:
		player.stats.reset_talents()
	player.save_character()
	_refresh()


func _at_shrine() -> bool:
	return player.nearest_interactable() is Shrine
