class_name ShopArt
extends RefCounted
## Painted pictures for the shop screen. The backdrop is rendered by tools/shop_art;
## the item sheets hold one painted picture per item, found by its id in REGIONS.

const BACKDROP := preload("res://assets/ui/shop/backdrop.png")
const SCALES := preload("res://assets/ui/shop/scales.png")
const GEAR := preload("res://assets/ui/shop/gear.png")
const CLOTHES := preload("res://assets/ui/shop/clothes.png")
const WEAPONS := preload("res://assets/ui/shop/weapons.png")
const SYMBOLS := preload("res://assets/ui/shop/symbols.png")

const REGIONS := {
	&"item_executioners_greatsword": [GEAR, Rect2(104, 10, 91, 262)],
	&"item_woodcutters_axe": [GEAR, Rect2(321, 15, 124, 259)],
	&"item_kite_shield": [GEAR, Rect2(548, 15, 158, 258)],
	&"item_hunting_bow": [GEAR, Rect2(820, 9, 107, 263)],
	&"item_wizard_hat_grey": [GEAR, Rect2(997, 40, 232, 209)],
	&"item_mail_gauntlets": [GEAR, Rect2(46, 313, 185, 187)],
	&"item_leather_boots": [GEAR, Rect2(270, 300, 216, 203)],
	&"item_platebody": [GEAR, Rect2(516, 294, 223, 218)],
	&"item_health_potion": [GEAR, Rect2(75, 541, 131, 182)],
	&"item_antidote": [GEAR, Rect2(321, 541, 126, 182)],
	&"item_warming_draught": [GEAR, Rect2(564, 540, 122, 182)],
	&"item_bandage": [GEAR, Rect2(778, 549, 183, 164)],
	&"item_bread": [GEAR, Rect2(1022, 560, 184, 142)],
	&"item_leather_hood": [GEAR, Rect2(35, 752, 212, 216)],
	&"item_leather_pauldrons": [GEAR, Rect2(273, 785, 224, 137)],
	&"item_chainmail_body": [GEAR, Rect2(527, 753, 201, 213)],
	&"item_chainmail_legs": [GEAR, Rect2(1034, 748, 158, 218)],
	&"item_bone_amulet": [GEAR, Rect2(63, 995, 150, 220)],
	&"item_iron_ring": [GEAR, Rect2(293, 1027, 173, 152)],
	&"item_round_shield": [GEAR, Rect2(519, 998, 212, 215)],
	&"item_wizard_cloak": [GEAR, Rect2(770, 993, 208, 230)],
	&"blade": [GEAR, Rect2(1019, 984, 201, 228)],
	&"item_leather_breeches": [CLOTHES, Rect2(66, 21, 139, 219)],
	&"item_leather_body": [CLOTHES, Rect2(287, 21, 196, 221)],
	&"item_mail_chausses": [CLOTHES, Rect2(562, 20, 130, 222)],
	&"item_plate_legs": [CLOTHES, Rect2(805, 21, 136, 222)],
	&"item_leather_gloves": [CLOTHES, Rect2(1017, 35, 206, 199)],
	&"item_wizard_hat": [CLOTHES, Rect2(19, 272, 229, 204)],
	&"item_wizard_hat_red": [CLOTHES, Rect2(270, 281, 219, 195)],
	&"item_wizard_robe_top": [CLOTHES, Rect2(523, 270, 208, 220)],
	&"item_wizard_robe_bottom": [CLOTHES, Rect2(769, 273, 203, 213)],
	&"item_witchfinders_hat": [CLOTHES, Rect2(1003, 290, 232, 176)],
	&"item_mystic_gloves": [CLOTHES, Rect2(30, 530, 206, 196)],
	&"item_mystic_hat": [CLOTHES, Rect2(268, 513, 222, 212)],
	&"item_mystic_hood": [CLOTHES, Rect2(520, 517, 212, 220)],
	&"item_mystic_shoes": [CLOTHES, Rect2(763, 547, 216, 164)],
	&"item_mystic_robe_skirt": [CLOTHES, Rect2(1010, 514, 220, 223)],
	&"item_mystic_robe_top": [CLOTHES, Rect2(24, 760, 214, 220)],
	&"item_blackstone_amulet": [CLOTHES, Rect2(313, 760, 131, 220)],
	&"item_hobbs_noose": [CLOTHES, Rect2(553, 763, 145, 217)],
	&"item_iron_sword": [CLOTHES, Rect2(817, 752, 107, 232)],
	&"item_cooked_meat": [CLOTHES, Rect2(1014, 785, 216, 168)],
	&"item_iron_2h_sword": [CLOTHES, Rect2(78, 998, 116, 235)],
	&"item_steel_2h_sword": [CLOTHES, Rect2(329, 998, 102, 237)],
	&"item_iron_dagger": [CLOTHES, Rect2(582, 1003, 86, 227)],
	&"item_copper_ring": [CLOTHES, Rect2(781, 1042, 173, 159)],
	&"item_steel_dagger": [CLOTHES, Rect2(1073, 1000, 98, 229)],
	&"item_bronze_sword": [WEAPONS, Rect2(96, 8, 100, 235)],
	&"item_steel_sword": [WEAPONS, Rect2(352, 8, 106, 234)],
	&"item_rusty_sword": [WEAPONS, Rect2(587, 9, 88, 232)],
	&"item_bronze_dagger": [WEAPONS, Rect2(835, 47, 63, 193)],
	&"item_bronze_2h_sword": [WEAPONS, Rect2(1061, 5, 102, 241)],
	&"item_lantern_staff": [WEAPONS, Rect2(101, 253, 92, 242)],
	&"item_harls_pick": [WEAPONS, Rect2(298, 270, 184, 225)],
	&"item_steel_pickaxe": [WEAPONS, Rect2(533, 270, 187, 225)],
	&"item_odo_gatebar": [WEAPONS, Rect2(825, 256, 73, 238)],
	&"item_executioners_axe": [WEAPONS, Rect2(1027, 257, 160, 238)],
	&"item_bronze_mace": [WEAPONS, Rect2(97, 506, 92, 230)],
	&"item_iron_mace": [WEAPONS, Rect2(343, 502, 94, 234)],
	&"item_steel_mace": [WEAPONS, Rect2(565, 500, 114, 237)],
	&"item_flanged_mace": [WEAPONS, Rect2(813, 503, 97, 233)],
	&"item_boar_spear": [WEAPONS, Rect2(1076, 501, 55, 234)],
	&"item_bronze_shield": [WEAPONS, Rect2(55, 759, 196, 198)],
	&"item_iron_shield": [WEAPONS, Rect2(321, 753, 145, 213)],
	&"item_steel_shield": [WEAPONS, Rect2(557, 745, 140, 227)],
	&"item_iron_buckler": [WEAPONS, Rect2(795, 782, 149, 153)],
	&"item_knotted_staff": [WEAPONS, Rect2(1075, 744, 65, 229)],
	&"item_wooden_staff": [WEAPONS, Rect2(133, 979, 29, 263)],
	&"item_mystic_staff": [WEAPONS, Rect2(356, 975, 68, 268)],
	&"item_bronze_bow": [WEAPONS, Rect2(580, 979, 90, 263)],
	&"item_iron_bow": [WEAPONS, Rect2(812, 975, 95, 266)],
	&"item_steel_bow": [WEAPONS, Rect2(1059, 979, 88, 263)],
	&"strength": [SYMBOLS, Rect2(57, 39, 164, 193)],
	&"agility": [SYMBOLS, Rect2(293, 36, 174, 194)],
	&"intellect": [SYMBOLS, Rect2(522, 75, 207, 121)],
	&"vitality": [SYMBOLS, Rect2(773, 55, 192, 177)],
	&"attack": [SYMBOLS, Rect2(1029, 39, 185, 194)],
	&"defense": [SYMBOLS, Rect2(48, 273, 169, 212)],
	&"power": [SYMBOLS, Rect2(279, 276, 204, 207)],
	&"crit": [SYMBOLS, Rect2(530, 280, 191, 198)],
	&"health": [SYMBOLS, Rect2(772, 296, 196, 180)],
	&"stamina": [SYMBOLS, Rect2(1022, 288, 191, 193)],
	&"resource": [SYMBOLS, Rect2(64, 525, 135, 201)],
	&"weight": [SYMBOLS, Rect2(289, 523, 185, 198)],
	&"souls": [SYMBOLS, Rect2(551, 511, 140, 211)],
	&"coins": [SYMBOLS, Rect2(765, 542, 201, 168)],
	&"item_ash_salts": [SYMBOLS, Rect2(20, 801, 223, 150)],
	&"item_black_iron_scrap": [SYMBOLS, Rect2(278, 781, 205, 178)],
	&"item_bog_moss": [SYMBOLS, Rect2(515, 782, 222, 189)],
	&"item_bone_fetish": [SYMBOLS, Rect2(801, 753, 139, 221)],
	&"item_candle_stub": [SYMBOLS, Rect2(1055, 759, 140, 205)],
	&"item_censors_papers": [SYMBOLS, Rect2(34, 1001, 186, 218)],
	&"item_claw": [SYMBOLS, Rect2(292, 1019, 180, 197)],
	&"item_coarse_hide": [SYMBOLS, Rect2(519, 1000, 210, 218)],
	&"item_crossbow_bolts": [SYMBOLS, Rect2(794, 999, 158, 219)],
	&"item_fang": [SYMBOLS, Rect2(1062, 995, 137, 227)],
}


