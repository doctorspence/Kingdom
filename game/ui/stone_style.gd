class_name StoneStyle
extends RefCounted
## Carved stone for the skill pages and the menu's tab strip: a wall of blocks,
## sunken boards, joining bars, round medallions. Drawn in code over the game's own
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


## A slab of wall with a bevelled edge. (The canvas item must have texture_repeat on.)
static func wall(ci: CanvasItem, r: Rect2) -> void:
	for i in 4:
		ci.draw_rect(r.grow(4 + i * 3), Color(0, 0, 0, 0.14), false, 3.0)
	ci.draw_texture_rect_region(grey(STONE), r, Rect2(Vector2.ZERO, r.size * STONE.get_width() / 520.0), Color(0.72, 0.73, 0.71))
	_bevel(ci, r, 6.0, false)
	for x in [r.position.x + 17.0, r.end.x - 17.0]:  # a rounded pillar down each side
		pillar(ci, Rect2(x - 11.0, r.position.y + 8.0, 22.0, r.size.y - 16.0))


static func pillar(ci: CanvasItem, r: Rect2) -> void:
	var strips := 11
	for i in strips:
		var t := (i + 0.5) / strips
		ci.draw_rect(Rect2(r.position.x + r.size.x * i / strips, r.position.y, r.size.x / strips + 0.6, r.size.y),
				DARK.lerp(LIGHT, 0.8 * sin(PI * clampf(t * 0.9 + 0.02, 0.0, 1.0))))
	for y in [r.position.y, r.end.y - 16.0]:
		var cap := Rect2(r.position.x - 4.0, y, r.size.x + 8.0, 16.0)
		ci.draw_rect(cap, MID)
		_bevel(ci, cap, 3.0, false)


## A board sunk into the wall.
static func recess(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r.grow(7), MID)
	_bevel(ci, r.grow(7), 3.0, false)
	ci.draw_rect(r, Color(0.045, 0.047, 0.047))
	_bevel(ci, r, 4.0, true)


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


## A carved bar joining two skills; lit ones have gold run into the groove.
static func bar(ci: CanvasItem, pts: PackedVector2Array, lit: bool) -> void:
	for layer in [[15.0, Color(0, 0, 0, 0.9)], [11.0, MID if lit else Color(0.2, 0.2, 0.19)], [6.0, Color(0.05, 0.05, 0.05)],
			[3.5, UiStyle.GOLD_BRIGHT if lit else Color(0.13, 0.13, 0.125)]]:
		ci.draw_polyline(pts, layer[1], layer[0])
		for i in range(1, pts.size() - 1):  # fill the corners
			ci.draw_rect(Rect2(pts[i] - Vector2.ONE * layer[0] * 0.5, Vector2.ONE * layer[0]), layer[1])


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
