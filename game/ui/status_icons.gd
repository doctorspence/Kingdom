class_name StatusIcons
extends Control
## A row of buff and debuff icons (top left, under the bars): one small drawn icon
## per active effect with the seconds left under it. Buffs have a green frame,
## debuffs a red one; an icon blinks in its last 3 seconds. Bleed/poison/frost
## buildup shows as a debuff icon filling up, with the percent under it.
## Read from the player's Effects every frame by the HUD (refresh()).

const SIZE := 32.0
const GAP := 6.0
const TEXT_H := 18.0
const BUFF_FRAME := Color(0.5, 0.8, 0.38)
const DEBUFF_FRAME := Color(0.88, 0.22, 0.16)
## Effects with no timer worth showing (toggles, boss phases) last at least this long.
const ENDLESS := 600.0

## Known effects: id -> [name, is buff, glyph, color]. Anything else with a "label"
## gets a letter icon; mods with no label (wading, shield in flight) are not shown.
const KNOWN := {
	&"iron_resolve": ["Iron Resolve", true, "shield", Color(0.66, 0.74, 0.86)],
	&"unbroken": ["Unbroken", true, "shield_bar", Color(0.92, 0.78, 0.4)],
	&"rallied": ["Rallied", true, "chevrons", Color(0.95, 0.82, 0.45)],
	&"covered": ["Covered", true, "shield", Color(0.75, 0.85, 0.7)],
	&"hold_line": ["Holding the line", true, "wall", Color(0.78, 0.7, 0.58)],
	&"battle_fury": ["Battle Fury", true, "flame", Color(1.0, 0.5, 0.18)],
	&"red_mist": ["Red Mist", true, "drop", Color(0.85, 0.12, 0.1)],
	&"feint": ["Feint", true, "dagger", Color(0.85, 0.88, 0.92)],
	&"ancestral_call": ["Ancestral Call", true, "flame", Color(0.95, 0.6, 0.3)],
	&"disease_trail": ["Disease Trail", true, "drop", Color(0.5, 0.7, 0.25)],
	&"disease_shield": ["Disease Shield", true, "shield", Color(0.5, 0.7, 0.25)],
	&"answer_stance": ["Holy Armor", true, "shield", Color(0.85, 0.72, 0.4)],
	&"answer_ready": ["Answer ready", true, "dagger", Color(1.0, 0.82, 0.4)],
	&"answer_guard": ["Guarded", true, "shield", Color(0.75, 0.85, 0.7)],
	&"rally": ["Rally", true, "chevrons", Color(0.95, 0.6, 0.3)],
	&"shadowed": ["Hidden", true, "eye", Color(0.6, 0.66, 0.72)],
	&"vanished": ["Vanished", true, "eye", Color(0.6, 0.66, 0.72)],
	&"pyre": ["Sanctuary", true, "flame", Color(1.0, 0.78, 0.35)],
	&"hex": ["Hexed", false, "eye", Color(0.72, 0.4, 0.95)],
	&"slow": ["Slowed", false, "spiral", Color(0.55, 0.75, 0.95)],
}

## What is drawn this frame: {glyph, color, buff, text, fill (0..1, buildup only), blink}.
var _entries: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Rebuild the row from these effects (null hides it).
func refresh(fx: Effects) -> void:
	_entries.clear()
	if fx != null:
		if fx.poison_left > 0.0:
			_entries.append(_timed("drop", Color(0.45, 0.8, 0.25), false, fx.poison_left))
		if fx.frost_left > 0.0:
			_entries.append(_timed("snowflake", Color(0.7, 0.9, 1.0), false, fx.frost_left))
		for id: StringName in fx.mods:
			var m: Dictionary = fx.mods[id]
			var info: Array = KNOWN.get(id, [])
			if info.is_empty():
				if not m.has("label"):
					continue
				info = [m["label"], _looks_like_buff(m), "letter", Color(0.85, 0.82, 0.75)]
			var e := _timed(info[2], info[3], info[1], float(m["time"]))
			e["letter"] = String(info[0]).left(1)
			_entries.append(e)
		# Buildup on its way to triggering: a debuff icon filling up.
		var looks := {Effects.Status.BLEED: ["drop", Color(0.75, 0.08, 0.06)],
				Effects.Status.POISON: ["drop", Color(0.45, 0.8, 0.25)],
				Effects.Status.FROST: ["snowflake", Color(0.7, 0.9, 1.0)]}
		for status: Effects.Status in looks:
			var b: float = fx.buildup[status]
			if b > 1.0:
				_entries.append({"glyph": looks[status][0], "color": looks[status][1], "buff": false,
						"text": "%d%%" % roundi(b), "fill": b / Effects.THRESHOLD, "blink": false})
	visible = not _entries.is_empty()
	custom_minimum_size = Vector2(_entries.size() * (SIZE + GAP), SIZE + TEXT_H) if visible else Vector2.ZERO
	queue_redraw()