## The sheet and the part of it that shows this item (or symbol): [Texture2D, Rect2].
## Empty when there is no painting yet: the item's own icon is used then.
static func region(id: StringName) -> Array:
	return REGIONS.get(id, [])


## False for the few crafting materials nobody has painted yet: they show a plain tile and their name.
static func has_picture(base: ItemData) -> bool:
	return REGIONS.has(base.id) or base.icon != null


## Draw a painting as big as fits in `r`, standing up. Long weapons are stretched a
## little so they fill their column of cells.
static func draw(c: CanvasItem, id: StringName, r: Rect2, tint := Color.WHITE, offset := Vector2.ZERO) -> void:
	var entry := region(id)
	if entry.is_empty():
		return
	var src: Rect2 = entry[1]
	var size := src.size * minf(r.size.x / src.size.x, r.size.y / src.size.y)
	if r.size.y >= r.size.x * 1.5:
		size.y = minf(r.size.y, size.y * 1.45)
	c.draw_texture_rect_region(entry[0], Rect2(r.get_center() - size * 0.5 + offset, size), src, tint)


static func item(c: CanvasItem, base: ItemData, r: Rect2, tint := Color.WHITE, offset := Vector2.ZERO) -> void:
	if REGIONS.has(base.id):
		draw(c, base.id, r, tint, offset)
	elif base.icon:
		UiStyle.item_icon(c, base.icon, Rect2(r.position + offset, r.size), tint)
	else:
		c.draw_rect(Rect2(r.position + offset, r.size).grow(-12), Color(base.icon_color, tint.a))
