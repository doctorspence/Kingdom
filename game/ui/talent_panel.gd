class_name TalentPanel
extends PanelContainer
## The Talents page (T / D-pad left): round medallions joined by lines, with your
## character on a pedestal beside them. Two tabs:
##   - your class: 12 talents, one point each, in 3 rows (row 2 opens after 3
##     points spent, row 3 after 6)
##   - your path (from level 10): the skill tree, several points per skill
## Free reset while standing at a shrine. Works with mouse, keyboard and gamepad
## (the medallions take focus).

const TREE := Vector2(900, 730)
const DISC := 88.0
const ICONS := "res://assets/ui/skills/"
## Which drawing a class talent gets, from what it changes (first match wins).
const TALENT_ICONS := [["bleed", "claw"], ["crit", "crit"], ["cooldown", "hourglass"], ["duration", "hourglass"],
		["stamina", "wind"], ["health", "heart"], ["heal", "heart"], ["armor", "armor"], ["reduction", "armor"],
		["poise", "boot"], ["distance", "boot"], ["block", "shield"], ["parry", "shield"], ["threat", "skull"],
		["fury", "flame"], ["heavy", "fist"], ["range", "eye"], ["damage", "sword"]]

var player: Player

var _tab := "class"
var _tabs := {}  # "class" / "path" -> Button
var _points: Label
var _canvas: Control
var _nodes: Array[Medallion] = []
var _preview: CharacterPreview
var _name: Label
var _rank: Label
var _info: Label
var _next: Label
var _reset: Button
var _shown: Resource  # the skill or talent the card describes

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
		focus_entered.connect(func() -> void: panel._describe(entry))
		mouse_entered.connect(func() -> void: panel._describe(entry))

	func _draw() -> void:
		panel._draw_medallion(self)


func _ready() -> void:
	visible = false
	var page := HBoxContainer.new()
	page.add_theme_constant_override("separation", 28)
	add_child(page)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	page.add_child(left)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	left.add_child(top)
	for t in ["class", "path"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(190, 42)
		b.toggle_mode = true
		b.pressed.connect(_show_tab.bind(t))
		top.add_child(b)
		_tabs[t] = b
	_points = _label(24, UiStyle.GOLD_BRIGHT)
	_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_points)
	_canvas = Control.new()
	_canvas.custom_minimum_size = TREE
	_canvas.draw.connect(_draw_tree)
	left.add_child(_canvas)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(right)
	_preview = CharacterPreview.new()
	_preview.custom_minimum_size = Vector2(540, 470)
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_preview)
	_name = _label(28, UiStyle.GOLD_BRIGHT)
	right.add_child(_name)
	_rank = _label(18, UiStyle.GOLD)
	right.add_child(_rank)
	_info = _label(19, UiStyle.IVORY)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(540, 84)
	right.add_child(_info)
	_next = _label(18, UiStyle.IVORY_DIM)
	_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next.custom_minimum_size = Vector2(540, 76)
	right.add_child(_next)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	right.add_child(row)
	_reset = Button.new()
	_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset.pressed.connect(_on_reset)
	row.add_child(_reset)
	var close := Button.new()
	close.text = "Close (T)"
	close.pressed.connect(toggle)
	row.add_child(close)


