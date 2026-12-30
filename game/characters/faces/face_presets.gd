extends RefCounted
## Ready-made faces for character creation: [name, skin, hair colour, the parts that are not plain].
## The numbers are places in face_parts.gd's lists. The first 24 come from the concept page
## (docs/faces/concept_kit/index.html). The names are labels, not canon. Saves keep the parts, not
## the preset, so this list can be changed freely. Pictures: tests/visual_face_presets.gd.

const Kit := preload("res://game/characters/faces/face_kit.gd")

const ALL := [
	["Wandering fighter", 1, 1, {"hair": 13, "beard": 10}],
	["Tax collector", 0, 0, {"nose": 1, "shape": 6, "brow": 7, "hair": 8, "mouth": 1}],
	["Miller's wife", 1, 2, {"shape": 2, "hair": 11, "marks": 9, "nose": 9}],
	["Old soldier", 2, 5, {"brow": 1, "shape": 3, "nose": 3, "beard": 1, "marks": 1, "mood": 7}],
	["Hedge friar", 0, 2, {"hair": 2, "shape": 2, "nose": 5, "brow": 4}],
	["Poacher", 1, 2, {"chin": 2, "nose": 4, "eyes": 5, "hair": 6}],
	["Gravedigger", 0, 5, {"eyes": 9, "shape": 1, "marks": 10, "hair": 6, "mouth": 5}],
	["Blacksmith", 3, 0, {"chin": 1, "shape": 3, "marks": 8, "hair": 1, "brow": 9}],
	["Marsh widow", 0, 6, {"chin": 6, "nose": 8, "hair": 12, "marks": 7, "brow": 7}],
	["Innkeeper", 1, 3, {"nose": 10, "beard": 3, "hair": 4, "shape": 5, "mood": 5}],
	["Squire", 0, 4, {"ears": 1, "hair": 3, "marks": 6, "brow": 4}],
	["Outlaw", 2, 0, {"marks": 3, "beard": 8, "hair": 7, "brow": 3, "mood": 7}],
	["Abbess", 3, 0, {"brow": 6, "hair": 12, "mouth": 1, "nose": 7}],
	["Woodcutter", 1, 3, {"beard": 5, "brow": 2, "nose": 2, "hair": 0}],
	["Village fool", 0, 4, {"mouth": 7, "eyes": 6, "hair": 7, "ears": 3, "mood": 5}],
	["Bailiff", 1, 1, {"chin": 5, "shape": 5, "beard": 7, "hair": 4, "brow": 9}],
	["Shepherd", 2, 2, {"shape": 1, "brow": 4, "eyes": 7, "hair": 11, "beard": 9}],
	["Deserter", 0, 1, {"eyes": 1, "shape": 6, "beard": 1, "hair": 6, "marks": 2, "mood": 3}],
	["Fishwife", 1, 3, {"mouth": 3, "hair": 10, "marks": 9, "brow": 8}],
	["Scribe", 4, 0, {"shape": 8, "hair": 4, "eyes": 3, "mouth": 4}],
	["Ditch brute", 2, 0, {"shape": 7, "brow": 9, "nose": 6, "hair": 1, "marks": 4, "mouth": 8, "mood": 1}],
	["Horse trader", 2, 1, {"eyes": 2, "beard": 2, "nose": 7, "mouth": 6, "hair": 4}],
	["Wise woman", 0, 6, {"marks": 5, "nose": 1, "chin": 3, "hair": 6, "brow": 2}],
	["Wandering fighter", 3, 0, {"hair": 9, "brow": 3, "shape": 10, "marks": 2, "eyes": 8}],
	["Old hermit", 1, 6, {"brow": 2, "beard": 6, "hair": 5, "eyes": 5, "nose": 3}],
	["Shield captain", 1, 1, {"shape": 3, "brow": 9, "nose": 7, "chin": 4, "hair": 4, "beard": 4, "marks": 1}],
	["Red reaver", 0, 3, {"shape": 7, "brow": 2, "nose": 3, "hair": 7, "beard": 6, "mood": 1}],
	["Lady-at-arms", 0, 4, {"shape": 10, "brow": 3, "eyes": 8, "nose": 11, "chin": 3, "hair": 10, "marks": 1}],
	["Night watchman", 4, 0, {"brow": 9, "eyes": 2, "nose": 6, "mouth": 2, "beard": 9}],
	["Grey champion", 3, 5, {"shape": 3, "brow": 2, "nose": 7, "chin": 1, "hair": 6, "beard": 4, "marks": 7}],
	["Runaway heir", 0, 2, {"shape": 9, "brow": 5, "eyes": 1, "nose": 11, "mouth": 4, "hair": 3, "mood": 6}],
	["Bog hunter", 2, 1, {"shape": 9, "brow": 3, "eyes": 4, "nose": 4, "hair": 9, "beard": 8, "marks": 8}],
	["Bare-knuckle fighter", 3, 0, {"shape": 5, "brow": 8, "nose": 6, "mouth": 7, "ears": 4, "hair": 1, "beard": 1, "marks": 2, "mood": 5}],
	["Herb gatherer", 4, 0, {"shape": 10, "brow": 5, "eyes": 1, "nose": 9, "mouth": 2, "hair": 10}],
	["Pale stranger", 5, 6, {"shape": 6, "brow": 10, "eyes": 11, "nose": 11, "mouth": 1, "hair": 8, "marks": 10}],
	["Ferry master", 2, 5, {"shape": 2, "brow": 4, "nose": 10, "chin": 5, "ears": 2, "hair": 5, "beard": 3, "marks": 9}],
	["Young blade", 2, 1, {"brow": 6, "eyes": 8, "nose": 11, "chin": 3, "hair": 7, "mood": 6}],
	["Camp cook", 1, 2, {"shape": 2, "brow": 5, "nose": 5, "mouth": 2, "chin": 5, "hair": 12, "marks": 8, "mood": 5}],
	["Bell ringer", 1, 4, {"shape": 4, "brow": 8, "eyes": 6, "nose": 2, "mouth": 8, "ears": 1, "hair": 3}],
	["Iron widow", 3, 6, {"shape": 9, "brow": 7, "eyes": 2, "nose": 7, "mouth": 1, "chin": 3, "hair": 9, "marks": 1}],
	["Plague survivor", 0, 0, {"shape": 6, "brow": 4, "eyes": 9, "nose": 8, "hair": 6, "beard": 1, "marks": 4}],
]


