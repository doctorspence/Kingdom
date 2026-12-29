class_name Hotbar
extends Control
## The ability slots (6, or more when a path brings more): placeholder color icon, key, cooldown sweep, cost,
## grayed out when locked (level) or unaffordable.

const SLOT := 64.0
const GAP := 8.0
## As many abilities as there are keys for (3 from the class, up to 7 from the path).
const MAX_SLOTS := 10

var player: Player
## How long a slot shines after its ability is ready again.
const READY_TIME := 0.7

var _hover_slot := -1
var _cooling := {}  # ability id -> true while it cools down
var _shine := {}    # ability id -> seconds of shine left


func _ready() -> void:
	custom_minimum_size = Vector2(6 * SLOT + 5 * GAP, SLOT + 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_watch_cooldowns(delta)
	queue_redraw()


## Notices the moment an ability is ready again.
func _watch_cooldowns(delta: float) -> void:
	for id: StringName in _shine.keys():
		_shine[id] -= delta
		if _shine[id] <= 0.0:
			_shine.erase(id)
	if player == null or not is_instance_valid(player) or player.stats == null:
		return
	for a in player.stats.abilities():
		if player.caster.cooldown_left(a) > 0.0:
			_cooling[a.id] = true
			_shine.erase(a.id)
		elif _cooling.erase(a.id) and player.stats.ability_unlocked(a):
			_shine[a.id] = READY_TIME


## Is this ability's slot shining because it just became ready? (for checks)
func just_ready(id: StringName) -> bool:
	return _shine.has(id)


func _draw() -> void:
	if player == null or not is_instance_valid(player) or player.stats == null:
		return
	var font := get_theme_default_font()
	var bold := UiStyle.serif_bold()
	var abilities := player.stats.abilities()
	var slots := clampi(abilities.size(), 6, MAX_SLOTS)
	var left := (size.x - slots * (SLOT + GAP) + GAP) * 0.5  # stays in the middle
	for i in slots:
		var r := Rect2(Vector2(left + i * (SLOT + GAP), 0), Vector2(SLOT, SLOT))
		draw_rect(r.grow(2), Color(0, 0, 0, 0.75))
		if i >= abilities.size():
			# Slots for the subclass: a quiet hint until a path is chosen.
			if i == 3 and player.stats.subclass == null and player.stats.level >= Subclasses.CHOOSE_LEVEL:
				draw_string(font, r.position + Vector2(4, 28), "Rest at a", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.7, 0.45))
				draw_string(font, r.position + Vector2(4, 44), "shrine to", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.7, 0.45))
				draw_string(font, r.position + Vector2(4, 60), "choose a path", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.7, 0.45))
			continue
		var a := abilities[i]
		var unlocked := player.stats.ability_unlocked(a)
		var reason := player.caster.why_not(a)
		var cd := player.caster.cooldown_left(a)
		var poor := unlocked and a.cost > player.caster.resource + 0.01
		var col := a.icon_color
		if not unlocked:
			col = Color(0.15, 0.15, 0.15)
		elif cd > 0.0:
			col = Color(col.v, col.v, col.v).lerp(col, 0.35).darkened(0.45)
		elif reason != "":
			col = col.darkened(0.6)
		draw_rect(r, col)
		# The ability's icon (first letters while it has none); dimmed and "Lv N" while locked.
		var icon_r := r.grow(-9)
		icon_r.position.y += 3
		var has_icon := AbilityIcons.draw(self, a, icon_r, Color(0.6, 0.6, 0.6, 0.25) if not unlocked
				else (Color(0.7, 0.7, 0.7, 0.45) if cd > 0.0 else Color.WHITE))
		if not unlocked or not has_icon:
			var initials := a.display_name.substr(0, 2) if unlocked else ("Lv%d" % a.unlock_level if player.stats.level < a.unlock_level else "Learn")
			draw_string(font, r.position + Vector2(6, 38), initials, HORIZONTAL_ALIGNMENT_LEFT, -1, 22 if initials != "Learn" else 18,
					Color(1, 1, 1, 0.9) if unlocked else Color(0.6, 0.6, 0.6))
		# Cooling down: a dark clock face that empties, and the seconds left, big, in the middle.
		if cd > 0.0:
			_draw_clock(r, player.caster.cooldown_share(a))
			var left_text := "%.1f" % cd if cd < 3.0 else str(ceili(cd))
			var at := r.position + Vector2(0, SLOT * 0.5 + 12)
			draw_string_outline(bold, at, left_text, HORIZONTAL_ALIGNMENT_CENTER, SLOT, 32, 8, Color(0, 0, 0, 0.9))
			draw_string(bold, at, left_text, HORIZONTAL_ALIGNMENT_CENTER, SLOT, 32, UiStyle.GOLD_BRIGHT if cd < 3.0 else Color.WHITE)
		elif unlocked and not poor and reason == "":
			draw_rect(r.grow(1), Color(UiStyle.GOLD, 0.8), false, 2.0)  # a gold edge: ready to use
		# Just ready again: the edge lights up and widens.
		if _shine.has(a.id):
			var t := float(_shine[a.id]) / READY_TIME
			draw_rect(r, Color(1.0, 0.92, 0.7, 0.45 * t * t))
			draw_rect(r.grow(2.0 + 7.0 * (1.0 - t)), Color(UiStyle.GOLD_BRIGHT, t), false, 3.0)
		draw_string_outline(font, r.position + Vector2(4, 14), Prefs.binding_text(StringName("ability_%d" % (i + 1))), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, 0.8))
		draw_string(font, r.position + Vector2(4, 14), Prefs.binding_text(StringName("ability_%d" % (i + 1))), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95, 0.9, 0.8))
		if a.cost > 0.0 and unlocked:
			draw_string_outline(font, r.position + Vector2(SLOT - 22, 14), str(roundi(a.cost)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13 if poor else 12, 5, Color(0, 0, 0, 0.8))
			draw_string(font, r.position + Vector2(SLOT - 22, 14), str(roundi(a.cost)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13 if poor else 12, UiStyle.BAD if poor else Color(0.9, 0.8, 0.5))
		# The name, under the middle of its slot, a little smaller if it's long.
		var small := 11
		while small > 8 and font.get_string_size(a.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > SLOT + GAP - 4:
			small -= 1
		draw_string(font, r.position + Vector2(-GAP * 0.5 + 1, SLOT + 16), a.display_name, HORIZONTAL_ALIGNMENT_CENTER, SLOT + GAP - 2, small, Color(0.85, 0.82, 0.75))


## The part of the slot still cooling down, clockwise from the top.
func _draw_clock(r: Rect2, share: float) -> void:
	if share <= 0.005:
		return
	var c := r.get_center()
	var pts := PackedVector2Array([c])
	var from := TAU * (1.0 - share)
	var steps := maxi(2, ceili(share * 32.0))
	for i in steps + 1:
		var d := Vector2.UP.rotated(lerpf(from, TAU, float(i) / steps))
		pts.append(c + d * (SLOT * 0.5) / maxf(absf(d.x), absf(d.y)))
	# A corner that falls between two points would be cut off a little: the slot's edge is dark anyway.
	draw_colored_polygon(pts, Color(0, 0, 0, 0.6))
