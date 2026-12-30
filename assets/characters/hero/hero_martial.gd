extends RefCounted
## The Martial's look (owner 2026-12-27): a wandering fighter in a green hooded cape over a linen shirt, with a red
## sash, belt kit, laced bracers and leg wraps. The clothes were draped with a cloth simulation over a sculpted body,
## so unlike the other looks it is not built from code shapes: tools/martial/ makes it, tools/build_martial.gd packs it.
## The cloak is moved by game/characters/cape_sim.gd and the head comes from game/characters/faces/hd_face.gd.

## piece -> the armor slots that hide it ([] = always shows).
const PIECES := {
	"shirt": ["chest"], "shirt_yoke": ["chest"], "trousers": ["legs"], "trousers_top": ["legs"], "bracers": ["hands", "chest"],
	"belt": ["chest"], "satchel": ["chest"], "cloak": ["chest", "cloak"], "cape": ["chest", "cloak"], "boots": ["feet"], "leg_wraps": ["feet"],
}

## Which armor slots take the clothes off each part of the bare body (hero_bare.gd).
const BARE := {"upper": ["chest"], "lower": ["legs"], "feet": ["feet"]}

## Skin that shows with the clothes on, too: only armor over it hides it.
const ALWAYS := ["neck", "forearms", "wrists", "hands"]

const UNDER := {}

## Cloth lying under other pieces or armor slots -> what can cover it. While it is covered it wears TUCK (tucked.gdshader),
## which keeps it from poking through and still shows it when a raised arm or a kick lifts the cover.
const TUCKED := {"shirt_yoke": ["cloak"], "trousers_top": ["shirt", "chest"], "trousers": ["shirt", "chest"],
		"leg_wraps": ["legs"]}
## Armor worn inside a piece instead of over it, so it does not count above.
const INSIDE := {"leg_wraps": ["leather_breeches"]}
const TUCK := {"martial_cloth": "res://assets/characters/hero/martial/martial_tucked.tres",   # by the material it stands in for
		"martial_gear": "res://assets/characters/hero/martial/martial_tucked_gear.tres"}

## Bare skin that runs in under a collar, a sleeve or a glove -> how far back it is drawn, for the same reason.
const SKIN_TUCK := {"bare_neck": 0.035, "bare_wrists": 0.02, "bare_forearms": 0.012}

## Where the thumb's joints go round a handle, in the left hand bone (see grip_pose.gd THUMB_PATH): these hands are
## slimmer than the old ones, so the thumb lies on the handle beside the index finger.
const THUMB := [Vector3(0.0440, 0.0575, 0.051), Vector3(0.0660, 0.0990, 0.051), Vector3(0.0800, 0.1405, 0.050)]

## This look has the HD head: the same creator faces, sculpted.
const HD_FACE := true
## His clothes can be chosen and dyed at character creation (game/characters/looks/style_kit.gd).
const STYLED := ["cloak", "shirt", "arms", "kit", "legs", "cloak_dye", "shirt_dye", "sash_dye", "trousers_dye", "leather_dye"]
const CAPE := "res://assets/characters/hero/martial/martial_cape.res"
