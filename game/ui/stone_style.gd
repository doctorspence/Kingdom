class_name StoneStyle
extends RefCounted
## Carved stone for the skill pages and the menu's tab strip: plates,
## joining bars, round medallions. Drawn in code over the game's own
## painted stone texture.

const STONE := preload("res://assets/textures_painted/stonewall/color.png")
const LIGHT := Color(0.62, 0.62, 0.58)
const MID := Color(0.36, 0.36, 0.34)
const DARK := Color(0.12, 0.12, 0.115)


static var _greys := {}


## The same painted texture with nearly all its colour taken out.
static func grey(tex: Texture2D) -> Texture2D:
	if not _greys.has(tex):
		_greys[tex] = tex
		var img := tex.get_image()
		if img and not img.is_empty():
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGB8)
			img.adjust_bcs(1.0, 1.05, 0.12)
			img.generate_mipmaps()
			_greys[tex] = ImageTexture.create_from_image(img)
	return _greys[tex]


## A small raised plate for a title.
static func plate(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, Color(0.17, 0.17, 0.16))
	_bevel(ci, r, 3.0, false)


static func _bevel(ci: CanvasItem, r: Rect2, w: float, sunk: bool) -> void:
	var up := Color(DARK, 0.95) if sunk else Color(LIGHT, 0.6)
	var down := Color(LIGHT, 0.35) if sunk else Color(DARK, 0.95)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, w)), up)
	ci.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), up)
	ci.draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), down)
	ci.draw_rect(Rect2(r.end.x - w, r.position.y, w, r.size.y), down)


const RELIEF := "res://assets/ui/skills/relief/"
## Aged bronze, from shadow to shine: rods you have opened, and rods still dull.
const ROD_LIT := [Color(0.2, 0.16, 0.08), Color(0.55, 0.45, 0.24), Color(0.98, 0.87, 0.55)]
const ROD_DULL := [Color(0.09, 0.085, 0.06), Color(0.21, 0.2, 0.15), Color(0.4, 0.38, 0.29)]
const GLOW := Color(0.22, 0.95, 0.62)

static var _reliefs := {}


## One of the sculpted pictures (tools/skill_icons/, cut by tools/build_skill_medals.gd) (null if there is none).
static func relief(file: String) -> Texture2D:
	if not _reliefs.has(file):
		var path := RELIEF + file + ".png"
		_reliefs[file] = load(path) if ResourceLoader.exists(path) else null
	return _reliefs[file]


## A slim bronze rod joining two skills, bent round at the corners; bright once it is open.
static func bar(ci: CanvasItem, pts: PackedVector2Array, lit: bool) -> void:
	var path := _rounded(pts, 16.0)
	var tones: Array = ROD_LIT if lit else ROD_DULL
	for layer in [[13.0, Color(0, 0, 0, 0.55), Vector2(2.5, 3.0)], [10.5, Color(0.02, 0.018, 0.01), Vector2.ZERO], [8.0, tones[0], Vector2.ZERO],
			[5.0, tones[1], Vector2(-0.8, -0.8)], [1.6, tones[2], Vector2(-1.7, -1.7)]]:
		var moved := PackedVector2Array()
		for at in path:
			moved.append(at + layer[2])
		ci.draw_polyline(moved, layer[1], layer[0], true)


## A cast collar where a rod meets a medal.
static func collar(ci: CanvasItem, at: Vector2, lit: bool) -> void:
	var tones: Array = ROD_LIT if lit else ROD_DULL
	ci.draw_rect(Rect2(at - Vector2(10, 5), Vector2(20, 10)), Color(0.02, 0.018, 0.01))
	ci.draw_rect(Rect2(at - Vector2(8.5, 3.5), Vector2(17, 7)), tones[1])
	ci.draw_rect(Rect2(at - Vector2(8.5, 3.5), Vector2(17, 2)), tones[2])
	ci.draw_rect(Rect2(at + Vector2(3.5, -3.5), Vector2(5, 7)), Color(tones[0], 0.6))