## How many icons are showing (for checks).
func count() -> int:
	return _entries.size()


func _timed(glyph: String, color: Color, buff: bool, time: float) -> Dictionary:
	return {"glyph": glyph, "color": color, "buff": buff, "fill": -1.0,
			"text": "" if time >= ENDLESS else "%d" % ceili(time), "blink": time < 3.0}


## An unknown effect is a debuff if it makes you weaker.
func _looks_like_buff(m: Dictionary) -> bool:
	return not (float(m.get("damage_dealt", 1.0)) < 1.0 or float(m.get("move", 1.0)) < 1.0 \
			or (float(m.get("damage_taken", 1.0)) > 1.0 and not m.has("lifesteal")))


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var blink_on := fmod(Time.get_ticks_msec() * 0.001, 0.5) < 0.3
	for i in _entries.size():
		var e: Dictionary = _entries[i]
		var r := Rect2(Vector2(i * (SIZE + GAP), 0.0), Vector2(SIZE, SIZE))
		var a := 0.45 if e["blink"] and not blink_on else 1.0
		var frame: Color = BUFF_FRAME if e["buff"] else DEBUFF_FRAME
		draw_rect(r.grow(2.0), Color(0, 0, 0, 0.75 * a))
		draw_rect(r, Color(0.09, 0.08, 0.07, 0.9 * a))
		var col: Color = e["color"]
		if e["fill"] >= 0.0:
			# Buildup: the meter rises from the bottom; the glyph is dim until it triggers.
			var f := clampf(e["fill"], 0.0, 1.0)
			draw_rect(Rect2(r.position + Vector2(0, SIZE * (1.0 - f)), Vector2(SIZE, SIZE * f)), Color(col, 0.35))
			col = Color(col, 0.6)
		_glyph(e["glyph"], r, Color(col, col.a * a), e.get("letter", "?"), font)
		draw_rect(r, Color(frame, a), false, 2.0)
		var text: String = e["text"]
		if text != "":
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var at := Vector2(r.position.x + (SIZE - w) * 0.5, SIZE + 15.0).round()
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.9 * a))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.92, 0.85, a))


