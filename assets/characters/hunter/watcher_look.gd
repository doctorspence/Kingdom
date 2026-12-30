extends RefCounted
## The Watcher's clothes (owner 2026-12-29: the first hunter, "from our existing player character model, the high def one").
## The Martial's body, head, hands and wrapped legs and the Vanguard's mail and coat, under a new hood, shoulder cape and long
## torn cloak. Made by tools/watcher/, packed by tools/build_watcher.gd, worn by watcher_model.gd.

const Martial := preload("res://assets/characters/hero/hero_martial.gd")

## He never changes his clothes, so nothing hides a piece.
const PIECES := {}
## Bare skin that shows: everything else is under his clothes.
const BARE := {"upper": ["chest"], "lower": ["legs"], "feet": ["feet"]}
const ALWAYS := []   # his hands are in gloves
const UNDER := {}
const TUCKED := {}
const TUCK := {}
const SKIN_TUCK := Martial.SKIN_TUCK
const THUMB := Martial.THUMB
const HD_FACE := true
## A lean, weathered man with an old scar over one eye.
const FACE := {"shape": 6, "hair": 0, "beard": 0, "hair_color": 1, "marks": 1, "skin": 1, "brow": 2}
const CAPE := "res://assets/characters/hunter/watcher_cape.res"
