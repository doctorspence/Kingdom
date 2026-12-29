extends RefCounted
## The Vanguard's look (owner 2026-12-29): the plain 12th-century knight of hero_vanguard.gd, a stained undyed surcoat tied
## with a rope over a shirt of mail, on the Martial's body with his sculpted head and hands.
## Made by tools/martial/classes/, packed by tools/build_class_look.gd.

const Martial := preload("res://assets/characters/hero/hero_martial.gd")

## piece -> the armor slots that hide it ([] = always shows).
const PIECES := {"coat": ["chest"], "skirt": ["chest", "legs"], "rope": ["chest"], "mail": ["chest"], "collar": ["chest"], "hose": ["legs"], "boots": ["feet"]}
## Which armor slots take the clothes off each part of the bare body (hero_bare.gd).
const BARE := {"upper": ["chest"], "lower": ["legs"], "feet": ["feet"]}
## Skin that shows with the clothes on, too: only armor over it hides it.
const ALWAYS := ["neck", "wrists", "hands"]
const UNDER := {}
## The coat is drawn a little nearer than the straps of pauldrons, which lie at the same height as thick linen.
const TUCKED := {"coat": ["shoulders"]}
const TUCK := {"draped_linen": "res://assets/characters/hero/cloth/draped_linen_tucked.tres"}
const SKIN_TUCK := Martial.SKIN_TUCK
const THUMB := Martial.THUMB
const HD_FACE := true
## The man he is until the player picks a face: short fair hair, clean shaven (face_parts.gd).
const FACE := {"shape": 3, "hair": 14, "beard": 0, "hair_color": 4}