static func _rounded(pts: PackedVector2Array, r: float) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for i in range(1, pts.size() - 1):
		var a := pts[i] + (pts[i - 1] - pts[i]).limit_length(minf(r, pts[i].distance_to(pts[i - 1]) * 0.5))
		var b := pts[i] + (pts[i + 1] - pts[i]).limit_length(minf(r, pts[i].distance_to(pts[i + 1]) * 0.5))
		for k in 9:
			var t := k / 8.0
			out.append(a.lerp(pts[i], t).lerp(pts[i].lerp(b, t), t))
	out.append(pts[-1])
	return out


## A bronze medal: a thick worn rim round a hollow, coloured field. The chosen one glows green.
static func medal(ci: CanvasItem, c: Vector2, r: float, fill: Color, awake: bool, chosen := false) -> void:
	var rim := relief("medal_rim")
	var field := relief("medal_field")
	if rim == null or field == null:
		disc(ci, c, r, fill, awake, chosen)
		return
	if chosen:
		for i in 7:
			ci.draw_circle(c, r + 14.0 - i * 2.2, Color(GLOW, 0.085), true, -1.0, true)
	ci.draw_circle(c + Vector2(2, 3), r * 1.03, Color(0, 0, 0, 0.4), true, -1.0, true)
	var inner := Vector2.ONE * r * 0.98
	ci.draw_texture_rect(field, Rect2(c - inner, inner * 2.0), false, fill)
	var outer := Vector2.ONE * r * 1.29  # the picture is wider than the ring: its clasps stick out
	ci.draw_texture_rect(rim, Rect2(c - outer, outer * 2.0), false, Color(0.75, 1.25, 0.95) if chosen else Color.WHITE if awake else Color(0.55, 0.55, 0.55))


## A round medallion: a stone rim, lit from the upper left, round a coloured well.
static func disc(ci: CanvasItem, c: Vector2, r: float, fill: Color, awake: bool, bright := false) -> void:
	var rim := clampf(r * 0.16, 3.0, 9.0)
	ci.draw_circle(c, r + 2.0, Color(0, 0, 0, 0.9), true, -1.0, true)
	ci.draw_circle(c, r, MID if awake else Color(0.21, 0.21, 0.2), true, -1.0, true)
	ci.draw_arc(c, r - 1.5, PI * 0.85, PI * 1.75, 32, Color(LIGHT, 0.95 if awake else 0.4), 2.5, true)
	ci.draw_arc(c, r - 1.5, -PI * 0.15, PI * 0.75, 32, Color(DARK, 0.9), 2.5, true)
	ci.draw_circle(c, r - rim, Color(0, 0, 0, 0.95), true, -1.0, true)
	if awake:
		ci.draw_arc(c, r - rim, 0, TAU, 48, UiStyle.GOLD_BRIGHT if bright else UiStyle.GOLD, 2.0, true)
	ci.draw_circle(c, r - rim - 1.5, fill, true, -1.0, true)
	ci.draw_circle(c - Vector2(0, r * 0.22), r * 0.55, Color(1, 1, 1, 0.045), true, -1.0, true)


## The strip of tabs along the top of the menu; `on` is the open one (-1 = none).
static func tab_strip(ci: CanvasItem, r: Rect2, count: int, on: int) -> void:
	ci.draw_rect(r.grow(3), Color(0, 0, 0, 0.8))
	var w := r.size.x / count
	for i in count:
		var tab := Rect2(r.position.x + w * i, r.position.y, w, r.size.y)
		ci.draw_texture_rect_region(grey(STONE), tab, Rect2(Vector2(i * 97.0, 40.0), Vector2(tab.size.x, tab.size.y) * STONE.get_width() / 520.0),
				Color(0.7, 0.7, 0.67) if i == on else Color(0.34, 0.34, 0.33))
		_bevel(ci, tab, 3.0, i == on)


## The black rounded box that tells about a skill.
static func box() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.015, 0.015, 0.015, 0.97)
	s.border_color = LIGHT
	s.set_border_width_all(2)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(16)
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.shadow_size = 12
	return s


static var _label: StyleBoxFlat


## The dark strip a skill's name stands on, so it reads against the wall.
static func label() -> StyleBoxFlat:
	if _label == null:
		_label = StyleBoxFlat.new()
		_label.bg_color = Color(0.03, 0.03, 0.03, 0.8)
		_label.set_corner_radius_all(5)
	return _label
