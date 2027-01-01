extends RefCounted
## The clothes a character wears under their armor, chosen at character creation: which garments, and what colour each
## was dyed. A look names the rows it offers in its STYLED (hero_martial.gd: his clothes and dyes, hero_mystic_hd.gd: the hood).
## A choice travels as a short code like a face does (face_kit.gd): numbers with dots between, in the order of ORDER.
## Saved characters store places in these lists: add new entries at the END, never reorder.

const Outcast := preload("res://assets/equipment/eq_outcast.gd")
const SHADER := preload("res://assets/characters/hero/martial/tucked.gdshader")
const DIR := "res://assets/characters/hero/martial/"

const ORDER: Array[String] = ["cloak", "shirt", "arms", "kit", "legs", "cloak_dye", "shirt_dye", "sash_dye", "trousers_dye", "leather_dye", "hood"]
const OLD_SIZE := 10   # codes saved before the hood was added
const TITLES := {"hood": "Hood", "cloak": "Cloak", "shirt": "Shirt", "arms": "Forearms", "kit": "Belt kit", "legs": "Lower legs",
		"cloak_dye": "Cloak", "shirt_dye": "Shirt", "sash_dye": "Sash", "trousers_dye": "Trousers", "leather_dye": "Leather"}
## Garment choices: [name, the outfit pieces that come off].
const GARMENTS := {
	"cloak": [["Hooded cloak", []], ["Hood and mantle", ["cape"]], ["No cloak", ["cape", "cloak"]]],
	"shirt": [["Linen shirt", []], ["Bare chest", ["shirt", "shirt_yoke"]]],
	"arms": [["Laced bracers", []], ["Bare forearms", ["bracers"]]],
	"kit": [["Belt and satchel", []], ["Belt only", ["satchel"]]],
	"legs": [["Wrapped shins", []], ["Bare shins", ["leg_wraps"]]],
	"hood": [["Hood up", ["hood_down"]], ["Hood down", ["hood"]], ["No hood", ["hood", "hood_down"]]],
}
## Dyes a poor traveller could get: [name, colour]. The first is the garment's own colour.
const DYES := [["Its own", Color(0, 0, 0, 0)], ["Moss", Color("4a4a26")], ["Oxblood", Color("611d17")], ["Rust", Color("83401e")],
		["Ochre", Color("8f6a2c")], ["Bone", Color("9c8b6d")], ["Slate", Color("465159")], ["Night blue", Color("263347")],
		["Plum", Color("48283a")], ["Ash", Color("66625b")], ["Peat", Color("40301f")], ["Soot", Color("24211f")]]
const HIDES := [["Its own", Color(0, 0, 0, 0)], ["Black", Color("241f1c")], ["Tan", Color("634427")], ["Oxblood", Color("3c1712")],
		["Grey", Color("48433e")], ["Pale hide", Color("75624a")]]
## How each garment looks undyed, for the swatches.
const OWN := {"cloak_dye": Color("3b392c"), "shirt_dye": Color("6e5a44"), "sash_dye": Color("4f1a12"), "trousers_dye": Color("382a1e"), "leather_dye": Color("3a2117")}
## The mean painted colour of each garment (linear), in the order of the dye maps' channels (tools/martial/pipeline/dye.py).
const PAINTED := {
	"cloth": [["cloak_dye", Vector3(0.0432, 0.0402, 0.0147)], ["shirt_dye", Vector3(0.1536, 0.1052, 0.0589)],
			["sash_dye", Vector3(0.0780, 0.0092, 0.0050)], ["trousers_dye", Vector3(0.0394, 0.0231, 0.0128)]],
	"gear": [["leather_dye", Vector3(0.0426, 0.0146, 0.0054)]],
}
## Bare skin that shows once a garment is off, as long as no armor covers it.
const BARES := {"shirt": ["bare_chest", "bare_upper_arms", "bare_neck"], "leg_wraps": ["bare_shins"]}

