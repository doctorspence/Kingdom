class_name RewardFeed
extends Control
## What you just gained, in one quiet list at the lower right instead of words floating over the fight: one line that
## adds up experience, coins and souls while they keep coming, and a line per item above it (same items add up too).

const HOLD := 3.5      # seconds a line stays after its last change
const FADE := 0.6
const ITEMS_MOST := 4
const LINE := 28.0

var _sums := {&"xp": 0, &"coins": 0, &"souls": 0}
var _sum_time := 0.0
var _items: Array[Dictionary] = []  # {text, count, color, time}, newest last


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func add(kind: StringName, amount: int, what: ItemInstance) -> void:
	if kind != &"item":
		if _sum_time <= 0.0:
			for k: StringName in _sums:
				_sums[k] = 0
		_sums[kind] = int(_sums.get(kind, 0)) + amount
		_sum_time = HOLD
	elif what:
		var name := what.display_name()
		for i in _items.size():
			if _items[i].text == name:
				var same := _items[i]
				same.count += maxi(amount, 1)
				same.time = HOLD
				_items.remove_at(i)
				_items.append(same)
				queue_redraw()
				return
		_items.append({"text": name, "count": maxi(amount, 1), "color": what.color(), "time": HOLD})
		if _items.size() > ITEMS_MOST:
			_items.pop_front()
	queue_redraw()


## The lines on screen, bottom one last (for checks).
func lines() -> PackedStringArray:
	var out := PackedStringArray()
	for it in _items:
		out.append(_item_text(it))
	if _sum_time > 0.0:
		out.append(_sum_text())
	return out


func _item_text(it: Dictionary) -> String:
	return "%s  x%d" % [it.text, it.count] if it.count > 1 else String(it.text)


func _sum_text() -> String:
	var parts := PackedStringArray()
	for k: Array in [[&"xp", "+%d XP"], [&"coins", "+%d coins"], [&"souls", "+%d souls"]]:
		if _sums[k[0]] > 0:
			parts.append(k[1] % _sums[k[0]])
	return "   ".join(parts)


func _process(delta: float) -> void:
	if _sum_time <= 0.0 and _items.is_empty():
		return
	_sum_time = maxf(0.0, _sum_time - delta)
	for i in range(_items.size() - 1, -1, -1):
		_items[i].time -= delta
		if _items[i].time <= 0.0:
			_items.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var y := size.y - 8.0
	if _sum_time > 0.0:
		_line(y, _sum_text(), UiStyle.GOLD_BRIGHT, clampf(_sum_time / FADE, 0.0, 1.0))
	y -= LINE
	for i in range(_items.size() - 1, -1, -1):
		_line(y, _item_text(_items[i]), _items[i].color, clampf(float(_items[i].time) / FADE, 0.0, 1.0))
		y -= LINE


func _line(y: float, text: String, color: Color, alpha: float) -> void:
	var font := UiStyle.serif_bold()
	draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 21, 6, Color(0, 0, 0, 0.8 * alpha))
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 21, Color(color, alpha))