## Ready-made men for the sculpted head (face_parts.gd PICKS).
const SCULPTED := [
	["Wandering fighter", 0, 1, {"hair": 14, "beard": 1}],
	["Young friar", 0, 0, {"shape": 11, "brow": 7, "hair": 3, "eyes": 12}],
	["Old soldier", 0, 5, {"shape": 1, "nose": 7, "hair": 4, "beard": 4, "marks": 7}],
	["Blacksmith", 1, 0, {"shape": 3, "brow": 2, "nose": 6, "hair": 1, "beard": 4, "eyes": 12}],
	["Outlaw", 0, 0, {"shape": 6, "brow": 9, "nose": 3, "hair": 6, "beard": 1, "marks": 2}],
	["Squire", 0, 4, {"nose": 9, "hair": 15, "eyes": 15, "marks": 6}],
	["Red reaver", 0, 3, {"shape": 10, "brow": 2, "hair": 13, "beard": 10, "eyes": 13, "marks": 9}],
	["Bailiff", 0, 2, {"shape": 2, "brow": 9, "hair": 0, "beard": 2, "eyes": 14}],
	["Shield captain", 1, 1, {"shape": 3, "brow": 11, "nose": 7, "hair": 0, "beard": 10, "marks": 1}],
	["Poacher", 1, 2, {"shape": 1, "brow": 7, "nose": 1, "hair": 16, "beard": 8, "eyes": 14}],
	["Harbour man", 3, 0, {"shape": 10, "nose": 6, "hair": 16, "beard": 10, "eyes": 12}],
	["Horse trader", 2, 0, {"shape": 6, "brow": 2, "nose": 1, "hair": 15, "beard": 10, "eyes": 12}],
	["Hedge knight", 0, 6, {"nose": 7, "brow": 9, "hair": 13, "marks": 7, "eyes": 15}],
]


static func code(i: int, from := ALL) -> String:
	var c := Kit.default_choice()
	c.merge(from[i][3], true)
	c.skin = from[i][1]
	c.hair_color = from[i][2]
	return Kit.encode(c)


## The preset this face is, or -1 once it has been changed.
static func find(face: String) -> int:
	for i in ALL.size():
		if code(i) == face:
			return i
	return -1