## The Martial's other selves: [name, a line about them, clothes (what differs from the first of each list), face code].
const VERSIONS := [
	["The Wanderer", "Slept in more ditches than beds.", {}, [0, 1, {"hair": 14, "beard": 1}]],
	["Black Road", "Nobody asks what he was paid for.", {"cloak_dye": 11, "shirt_dye": 9, "sash_dye": 2, "trousers_dye": 11, "leather_dye": 1},
			[0, 0, {"shape": 3, "hair": 1, "beard": 4, "marks": 1}]],
	["Pit Fighter", "Forty bouts. Lost two teeth and no wagers.", {"cloak": 2, "shirt": 1, "kit": 1, "sash_dye": 4, "trousers_dye": 10, "leather_dye": 3},
			[2, 0, {"shape": 7, "hair": 15, "beard": 1, "nose": 3, "marks": 2}]],
	["Grey Veteran", "Outlived three lords and their wars.", {"cloak_dye": 9, "shirt_dye": 5, "sash_dye": 7, "trousers_dye": 6, "leather_dye": 4},
			[1, 5, {"shape": 1, "hair": 13, "beard": 4, "marks": 3}]],
	["Rust Reaver", "Came down from the hills and stayed.", {"cloak": 1, "arms": 1, "kit": 1, "cloak_dye": 3, "shirt_dye": 10, "sash_dye": 11, "trousers_dye": 10, "leather_dye": 2},
			[0, 3, {"shape": 10, "hair": 13, "beard": 10}]],
	["Night Rider", "Carried letters. Read most of them.", {"cloak_dye": 7, "shirt_dye": 9, "sash_dye": 4, "trousers_dye": 11, "leather_dye": 1},
			[1, 4, {"shape": 9, "hair": 14, "beard": 0}]],
	["Marsh Hunter", "Knows which ground will hold him.", {"cloak": 1, "cloak_dye": 10, "shirt_dye": 1, "sash_dye": 3, "trousers_dye": 1, "leather_dye": 5},
			[2, 1, {"shape": 6, "hair": 16, "beard": 1, "marks": 8}]],
	["Oath-Breaker", "Swore once. It did not take.", {"cloak_dye": 2, "shirt_dye": 11, "sash_dye": 5, "trousers_dye": 9, "leather_dye": 1},
			[4, 0, {"shape": 10, "hair": 15, "beard": 10, "marks": 4}]],
]

static var _made := {}


## Can this look's clothes be chosen?
static func has_style(look: String, slender: bool) -> bool:
	return not rows(look, slender).is_empty()


## The rows of ORDER this look offers.
static func rows(look: String, slender: bool) -> Array:
	look = Outcast._worn_look(look, slender)
	return [] if look == "outcast" else (load(Outcast.LOOKS[look][1]) as GDScript).get_script_constant_map().get("STYLED", [])


## A choice with only this look's own rows in it: what was picked for another class does nothing here.
static func for_look(choice: Dictionary, look: String, slender: bool) -> Dictionary:
	var o := default_choice()
	for k: String in rows(look, slender):
		o[k] = choice.get(k, 0)
	return o


static func default_choice() -> Dictionary:
	var o := {}
	for k in ORDER:
		o[k] = 0
	return o


static func options(key: String) -> Array:
	return GARMENTS[key] if GARMENTS.has(key) else (HIDES if key == "leather_dye" else DYES)


static func encode(choice: Dictionary) -> String:
	var out := PackedStringArray()
	for k in ORDER:
		out.append(str(int(choice.get(k, 0))))
	return ".".join(out)


## Codes come from saves and from other players, so every number is checked. Anything odd = the clothes as they are made.
static func decode(code: String) -> Dictionary:
	var o := default_choice()
	if code.length() > 48:
		return o
	var bits := code.split(".")
	if bits.size() < OLD_SIZE or bits.size() > ORDER.size():
		return o
	for b in bits:
		if not b.is_valid_int():
			return o
	for i in bits.size():
		o[ORDER[i]] = clampi(bits[i].to_int(), 0, options(ORDER[i]).size() - 1)
	return o


