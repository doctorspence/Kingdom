extends RefCounted
## The Mystic's look (owner 2026-12-29, from his pictures): a loose monk's habit of heavy undyed wool with wide sleeves over a
## linen shirt, a rope, a wooden cross and a deep hood that comes down, draped as real cloth over the Martial's body.
## Made by tools/martial/classes/, packed by tools/build_class_look.gd.

const Martial := preload("res://assets/characters/hero/hero_martial.gd")

## piece -> the armor slots that hide it ([] = always shows).
const PIECES := {"robe": ["chest"], "rope": ["chest"], "skirt": ["chest", "legs"], "cross": ["chest"], "undersleeves": ["chest", "hands"],
		"hood": ["head", "chest"], "hood_down": ["head", "chest"], "boots": ["feet"],
		"trousers": ["legs"], "trousers_top": ["legs"], "leg_wraps": ["feet"]}   # the Martial's, worn under the robe
## Which armor slots take the clothes off each part of the bare body (hero_bare.gd).
const BARE := {"upper": ["chest"], "lower": ["legs"], "feet": ["feet"]}
## Skin that shows with the clothes on, too: only armor over it hides it.
const ALWAYS := ["neck", "chest", "forearms", "wrists", "hands"]
const UNDER := {}
## Cloth lying under other pieces or armor slots -> what can cover it (see hero_martial.gd). The robe goes under a hood's collar.
const TUCKED := {"robe": ["head", "hood", "hood_down"], "cross": ["head", "hood", "hood_down"], "trousers_top": ["skirt", "robe", "chest"], "trousers": ["skirt", "chest"], "leg_wraps": ["skirt", "legs"]}
## A hood's own shoulder cape shows over these clothes (character_model.gd): the robe has no collar or cape there.
const HOOD_CAPE := true
const INSIDE := Martial.INSIDE
const TUCK := {"draped_wool": "res://assets/characters/hero/cloth/draped_wool_tucked.tres", "draped_wood": "res://assets/characters/hero/cloth/draped_wood_tucked.tres",
		"martial_cloth": "res://assets/characters/hero/cloth/under_robe.tres", "martial_gear": "res://assets/characters/hero/cloth/under_robe_gear.tres"}
const SKIN_TUCK := {"bare_neck": 0.035, "bare_chest": 0.06, "bare_wrists": 0.02, "bare_forearms": 0.02}
const THUMB := Martial.THUMB
const HD_FACE := true
## Chosen at character creation, and on the character screen in the game (style_kit.gd).
const STYLED := ["hood"]
## The man he is until the player picks a face: a young scholar, clean-shaven, dark hair in a bowl cut (face_parts.gd).
const FACE := {"shape": 11, "hair": 3, "beard": 0, "brow": 7, "eyes": 12, "hair_color": 0}
