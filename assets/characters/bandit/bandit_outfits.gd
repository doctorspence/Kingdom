extends RefCounted
## Every bandit. They all share the same body, belt and skeleton; this table says what
## each wears on top and which colours it is painted in (overrides of bandit_paint.gd STYLES).
## Optional extras: "fur" (shoulder mantle), "noose", "helm", "pauldron_style", and "boots" / "boot_color"
## (otherwise each bandit's boots come from bandit_clothes.gd BOOTS_OF).
## tools/build_bandit.gd builds one scene (BD_<name>.scn) and one texture per entry.

const OUTFITS := {
	# the swordsman: long hair, short beard, laced vest, brown cowl, one shoulder guard
	"rough": {
		"hair": "long", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "full", "vest": true, "laces": true, "straps": "single",
		"pauldrons": [1.0], "forearms": {1.0: "bracer", -1.0: "wrap"}, "quiver": false,
		"patches": true, "colors": {},
	},
	# the mace man: cropped hair, bare neck, both shoulders armoured, a rust-red tunic
	"brute": {
		"hair": "crop", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "none", "vest": true, "laces": true, "straps": "single",
		"pauldrons": [1.0, -1.0], "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.300, 0.165, 0.115), "tunic_skirt": Color(0.315, 0.172, 0.118), "sleeve": Color(0.335, 0.295, 0.235),
			"trousers": Color(0.200, 0.168, 0.125), "vest": Color(0.165, 0.120, 0.088), "pauldron": Color(0.200, 0.140, 0.095),
			"hair": Color(0.095, 0.072, 0.058), "beard": Color(0.105, 0.078, 0.060), "brow": Color(0.070, 0.050, 0.040),
		},
	},
	# the knife man: olive hood and long torn cloak, cloth mask, crossed straps with a square clasp
	"rogue": {
		"hair": "none", "beard": false, "hood": true, "mask": true, "cloak": true,
		"cowl": "ragged", "vest": false, "laces": false, "straps": "cross",
		"pauldrons": [], "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.225, 0.225, 0.150), "tunic_skirt": Color(0.262, 0.215, 0.132), "sleeve": Color(0.245, 0.240, 0.162),
			"trousers": Color(0.200, 0.180, 0.170), "cowl": Color(0.278, 0.178, 0.110), "hood": Color(0.292, 0.272, 0.178),
		},
	},
	# the crossbowman: green sleeves, tan skirt, dark jerkin with braces, quiver on the back
	"marksman": {
		"hair": "long", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "full", "vest": true, "laces": false, "straps": "braces",
		"pauldrons": [], "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": true,
		"patches": true,
		"colors": {
			"sleeve": Color(0.330, 0.338, 0.190), "tunic": Color(0.430, 0.335, 0.200), "tunic_skirt": Color(0.465, 0.362, 0.215),
			"trousers": Color(0.285, 0.252, 0.145), "cowl": Color(0.300, 0.180, 0.100), "hood": Color(0.272, 0.165, 0.092),
			"vest": Color(0.170, 0.112, 0.076),
		},
	},
	# the marauder, the raiders outside the Gullet: rust red under a shaggy fur mantle
	"marauder": {
		"hair": "crop", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "none", "vest": true, "laces": true, "straps": "single", "fur": true,
		"pauldrons": [1.0], "forearms": {1.0: "bracer", -1.0: "wrap"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.340, 0.120, 0.080), "tunic_skirt": Color(0.360, 0.128, 0.082), "sleeve": Color(0.250, 0.185, 0.130),
			"trousers": Color(0.165, 0.130, 0.100), "vest": Color(0.150, 0.095, 0.065), "pauldron": Color(0.185, 0.120, 0.080),
			"hair": Color(0.120, 0.070, 0.045), "beard": Color(0.150, 0.085, 0.050), "brow": Color(0.080, 0.048, 0.032),
		},
	},
	# the other marauder look, so a pair doesn't match: long dark hair, crossed straps, darker fur
	"marauder_b": {
		"hair": "long", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "none", "vest": false, "laces": false, "straps": "cross", "fur": true,
		"pauldrons": [-1.0], "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.245, 0.088, 0.065), "tunic_skirt": Color(0.230, 0.150, 0.095), "sleeve": Color(0.300, 0.115, 0.080),
			"trousers": Color(0.215, 0.185, 0.135), "fur": Color(0.185, 0.140, 0.105),
			"hair": Color(0.075, 0.058, 0.048), "beard": Color(0.085, 0.064, 0.050), "brow": Color(0.055, 0.040, 0.032),
		},
	},
	# the Poacher (2026-12-16, the P5 pipeline bandit): a Gullet gate watcher who lives in the
	# mire damp — hood up and masked, a torn cloak over a grey fur mantle, quiver on his back,
	# bare wrapped forearms. Cold slate and green, against the marauders' rust red.
	"poacher": {
		"hair": "none", "beard": false, "hood": true, "mask": true, "cloak": true,
		"cowl": "ragged", "vest": false, "laces": false, "straps": "cross", "fur": true,
		"pauldrons": [], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": true,
		"patches": true,
		"colors": {
			"tunic": Color(0.165, 0.195, 0.200), "tunic_skirt": Color(0.145, 0.170, 0.175), "sleeve": Color(0.185, 0.215, 0.210),
			"trousers": Color(0.125, 0.135, 0.120), "cowl": Color(0.150, 0.175, 0.165), "hood": Color(0.200, 0.240, 0.205),
			"cloak": Color(0.095, 0.115, 0.100), "fur": Color(0.300, 0.270, 0.220), "vest": Color(0.130, 0.115, 0.090),
			"skin": Color(0.550, 0.470, 0.380), "hand": Color(0.580, 0.500, 0.410), "finger": Color(0.580, 0.500, 0.410),
		},
	},
	# the Bandit Captain: iron cap and shoulder plates, fur, a long dark plum cloak
	"captain": {
		"hair": "none", "beard": true, "hood": false, "mask": false, "cloak": true, "helm": true,
		"cowl": "none", "vest": true, "laces": false, "straps": "braces", "fur": true,
		"pauldrons": [1.0, -1.0], "pauldron_style": "plate", "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.215, 0.165, 0.220), "tunic_skirt": Color(0.235, 0.178, 0.240), "sleeve": Color(0.205, 0.190, 0.185),
			"trousers": Color(0.150, 0.135, 0.140), "vest": Color(0.130, 0.095, 0.078), "cloak": Color(0.175, 0.105, 0.170),
			"fur": Color(0.340, 0.310, 0.270),
		},
	},
	# Rook the Cutthroat: blood red from the ragged neckcloth to the torn cloak
	"rook": {
		"hair": "crop", "beard": false, "hood": false, "mask": false, "cloak": true,
		"cowl": "ragged", "vest": false, "laces": false, "straps": "cross",
		"pauldrons": [1.0], "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.360, 0.085, 0.065), "tunic_skirt": Color(0.300, 0.075, 0.060), "sleeve": Color(0.175, 0.135, 0.125),
			"trousers": Color(0.135, 0.112, 0.108), "cowl": Color(0.450, 0.115, 0.070), "cloak": Color(0.300, 0.065, 0.055),
			"pauldron": Color(0.135, 0.090, 0.072),
			"hair": Color(0.060, 0.045, 0.040), "brow": Color(0.050, 0.036, 0.030),
		},
	},
	# Hobb the Unhanged: bald, grizzled, and he kept the rope
	"hobb": {
		"hair": "none", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "none", "vest": true, "laces": true, "straps": "single", "noose": true,
		"pauldrons": [1.0, -1.0], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.335, 0.265, 0.170), "tunic_skirt": Color(0.300, 0.232, 0.148), "sleeve": Color(0.385, 0.350, 0.275),
			"trousers": Color(0.175, 0.150, 0.120), "vest": Color(0.120, 0.090, 0.068), "pauldron": Color(0.160, 0.118, 0.088),
			"beard": Color(0.420, 0.400, 0.370), "brow": Color(0.300, 0.280, 0.255),
		},
	},
	# --- Highcrown and the Sallow Mire (CASTLE_SWAMP_PLAN.md), 2026-11-28 ---
	# the Bleacher: a lye worker from Highcrown's vats, bleached cloth, hood and cloth mask, raw pale skin
	"bleacher": {
		"hair": "none", "beard": false, "hood": true, "mask": true, "cloak": false,
		"cowl": "ragged", "vest": true, "laces": false, "straps": "braces",
		"pauldrons": [], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.640, 0.625, 0.560), "tunic_skirt": Color(0.600, 0.585, 0.520), "sleeve": Color(0.660, 0.650, 0.600),
			"trousers": Color(0.420, 0.405, 0.360), "vest": Color(0.300, 0.255, 0.200), "cowl": Color(0.700, 0.690, 0.640),
			"hood": Color(0.720, 0.710, 0.660),
			"skin": Color(0.700, 0.580, 0.520), "hand": Color(0.720, 0.560, 0.500), "finger": Color(0.720, 0.560, 0.500),
		},
	},
	# the Bell-ringer: a lay brother of the Knights, ivory tabard over grey, a red hood, no armour
	"bellringer": {
		"hair": "none", "beard": false, "hood": true, "mask": false, "cloak": true,
		"cowl": "full", "vest": false, "laces": false, "straps": "single",
		"pauldrons": [], "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.700, 0.665, 0.580), "tunic_skirt": Color(0.660, 0.625, 0.545), "sleeve": Color(0.300, 0.295, 0.290),
			"trousers": Color(0.220, 0.215, 0.210), "cowl": Color(0.480, 0.090, 0.070), "hood": Color(0.450, 0.080, 0.065),
			"cloak": Color(0.560, 0.540, 0.490),
		},
	},
	# the Drowned: a dead villager of the mire, grey-green and swollen, rags, long lank hair
	"drowned": {
		"hair": "long", "beard": false, "hood": false, "mask": false, "cloak": false,
		"cowl": "ragged", "vest": false, "laces": true, "straps": "single",
		"pauldrons": [], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.185, 0.200, 0.150), "tunic_skirt": Color(0.160, 0.175, 0.130), "sleeve": Color(0.205, 0.215, 0.170),
			"trousers": Color(0.130, 0.135, 0.110), "cowl": Color(0.150, 0.160, 0.120),
			"skin": Color(0.430, 0.470, 0.400), "hand": Color(0.400, 0.440, 0.370), "finger": Color(0.400, 0.440, 0.370),
			"face": Color(0.420, 0.465, 0.395), "nose": Color(0.400, 0.440, 0.375), "ear": Color(0.410, 0.450, 0.380),
			"hair": Color(0.080, 0.090, 0.070), "brow": Color(0.070, 0.080, 0.060),
		},
	},
	# a second Drowned, so a group doesn't match: bald, a beard gone green, a rotten vest
	"drowned_b": {
		"hair": "none", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "none", "vest": true, "laces": false, "straps": "cross",
		"pauldrons": [], "forearms": {1.0: "wrap", -1.0: "bracer"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.210, 0.190, 0.140), "tunic_skirt": Color(0.190, 0.170, 0.125), "sleeve": Color(0.190, 0.200, 0.160),
			"trousers": Color(0.120, 0.125, 0.100), "vest": Color(0.100, 0.095, 0.075),
			"skin": Color(0.400, 0.450, 0.395), "hand": Color(0.380, 0.425, 0.370), "finger": Color(0.380, 0.425, 0.370),
			"face": Color(0.395, 0.445, 0.390), "nose": Color(0.380, 0.425, 0.370), "ear": Color(0.385, 0.435, 0.380),
			"beard": Color(0.150, 0.180, 0.110), "brow": Color(0.090, 0.100, 0.075),
		},
	},
	# the Mire Witch: moss-green hood and a long torn cloak, bone-pale hands
	"mire_witch": {
		"hair": "long", "beard": false, "hood": true, "mask": false, "cloak": true,
		"cowl": "ragged", "vest": false, "laces": false, "straps": "cross",
		"pauldrons": [], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.140, 0.165, 0.105), "tunic_skirt": Color(0.115, 0.135, 0.090), "sleeve": Color(0.160, 0.175, 0.120),
			"trousers": Color(0.100, 0.100, 0.080), "cowl": Color(0.200, 0.230, 0.135), "hood": Color(0.175, 0.205, 0.120),
			"cloak": Color(0.110, 0.125, 0.080),
			"skin": Color(0.560, 0.540, 0.470), "hand": Color(0.600, 0.580, 0.510), "finger": Color(0.600, 0.580, 0.510),
			"hair": Color(0.300, 0.300, 0.280),
		},
	},
	# the Bog Brute: a peat-cutter the mire changed, huge, mud-caked, a fur of moss on the shoulders
	"bog_brute": {
		"hair": "crop", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "none", "vest": true, "laces": true, "straps": "braces", "fur": true,
		"pauldrons": [1.0, -1.0], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.190, 0.150, 0.100), "tunic_skirt": Color(0.170, 0.135, 0.090), "sleeve": Color(0.215, 0.180, 0.130),
			"trousers": Color(0.120, 0.100, 0.075), "vest": Color(0.110, 0.085, 0.060), "pauldron": Color(0.140, 0.110, 0.075),
			"fur": Color(0.160, 0.200, 0.100),
			"skin": Color(0.500, 0.440, 0.360), "hand": Color(0.440, 0.380, 0.300), "finger": Color(0.440, 0.380, 0.300),
			"hair": Color(0.060, 0.055, 0.045), "beard": Color(0.090, 0.085, 0.060),
		},
	},
	# the Bog Lantern (named rare): a drowned priest, black cassock and a white cowl gone green
	"bog_lantern": {
		"hair": "none", "beard": true, "hood": true, "mask": false, "cloak": true,
		"cowl": "full", "vest": false, "laces": false, "straps": "single",
		"pauldrons": [], "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.090, 0.090, 0.085), "tunic_skirt": Color(0.080, 0.080, 0.075), "sleeve": Color(0.100, 0.100, 0.095),
			"trousers": Color(0.070, 0.070, 0.065), "cowl": Color(0.420, 0.460, 0.360), "hood": Color(0.380, 0.420, 0.330),
			"cloak": Color(0.060, 0.065, 0.060),
			"skin": Color(0.420, 0.470, 0.410), "hand": Color(0.400, 0.450, 0.390), "finger": Color(0.400, 0.450, 0.390),
			"face": Color(0.410, 0.460, 0.400), "beard": Color(0.220, 0.250, 0.200),
		},
	},
	# --- The two factions' tiers (owner's sheet, 2026-11-28) ---
	# White Knights tier 1, the Recruit: white hooded tabard over grey, no armour yet
	"wk_recruit": {
		"hair": "none", "beard": true, "hood": true, "mask": false, "cloak": false,
		"cowl": "full", "vest": false, "laces": false, "straps": "single",
		"pauldrons": [], "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.700, 0.680, 0.620), "tunic_skirt": Color(0.680, 0.655, 0.595), "sleeve": Color(0.300, 0.290, 0.280),
			"trousers": Color(0.230, 0.220, 0.210), "cowl": Color(0.660, 0.640, 0.585), "hood": Color(0.680, 0.660, 0.600),
		},
	},
	# White Knights tier 1, the Acolyte: a long white robe and hood, a red stole
	"wk_acolyte": {
		"hair": "none", "beard": false, "hood": true, "mask": false, "cloak": true,
		"cowl": "full", "vest": false, "laces": false, "straps": "single",
		"pauldrons": [], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.740, 0.715, 0.650), "tunic_skirt": Color(0.720, 0.695, 0.630), "sleeve": Color(0.720, 0.700, 0.640),
			"trousers": Color(0.600, 0.580, 0.530), "cowl": Color(0.500, 0.090, 0.070), "hood": Color(0.720, 0.700, 0.640),
			"cloak": Color(0.690, 0.665, 0.600),
		},
	},
	# White Knights tier 2, the Executioner: black hood and mask, mail and dark leather
	"wk_executioner": {
		"hair": "none", "beard": false, "hood": true, "mask": true, "cloak": false,
		"cowl": "full", "vest": true, "laces": false, "straps": "cross",
		"pauldrons": [1.0, -1.0], "pauldron_style": "plate", "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.120, 0.110, 0.105), "tunic_skirt": Color(0.140, 0.125, 0.115), "sleeve": Color(0.180, 0.170, 0.165),
			"trousers": Color(0.110, 0.100, 0.095), "vest": Color(0.090, 0.070, 0.060), "cowl": Color(0.080, 0.075, 0.072),
			"hood": Color(0.075, 0.070, 0.068), "pauldron": Color(0.250, 0.245, 0.240),
		},
	},
	# The Town Headsman, mini boss of the hunters' town (owner, 2026-12-25, concept A): a pointed
	# black sack hood with eye holes, sleeves ripped off, a black cloak to the knees, a knotted rope belt
	"headsman": {
		"hair": "none", "beard": false, "hood": false, "mask": false, "cloak": false, "sack_hood": true,
		"long_cloak": true, "torn_sleeves": true, "rope_belt": true, "rags": true, "belt": false, "pouch": false,
		"cowl": "none", "vest": false, "laces": false, "straps": "none", "sleeves": [], "muscle": true, "broad": true, "blood": true,
		"pauldrons": [], "forearms": {}, "quiver": false, "patches": false, "boot_color": "dark",
		"colors": {
			"tunic": Color(0.115, 0.100, 0.090), "tunic_skirt": Color(0.105, 0.092, 0.082), "trousers": Color(0.120, 0.106, 0.094),
			"hood": Color(0.085, 0.078, 0.072), "hood_edge": Color(0.040, 0.036, 0.034), "hood_lining": Color(0.012, 0.010, 0.009), "cloak": Color(0.035, 0.032, 0.032), "sleeve": Color(0.215, 0.172, 0.128), "skin": Color(0.520, 0.375, 0.270), "muscle": Color(0.540, 0.392, 0.285), "vein": Color(0.500, 0.355, 0.285), "hand": Color(0.500, 0.355, 0.255), "finger": Color(0.510, 0.362, 0.260), "rope": Color(0.400, 0.315, 0.190), "wrap": Color(0.520, 0.480, 0.390),
			"boot": Color(0.105, 0.072, 0.048), "boot_cuff": Color(0.135, 0.092, 0.060), "boot_foot": Color(0.095, 0.065, 0.043),
		},
	},
	# White Knights tier 2, the Inquisitor: a red robe and hood over black, a war priest
	"wk_inquisitor": {
		"hair": "none", "beard": true, "hood": true, "mask": false, "cloak": true,
		"cowl": "full", "vest": false, "laces": false, "straps": "single",
		"pauldrons": [], "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.400, 0.070, 0.060), "tunic_skirt": Color(0.360, 0.060, 0.052), "sleeve": Color(0.130, 0.110, 0.105),
			"trousers": Color(0.100, 0.090, 0.085), "cowl": Color(0.420, 0.075, 0.062), "hood": Color(0.380, 0.065, 0.055),
			"cloak": Color(0.300, 0.050, 0.045),
		},
	},
	# Dark Ages tier 1, the Shaman: a hide hood, fur, bone-pale paint, a long staff
	"da_shaman": {
		"hair": "long", "beard": true, "hood": true, "mask": false, "cloak": true,
		"cowl": "ragged", "vest": false, "laces": true, "straps": "cross", "fur": true,
		"pauldrons": [], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.200, 0.150, 0.110), "tunic_skirt": Color(0.180, 0.130, 0.095), "sleeve": Color(0.230, 0.180, 0.135),
			"trousers": Color(0.130, 0.105, 0.085), "cowl": Color(0.260, 0.200, 0.140), "hood": Color(0.240, 0.185, 0.130),
			"cloak": Color(0.150, 0.110, 0.080), "fur": Color(0.200, 0.170, 0.140),
		},
	},
	# Dark Ages tier 2, the Blackguard: an iron cap, plate shoulders, black and rust
	"da_blackguard": {
		"hair": "none", "beard": true, "hood": false, "mask": false, "cloak": true, "helm": true,
		"cowl": "none", "vest": true, "laces": false, "straps": "braces",
		"pauldrons": [1.0, -1.0], "pauldron_style": "plate", "forearms": {1.0: "bracer", -1.0: "bracer"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.110, 0.095, 0.090), "tunic_skirt": Color(0.125, 0.105, 0.098), "sleeve": Color(0.140, 0.125, 0.120),
			"trousers": Color(0.090, 0.080, 0.078), "vest": Color(0.070, 0.060, 0.056), "cloak": Color(0.260, 0.060, 0.045),
			"pauldron": Color(0.160, 0.150, 0.145),
		},
	},
	# Dark Ages tier 2, the Berserker: bare arms, a great fur mantle, war paint red
	"da_berserker": {
		"hair": "long", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "none", "vest": false, "laces": false, "straps": "cross", "fur": true,
		"pauldrons": [1.0], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.420, 0.300, 0.230), "tunic_skirt": Color(0.200, 0.140, 0.100), "sleeve": Color(0.560, 0.410, 0.300),
			"trousers": Color(0.150, 0.110, 0.080), "fur": Color(0.300, 0.230, 0.170),
			"hair": Color(0.300, 0.160, 0.080), "beard": Color(0.320, 0.170, 0.085), "brow": Color(0.200, 0.110, 0.060),
		},
	},
	# Dark Ages tier 2, the Blood Cultist: a deep red robe and hood, black under it
	"da_blood_cultist": {
		"hair": "none", "beard": false, "hood": true, "mask": true, "cloak": true,
		"cowl": "ragged", "vest": false, "laces": false, "straps": "single",
		"pauldrons": [], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": false,
		"colors": {
			"tunic": Color(0.280, 0.030, 0.030), "tunic_skirt": Color(0.240, 0.025, 0.025), "sleeve": Color(0.260, 0.030, 0.030),
			"trousers": Color(0.060, 0.040, 0.040), "cowl": Color(0.300, 0.035, 0.032), "hood": Color(0.320, 0.040, 0.035),
			"cloak": Color(0.200, 0.020, 0.020),
		},
	},
	# Dark Ages tier 2, the Plague Brute: huge, sickly yellow-green skin, rotten leather
	"da_plague_brute": {
		"hair": "none", "beard": false, "hood": false, "mask": false, "cloak": false,
		"cowl": "ragged", "vest": true, "laces": true, "straps": "braces",
		"pauldrons": [1.0, -1.0], "forearms": {1.0: "wrap", -1.0: "wrap"}, "quiver": false,
		"patches": true,
		"colors": {
			"tunic": Color(0.200, 0.190, 0.120), "tunic_skirt": Color(0.180, 0.170, 0.105), "sleeve": Color(0.420, 0.430, 0.280),
			"trousers": Color(0.120, 0.110, 0.080), "vest": Color(0.110, 0.095, 0.060), "cowl": Color(0.250, 0.240, 0.150),
			"pauldron": Color(0.150, 0.130, 0.090),
			"skin": Color(0.480, 0.500, 0.320), "hand": Color(0.450, 0.470, 0.300), "finger": Color(0.450, 0.470, 0.300),
			"face": Color(0.470, 0.490, 0.310), "nose": Color(0.450, 0.470, 0.300), "ear": Color(0.460, 0.480, 0.305),
		},
	},
	# Harl the Delver, the boss: a mail shirt under a torn miner's coat (harl_parts.gd adds the
	# coat, helmet, shoulder plate and black stone). A boss, so more detail than the others.
	"harl": {
		"hair": "nape", "beard": true, "hood": false, "mask": false, "cloak": false,
		"cowl": "none", "vest": false, "laces": false, "straps": "single",
		"pauldrons": [], "forearms": {}, "quiver": false, "patches": false,
		"harl": true, "atlas": 1024,
		"tunic_style": "mail", "skirt_style": "mail_skirt", "sleeves": [], "belt_margin": 0.034, "pouch": false,
		"colors": {
			"trousers": Color(0.125, 0.112, 0.100), "boot": Color(0.190, 0.135, 0.085), "boot_cuff": Color(0.215, 0.155, 0.098),
			"boot_foot": Color(0.180, 0.128, 0.080), "strap": Color(0.175, 0.112, 0.066), "belt": Color(0.200, 0.122, 0.070),
			"hair": Color(0.115, 0.095, 0.084), "beard": Color(0.135, 0.112, 0.098), "brow": Color(0.080, 0.064, 0.055), "plate": Color(0.160, 0.146, 0.136),
		},
	},
}