## A likely traveller: mostly dressed, dyes that go together (one strong colour at most).
static func random_choice() -> Dictionary:
	var o := default_choice()
	o.cloak = [0, 0, 0, 1, 1, 2].pick_random()
	o.shirt = 1 if o.cloak != 0 and randf() < 0.3 else 0
	o.arms = 1 if randf() < 0.25 else 0
	o.kit = 1 if randf() < 0.4 else 0
	var quiet := [0, 1, 5, 6, 9, 10, 11]
	for k: String in ["cloak_dye", "shirt_dye", "sash_dye", "trousers_dye"]:
		o[k] = quiet.pick_random()
	o[["cloak_dye", "sash_dye", "sash_dye"].pick_random()] = [2, 3, 4, 7, 8].pick_random()
	o.leather_dye = randi() % HIDES.size()
	o.hood = [0, 0, 1].pick_random()
	return o


static func version_style(i: int) -> String:
	var c := default_choice()
	c.merge(VERSIONS[i][2], true)
	return encode(c)


static func version_face(i: int) -> String:
	var kit := preload("res://game/characters/faces/face_kit.gd")
	var c := kit.default_choice()
	c.merge(VERSIONS[i][3][2], true)
	c.skin = VERSIONS[i][3][0]
	c.hair_color = VERSIONS[i][3][1]
	return kit.encode(c)


## The outfit pieces this choice leaves off.
static func left_off(choice: Dictionary) -> Array:
	var out := []
	for k: String in GARMENTS:
		out.append_array(GARMENTS[k][int(choice.get(k, 0))][1])
	return out


## Bare skin that shows because its garment was left off.
static func bared(off: Array) -> Array:
	var out := []
	for piece: String in off:
		out.append_array(BARES.get(piece, []))
	return out


## The colour a swatch shows.
static func swatch(key: String, i: int) -> Color:
	return OWN[key] if i == 0 else options(key)[i][1]


## A clothes material in this choice's dyes; the same one when nothing on it is dyed.
static func dyed(mat: Material, choice: Dictionary) -> Material:
	var kind := "gear" if mat.resource_name.ends_with("gear") else "cloth"
	if not mat.resource_name.begins_with("martial_") or mat.resource_name in ["martial_skin", "martial_braies"]:
		return mat
	var key := mat.resource_name
	var on := false
	for pair: Array in PAINTED[kind]:
		key += ".%d" % int(choice.get(pair[0], 0))
		on = on or int(choice.get(pair[0], 0)) > 0
	if not on:
		return mat
	if not _made.has(key):
		var m: ShaderMaterial
		if mat is ShaderMaterial:
			m = mat.duplicate()
		else:
			m = ShaderMaterial.new()
			m.shader = SHADER
			for t in ["albedo", "normal", "orm"]:
				m.set_shader_parameter("tex_" + t, load(DIR + "martial_%s_%s.png" % [kind, t]))
			m.set_shader_parameter("depth", 0.0)
			m.set_shader_parameter("shine", (mat as BaseMaterial3D).metallic_specular)
		m.resource_name = mat.resource_name
		m.set_shader_parameter("metal", 1.0 if kind == "gear" else 0.0)
		m.set_shader_parameter("tex_dye", load(DIR + "martial_%s_dye.png" % kind))
		for i in PAINTED[kind].size():
			var at := int(choice.get(PAINTED[kind][i][0], 0))
			var c: Color = options(PAINTED[kind][i][0])[at][1].srgb_to_linear()
			m.set_shader_parameter("dye_" + "abcd"[i], Vector4(c.r, c.g, c.b, 1.0 if at > 0 else 0.0))
			m.set_shader_parameter("own_" + "abcd"[i], PAINTED[kind][i][1])
		_made[key] = m
	return _made[key]