## Draw a simple icon inside `r`. Points are in 0..1 of the icon square.
func _glyph(kind: String, r: Rect2, col: Color, letter: String, font: Font) -> void:
	var p := func(x: float, y: float) -> Vector2: return r.position + Vector2(x, y) * r.size
	var c: Vector2 = p.call(0.5, 0.5)
	var dark := Color(0, 0, 0, 0.55 * col.a)
	match kind:
		"shield", "shield_bar":
			var pts := PackedVector2Array([p.call(0.22, 0.18), p.call(0.78, 0.18), p.call(0.78, 0.5),
					p.call(0.5, 0.86), p.call(0.22, 0.5)])
			draw_colored_polygon(pts, col)
			pts.append(pts[0])
			draw_polyline(pts, dark, 1.5)
			if kind == "shield_bar":
				draw_line(p.call(0.5, 0.26), p.call(0.5, 0.74), dark, 3.0)
				draw_line(p.call(0.32, 0.42), p.call(0.68, 0.42), dark, 3.0)
			else:
				draw_line(p.call(0.5, 0.24), p.call(0.5, 0.78), Color(1, 1, 1, 0.35 * col.a), 2.0)
		"chevrons":
			for k in 3:
				var y := 0.32 + k * 0.17
				draw_polyline(PackedVector2Array([p.call(0.25, y + 0.12), p.call(0.5, y - 0.06), p.call(0.75, y + 0.12)]), col, 3.0)
		"wall":
			for row in 3:
				var y := 0.22 + row * 0.2
				var shift := 0.0 if row % 2 == 0 else 0.15
				for k in 3:
					var x := 0.14 + shift + k * 0.27
					var x2 := minf(x + 0.23, 0.88)
					if x2 - x > 0.05:
						draw_rect(Rect2(p.call(x, y), p.call(x2, y + 0.16) - p.call(x, y)), col)
		"flame":
			var outer := PackedVector2Array([p.call(0.5, 0.12), p.call(0.68, 0.38), p.call(0.76, 0.6),
					p.call(0.66, 0.8), p.call(0.5, 0.86), p.call(0.34, 0.8), p.call(0.24, 0.6), p.call(0.36, 0.4), p.call(0.42, 0.5)])
			draw_colored_polygon(outer, col)
			var inner := PackedVector2Array([p.call(0.5, 0.45), p.call(0.6, 0.64), p.call(0.56, 0.8),
					p.call(0.44, 0.8), p.call(0.4, 0.64)])
			draw_colored_polygon(inner, Color(1.0, 0.92, 0.6, col.a))
		"drop":
			draw_circle(p.call(0.5, 0.62), r.size.x * 0.22, col)
			draw_colored_polygon(PackedVector2Array([p.call(0.5, 0.14), p.call(0.69, 0.56), p.call(0.31, 0.56)]), col)
			draw_circle(p.call(0.42, 0.62), r.size.x * 0.05, Color(1, 1, 1, 0.45 * col.a))
		"dagger":
			draw_line(p.call(0.28, 0.76), p.call(0.76, 0.22), col, 3.0)
			draw_line(p.call(0.26, 0.56), p.call(0.46, 0.76), col, 3.0)
			draw_line(p.call(0.16, 0.86), p.call(0.3, 0.72), Color(col.darkened(0.35), col.a), 4.0)
		"eye":
			var pts := PackedVector2Array()
			for k in 17:
				var t := k / 16.0 * TAU
				pts.append(c + Vector2(cos(t) * 0.36, sin(t) * 0.2) * r.size)
			draw_colored_polygon(pts, col)
			draw_circle(c, r.size.x * 0.11, Color(0.1, 0.02, 0.15, col.a))
			draw_circle(c, r.size.x * 0.04, Color(1, 1, 1, 0.7 * col.a))
		"spiral":
			# A snail shell: slowed.
			var pts := PackedVector2Array()
			for k in 40:
				var t := k / 39.0
				var ang := t * TAU * 2.2
				pts.append(p.call(0.52, 0.48) + Vector2(cos(ang), sin(ang)) * (0.03 + t * 0.27) * r.size.x)
			draw_polyline(pts, col, 2.5)
			draw_line(p.call(0.14, 0.84), p.call(0.86, 0.84), col, 2.5)
		"snowflake":
			for k in 3:
				var d := Vector2.from_angle(k * PI / 3.0 + PI / 2.0) * r.size.x * 0.34
				draw_line(c - d, c + d, col, 2.5)
				for s in [-1.0, 1.0]:
					var tip: Vector2 = c + d * 0.65 * s
					var side := d.normalized().orthogonal() * r.size.x * 0.08
					draw_line(tip, tip + d.normalized() * s * r.size.x * 0.08 + side, col, 1.5)
					draw_line(tip, tip + d.normalized() * s * r.size.x * 0.08 - side, col, 1.5)
		_:
			var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			draw_string(font, Vector2(c.x - w * 0.5, c.y + 7.0).round(), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)