func _label(font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func toggle() -> void:
	visible = not visible
	if visible:
		_preview.show_player(player)
		_show_tab("path" if _has_tree() and player.stats.skill_points_free() > 0 else ("path" if _tab == "path" and _has_tree() else "class"))


func _has_tree() -> bool:
	return player.stats.subclass != null and not player.stats.subclass.skills.is_empty()


# --- Building a tab ---------------------------------------------------------------

func _show_tab(which: String) -> void:
	_tab = which
	for m in _nodes:
		_canvas.remove_child(m)
		m.queue_free()
	_nodes.clear()
	var s := player.stats
	(_tabs["class"] as Button).text = s.class_data.display_name
	var path_tab := _tabs["path"] as Button
	path_tab.text = s.subclass.display_name if s.subclass else "Path (level %d)" % Subclasses.CHOOSE_LEVEL
	path_tab.disabled = not _has_tree()
	for t in _tabs:
		(_tabs[t] as Button).set_pressed_no_signal(t == which)
	if which == "path":
		for n in s.subclass.skills:
			_add_node(n, Vector2(TREE.x * (0.2 + 0.3 * n.column), 62.0 + 150.0 * n.row))
	else:
		var seen := {}
		for t in s.class_data.talents:
			var i: int = seen.get(t.row, 0)
			seen[t.row] = i + 1
			_add_node(t, Vector2(TREE.x * (0.14 + 0.24 * i), 110.0 + 230.0 * (t.row - 1)))
	_refresh()
	if not _nodes.is_empty():
		_first_choice().grab_focus()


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
	var s := player.stats
	if _tab == "path":
		_points.text = "%d skill point%s left" % [s.skill_points_free(), "" if s.skill_points_free() == 1 else "s"]
	else:
		_points.text = "%d talent point%s left" % [s.talent_points_free(), "" if s.talent_points_free() == 1 else "s"]
	var at_shrine := _at_shrine()
	_reset.text = "Take all points back" if at_shrine else "Take points back (at a shrine)"
	_reset.disabled = not at_shrine
	_canvas.queue_redraw()
	for m in _nodes:
		m.queue_redraw()
	if _shown:
		_describe(_shown)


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


func _describe(e: Resource) -> void:
	if not _nodes.any(func(m: Medallion) -> bool: return m.entry == e):
		return
	_shown = e
	var rank := _rank_of(e)
	var why := _why_not(e)
	_name.text = str(e.get(&"display_name"))
	_next.text = ""
	if e is SkillData:
		var n := e as SkillData
		_rank.text = "%s  ·  rank %d of %d  ·  level %d" % ["Ability" if n.ability else "Passive", rank, n.max_rank, n.required_level]
		_info.text = n.text_at(rank)
		if rank > 0 and rank < n.max_rank:
			_next.text = "Next rank: %s" % n.text_at(rank + 1)
	else:
		_rank.text = "Talent  ·  row %d" % (e as TalentData).row
		_info.text = (e as TalentData).description
	var done := rank >= _max_of(e)
	if why != "" and not done:
		_next.text = why + ("\n" + _next.text if _next.text != "" else "")
	_next.add_theme_color_override("font_color", UiStyle.BAD if why != "" and not done else UiStyle.IVORY_DIM)


# --- Drawing ----------------------------------------------------------------------------

func _center(id: StringName) -> Vector2:
	for m in _nodes:
		if m.entry.get(&"id") == id:
			return m.position + m.size * 0.5
	return Vector2.INF


func _draw_tree() -> void:
	if player == null or player.stats == null:
		return
	UiStyle.well(_canvas, Rect2(Vector2.ZERO, _canvas.size), Color(0.075, 0.08, 0.085))
	if _tab == "path":
		for pass_i in 2:  # unlit lines first, so lit ones lie on top
			for m in _nodes:
				var n := m.entry as SkillData
				if n.requires == &"":
					continue
				var lit := player.stats.skill_rank(n.requires) > 0
				if lit == (pass_i == 1):
					_link(_center(n.requires), m.position + m.size * 0.5, lit)
		# the level each row needs, down the left edge
		var levels := {}
		for m in _nodes:
			levels[(m.entry as SkillData).row] = (m.entry as SkillData).required_level
		for r in levels:
			var ok: bool = player.stats.level >= levels[r]
			UiStyle.text(_canvas, Vector2(14, 68.0 + 150.0 * r), "Lv %d" % levels[r], 18, UiStyle.GOLD if ok else UiStyle.MUTED)
	else:
		var p := CharacterStats.PROGRESSION
		for gate in [[2, p.row2_points], [3, p.row3_points]]:
			var y: float = 110.0 + 230.0 * (gate[0] - 1) - 115.0
			var open := player.stats.row_open(gate[0])
			UiStyle.rule(_canvas, Vector2(30, y), Vector2(TREE.x - 30, y), UiStyle.GOLD if open else UiStyle.GOLD_DARK)
			if not open:
				UiStyle.text(_canvas, Vector2(0, y - 8), "Opens after %d points" % gate[1], 17, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER, TREE.x)


## A forged bar between two medallions, bent square like ironwork.
func _link(a: Vector2, b: Vector2, lit: bool) -> void:
	if not a.is_finite():
		return
	var pts := PackedVector2Array([a, b]) if absf(a.x - b.x) < 1.0 or absf(a.y - b.y) < 1.0 \
			else PackedVector2Array([a, Vector2(b.x, a.y), b])
	_canvas.draw_polyline(pts, Color(0, 0, 0, 0.8), 13.0)
	_canvas.draw_polyline(pts, UiStyle.GOLD if lit else UiStyle.GOLD_DARK, 7.0)
	_canvas.draw_polyline(pts, UiStyle.GOLD_BRIGHT if lit else Color(0.5, 0.4, 0.24), 1.5)


func _draw_medallion(m: Medallion) -> void:
	if player == null or player.stats == null:
		return
	var e := m.entry
	var c := m.size * 0.5
	var r := DISC * 0.5 - 6.0
	var rank := _rank_of(e)
	var ready_now := _why_not(e) == ""
	var lit := m.has_focus() or m.is_hovered()
	var ability := (e as SkillData).ability if e is SkillData else null
	# a glow behind whatever the cursor is on, or a point can go into
	if lit or ready_now:
		for i in 4:
			m.draw_circle(c, r + 12.0 - i * 2.5, Color(UiStyle.GOLD_BRIGHT, 0.12 if lit else 0.05))
	var fill := Color(0.16, 0.22, 0.24)
	if ability:
		fill = ability.icon_color.darkened(0.2)
	elif e is SkillData:
		fill = Color(0.14, 0.24, 0.28) if (e as SkillData).column == 0 else Color(0.33, 0.13, 0.1)
		if (e as SkillData).row == 4:
			fill = Color(0.36, 0.26, 0.08)
	if rank == 0:
		fill = fill.lerp(Color(0.1, 0.1, 0.1), 0.35 if ready_now else 0.75)
	m.draw_circle(c, r + 5.0, Color(0, 0, 0, 0.9))
	m.draw_circle(c, r + 3.0, UiStyle.GOLD if rank > 0 or ready_now else UiStyle.GOLD_DARK)
	m.draw_circle(c, r - 2.0, Color(0, 0, 0, 0.85))
	m.draw_circle(c, r - 3.5, fill)
	m.draw_circle(c - Vector2(0, r * 0.25), r * 0.62, Color(1, 1, 1, 0.05))
	m.draw_arc(c, r + 3.0, 0, TAU, 48, UiStyle.GOLD_BRIGHT if lit else Color(0, 0, 0, 0.5), 2.0, true)
	for i in 4:  # rivets at the four quarters
		UiStyle.diamond(m, c + Vector2.from_angle(i * PI * 0.5) * (r + 3.0), 5.0, UiStyle.GOLD_BRIGHT if rank > 0 else UiStyle.GOLD_DARK)
	var tex := AbilityIcons.get_icon(ability) if ability else _icon(e)
	if tex:
		var s := r * 1.25
		m.draw_texture_rect(tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false,
				Color.WHITE if rank > 0 else Color(0.75, 0.75, 0.75, 0.75 if ready_now else 0.35))
	# points spent, on a small disc at the top right
	var b := c + Vector2(r * 0.8, -r * 0.72)
	var full := rank >= _max_of(e)
	m.draw_circle(b, 15.0, Color(0, 0, 0, 0.95))
	m.draw_arc(b, 14.0, 0, TAU, 28, UiStyle.GOLD_BRIGHT if full else UiStyle.GOLD, 2.0, true)
	UiStyle.text(m, b + Vector2(-15, 6), str(rank), 18, UiStyle.GOLD_BRIGHT if full else (UiStyle.IVORY if rank > 0 else UiStyle.MUTED),
			HORIZONTAL_ALIGNMENT_CENTER, 30, UiStyle.serif_bold())
	var name_col := UiStyle.IVORY if rank > 0 or ready_now else UiStyle.MUTED
	var title := str(e.get(&"display_name"))
	if _tab == "path":  # a plate behind the name, so the line down to the next skill doesn't run through it
		var w := UiStyle.text_width(title, 17) + 14.0
		m.draw_rect(Rect2(c.x - w * 0.5, m.size.y - 1.0, w, 23.0), Color(0.075, 0.08, 0.085))
	UiStyle.text(m, Vector2(c.x - 110, m.size.y + 15), title, 17, name_col, HORIZONTAL_ALIGNMENT_CENTER, 220)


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
