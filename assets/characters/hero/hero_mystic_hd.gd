extends RefCounted
## The Mystic's look (owner 2026-12-29: "do mystic and vanguard after" the Martial): the plain brown monk's robe tied with a
## rope of hero_mystic.gd, draped as real cloth over the Martial's body, with his sculpted head and hands.
## Made by tools/martial/classes/, packed by tools/build_class_look.gd.

const Martial := preload("res://assets/characters/hero/hero_martial.gd")

## piece -> the armor slots that hide it ([] = always shows).
const PIECES := {"robe": ["chest", "legs"], "rope": ["chest", "legs"], "boots": ["feet"],
		"trousers": ["legs"], "trousers_top": ["legs"], "leg_wraps": ["feet"]}   # the Martial's, worn under the robe
## Which armor slots take the clothes off each part of the bare body (hero_bare.gd).
const BARE := {"upper": ["chest", "legs"], "lower": ["legs"], "feet": ["feet"]}
## Skin that shows with the clothes on, too: only armor over it hides it.
const ALWAYS := ["neck", "chest", "forearms", "wrists", "hands"]
const UNDER := {}
## Cloth lying under other pieces or armor slots -> what can cover it (see hero_martial.gd). The robe goes under a hood's collar.
const TUCKED := {"robe": ["head"], "trousers_top": ["robe", "chest"], "trousers": ["robe", "chest"], "leg_wraps": ["robe", "legs"]}
## A hood's own shoulder cape shows over these clothes (character_model.gd): the robe has no collar or cape there.
const HOOD_CAPE := true
const INSIDE := Martial.INSIDE
const TUCK := {"draped_wool": "res://assets/characters/hero/cloth/draped_wool_tucked.tres",
		"martial_cloth": "res://assets/characters/hero/cloth/under_robe.tres", "martial_gear": "res://assets/characters/hero/cloth/under_robe_gear.tres"}
const SKIN_TUCK := {"bare_neck": 0.035, "bare_chest": 0.06, "bare_wrists": 0.02, "bare_forearms": 0.02}
const THUMB := Martial.THUMB
const HD_FACE := true
## The man he is until the player picks a face: long hair and a full beard (face_parts.gd).
const FACE := {"shape": 1, "hair": 6, "beard": 4, "marks": 7, "hair_color": 1}
