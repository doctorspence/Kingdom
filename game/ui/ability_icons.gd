class_name AbilityIcons
extends RefCounted
## One sculpted picture per ability at res://assets/ui/skills/relief/<ability id>.png
## (tools/skill_icons/; the ability's icon_color stays the tile behind it), or a simple
## drawing at res://assets/ui/abilities/<ability id>.svg until it has one.
## get_icon() returns null when an ability has no icon yet, so callers fall
## back to the initials.

const DIR := "res://assets/ui/abilities/"

static var _cache := {}


static func get_icon(a: AbilityData) -> Texture2D:
	if a == null:
		return null
	var id := a.id
	if _cache.has(id):
		return _cache[id]
	var path := DIR + String(id) + ".svg"
	var tex := StoneStyle.relief(String(id))
	if tex == null and ResourceLoader.exists(path):
		tex = load(path)
	_cache[id] = tex
	return tex


## Draw the icon fitted into a rect. False if there is no icon (draw initials instead).
static func draw(ci: CanvasItem, a: AbilityData, r: Rect2, modulate := Color.WHITE) -> bool:
	var tex := get_icon(a)
	if tex == null:
		return false
	var s := minf(r.size.x, r.size.y)
	ci.draw_texture_rect(tex, Rect2(r.get_center() - Vector2(s, s) * 0.5, Vector2(s, s)), false, modulate)
	return true
