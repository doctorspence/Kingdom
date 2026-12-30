class_name ShopArt
extends RefCounted
## Pictures for the shop screen. The backdrop is rendered by tools/shop_art; the item sheets
## by tools/item_icons (which also writes REGIONS: one picture per item, found by its id).

const BACKDROP := preload("res://assets/ui/shop/backdrop.png")
const SCALES := preload("res://assets/ui/shop/scales.png")
const WEAPONS := preload("res://assets/ui/shop/weapons.png")
const CLOTHES := preload("res://assets/ui/shop/clothes.png")
const GOODS := preload("res://assets/ui/shop/goods.png")
const TIER2 := preload("res://assets/ui/shop/tier2.png")
const ARMOR := preload("res://assets/ui/shop/armor.png")

const REGIONS := {
	&"item_bronze_sword": [WEAPONS, Rect2(70, 63, 117, 453)],
	&"item_iron_sword": [WEAPONS, Rect2(269, 62, 134, 454)],
	&"item_steel_sword": [WEAPONS, Rect2(473, 62, 142, 454)],
	&"item_rusty_sword": [WEAPONS, Rect2(687, 62, 130, 454)],
	&"item_bronze_2h_sword": [WEAPONS, Rect2(881, 62, 158, 614)],
	&"item_bronze_dagger": [WEAPONS, Rect2(1116, 62, 104, 294)],
	&"item_iron_2h_sword": [WEAPONS, Rect2(1297, 62, 158, 614)],
	&"item_iron_dagger": [WEAPONS, Rect2(1532, 62, 104, 294)],
	&"item_steel_2h_sword": [WEAPONS, Rect2(1713, 62, 158, 614)],
	&"item_steel_dagger": [WEAPONS, Rect2(1948, 63, 104, 293)],
	&"item_executioners_greatsword": [WEAPONS, Rect2(2138, 62, 140, 614)],
	&"item_bronze_mace": [WEAPONS, Rect2(2354, 57, 124, 467)],
	&"item_iron_mace": [WEAPONS, Rect2(2562, 57, 124, 467)],
	&"item_steel_mace": [WEAPONS, Rect2(2770, 57, 124, 467)],
	&"item_flanged_mace": [WEAPONS, Rect2(2989, 59, 98, 462)],
	&"item_woodcutters_axe": [WEAPONS, Rect2(53, 757, 133, 447)],
	&"item_executioners_axe": [WEAPONS, Rect2(318, 769, 93, 590)],
	&"item_harls_pick": [WEAPONS, Rect2(468, 773, 153, 429)],
	&"item_steel_pickaxe": [WEAPONS, Rect2(676, 773, 152, 429)],
	&"item_boar_spear": [WEAPONS, Rect2(909, 750, 102, 616)],
	&"item_odo_gatebar": [WEAPONS, Rect2(1129, 747, 78, 606)],
	&"item_wooden_staff": [WEAPONS, Rect2(1362, 752, 37, 610)],
	&"item_knotted_staff": [WEAPONS, Rect2(1536, 753, 93, 610)],
	&"item_mystic_staff": [WEAPONS, Rect2(1752, 768, 80, 594)],
	&"item_lantern_staff": [preload("res://assets/equipment/InventoryIcons/Weapons/item_lantern_staff.png"), Rect2(0, 0, 110, 768)],
	&"item_blackthorn_rod": [preload("res://assets/equipment/InventoryIcons/Weapons/item_blackthorn_rod.png"), Rect2(0, 0, 123, 768)],
	&"item_hunting_bow": [WEAPONS, Rect2(2210, 772, 183, 429)],
	&"item_bronze_bow": [WEAPONS, Rect2(2578, 769, 189, 436)],
	&"item_iron_bow": [WEAPONS, Rect2(2946, 769, 189, 436)],
	&"item_steel_bow": [WEAPONS, Rect2(130, 1457, 189, 436)],
	&"item_bronze_shield": [WEAPONS, Rect2(424, 1424, 301, 470)],
	&"item_steel_shield": [WEAPONS, Rect2(792, 1424, 301, 470)],
	&"item_iron_shield": [WEAPONS, Rect2(1160, 1427, 301, 307)],
	&"item_kite_shield": [WEAPONS, Rect2(1536, 1435, 285, 459)],
	&"item_round_shield": [WEAPONS, Rect2(1899, 1435, 295, 299)],
	&"item_iron_buckler": [WEAPONS, Rect2(2293, 1461, 244, 247)],
	&"item_mail_chausses": [CLOTHES, Rect2(838, 49, 212, 301)],
	&"item_mail_gauntlets": [CLOTHES, Rect2(1190, 92, 251, 238)],
	&"item_platebody": [CLOTHES, Rect2(1521, 65, 318, 428)],
	&"item_plate_legs": [CLOTHES, Rect2(1936, 55, 224, 443)],
	&"item_leather_body": [CLOTHES, Rect2(2257, 43, 318, 472)],
	&"item_leather_breeches": [CLOTHES, Rect2(2678, 49, 212, 300)],
	&"item_leather_boots": [CLOTHES, Rect2(81, 575, 238, 303)],
	&"item_leather_gloves": [CLOTHES, Rect2(454, 620, 251, 238)],
	&"item_leather_hood": [CLOTHES, Rect2(796, 591, 298, 290)],
	&"item_leather_pauldrons": [CLOTHES, Rect2(1154, 642, 316, 187)],
	&"item_mystic_gloves": [CLOTHES, Rect2(1558, 620, 251, 238)],
	&"item_mystic_hat": [CLOTHES, Rect2(1905, 584, 294, 266)],
	&"item_mystic_hood": [CLOTHES, Rect2(2268, 591, 298, 290)],
	&"item_mystic_shoes": [CLOTHES, Rect2(2656, 626, 239, 236)],
	&"item_mystic_robe_skirt": [CLOTHES, Rect2(61, 954, 292, 454)],
	&"item_mystic_robe_top": [CLOTHES, Rect2(409, 939, 334, 472)],
	&"item_wizard_cloak": [CLOTHES, Rect2(797, 960, 295, 445)],
	&"item_wizard_hat": [CLOTHES, Rect2(1169, 967, 293, 251)],
	&"item_wizard_hat_grey": [CLOTHES, Rect2(1537, 967, 294, 251)],
	&"item_wizard_hat_red": [CLOTHES, Rect2(1905, 968, 293, 250)],
	&"item_wizard_robe_bottom": [CLOTHES, Rect2(2269, 954, 292, 453)],
	&"item_wizard_robe_top": [CLOTHES, Rect2(2611, 939, 346, 473)],
	&"item_witchfinders_hat": [CLOTHES, Rect2(59, 1529, 301, 208)],
	&"item_health_potion": [GOODS, Rect2(75, 57, 101, 145)],
	&"item_antidote": [GOODS, Rect2(302, 58, 73, 145)],
	&"item_warming_draught": [GOODS, Rect2(485, 65, 115, 133)],
	&"item_bandage": [GOODS, Rect2(689, 75, 147, 133)],
	&"item_bread": [GOODS, Rect2(891, 82, 138, 92)],
	&"item_cooked_meat": [GOODS, Rect2(1109, 59, 118, 139)],
	&"item_raw_meat": [GOODS, Rect2(1316, 71, 125, 106)],
	&"item_blackstone_amulet": [GOODS, Rect2(1530, 50, 107, 146)],
	&"item_bone_amulet": [GOODS, Rect2(1738, 50, 108, 147)],
	&"item_hobbs_noose": [GOODS, Rect2(1953, 48, 92, 156)],
	&"item_copper_ring": [GOODS, Rect2(2151, 86, 114, 84)],
	&"item_iron_ring": [GOODS, Rect2(2357, 86, 118, 84)],
	&"item_ash_salts": [GOODS, Rect2(2568, 67, 126, 138)],
	&"item_black_iron_scrap": [GOODS, Rect2(2765, 60, 127, 129)],
	&"item_bog_moss": [GOODS, Rect2(2970, 75, 139, 123)],
	&"item_bone_fetish": [GOODS, Rect2(87, 267, 87, 145)],
	&"item_candle_stub": [GOODS, Rect2(277, 276, 118, 136)],
	&"item_censors_papers": [GOODS, Rect2(485, 263, 117, 145)],
	&"item_claw": [GOODS, Rect2(693, 266, 122, 133)],
	&"item_coarse_hide": [GOODS, Rect2(890, 267, 143, 150)],
	&"item_wolf_pelt": [GOODS, Rect2(1089, 266, 152, 149)],
	&"item_crossbow_bolts": [GOODS, Rect2(1348, 261, 62, 144)],
	&"item_fang": [GOODS, Rect2(1559, 263, 61, 145)],
	&"item_frayed_rope": [GOODS, Rect2(1726, 275, 127, 136)],
	&"item_gaolers_note": [GOODS, Rect2(1942, 270, 119, 131)],
	&"item_lye_cake": [GOODS, Rect2(2154, 281, 109, 102)],
	&"item_order_seal": [GOODS, Rect2(2360, 266, 109, 146)],
	&"item_ossuary_relic": [GOODS, Rect2(2560, 293, 128, 99)],
	&"item_scrap_leather": [GOODS, Rect2(2776, 283, 118, 120)],
	&"item_tabard_scrap": [GOODS, Rect2(2975, 271, 126, 136)],
	&"coins": [GOODS, Rect2(67, 495, 125, 115)],
	&"souls": [GOODS, Rect2(287, 479, 98, 139)],
	&"attack": [GOODS, Rect2(487, 491, 111, 109)],
	&"defense": [GOODS, Rect2(687, 470, 128, 148)],
	&"blade": [GOODS, Rect2(907, 477, 106, 132)],
	&"item_unsworn_longsword": [TIER2, Rect2(75, 60, 106, 457)],
	&"item_unsworn_shield": [TIER2, Rect2(278, 59, 276, 457)],
	&"item_unsworn_greatsword": [TIER2, Rect2(632, 60, 144, 617)],
	&"item_reaver_greataxe": [TIER2, Rect2(838, 157, 148, 423)],
	&"item_reaver_axe": [TIER2, Rect2(1046, 92, 148, 392)],
	&"item_reaver_maul": [TIER2, Rect2(1254, 82, 148, 572)],
	&"item_hartshorn_longbow": [TIER2, Rect2(1581, 59, 70, 618)],
	&"item_hartshorn_shortbow": [TIER2, Rect2(1951, 59, 66, 458)],
	&"item_hartshorn_spear": [TIER2, Rect2(2237, 60, 70, 617)],
	&"item_sootsteel_dagger": [TIER2, Rect2(2445, 60, 70, 297)],
	&"item_sootsteel_hooked_knife": [TIER2, Rect2(2633, 59, 110, 298)],
	&"item_sootsteel_shortsword": [TIER2, Rect2(2860, 60, 72, 457)],
	&"item_chainmail_body": [ARMOR, Rect2(23, 23, 468, 496)],
	&"item_chainmail_legs": [ARMOR, Rect2(513, 23, 212, 496)],
	&"item_kettle_hat": [ARMOR, Rect2(747, 23, 360, 496)],
	&"item_knight_breastplate": [ARMOR, Rect2(1129, 23, 496, 438)],
	&"item_knight_great_helm": [ARMOR, Rect2(1647, 23, 302, 496)],
	&"item_knight_leg_plates": [ARMOR, Rect2(1971, 23, 218, 496)],
	&"item_knight_spaudlers": [ARMOR, Rect2(2211, 23, 496, 262)],
}


## The sheet and the part of it that shows this item (or symbol): [Texture2D, Rect2].
## Empty when there is no picture yet: the item's own icon is used then.
static func region(id: StringName) -> Array:
	return REGIONS.get(id, [])


## False for an item without a picture: it shows a plain tile and its name.
static func has_picture(base: ItemData) -> bool:
	return REGIONS.has(base.id) or base.icon != null


## Draw a picture as big as fits in `r`.
static func draw(c: CanvasItem, id: StringName, r: Rect2, tint := Color.WHITE, offset := Vector2.ZERO) -> void:
	var entry := region(id)
	if entry.is_empty():
		return
	var src: Rect2 = entry[1]
	var size := src.size * minf(r.size.x / src.size.x, r.size.y / src.size.y)
	c.draw_texture_rect_region(entry[0], Rect2(r.get_center() - size * 0.5 + offset, size), src, tint)


static func item(c: CanvasItem, base: ItemData, r: Rect2, tint := Color.WHITE, offset := Vector2.ZERO) -> void:
	if REGIONS.has(base.id):
		draw(c, base.id, r, tint, offset)
	elif base.icon:
		UiStyle.item_icon(c, base.icon, Rect2(r.position + offset, r.size), tint)
	else:
		c.draw_rect(Rect2(r.position + offset, r.size).grow(-12), Color(base.icon_color, tint.a))


## The dark ground behind an item in the bag and the bank, with only a breath of its rarity
## colour (owner 2026-12-28: "make the background rarity color more subtle").
static func well(it: ItemInstance) -> Color:
	return Color(0.065, 0.059, 0.052).lerp(it.color(), 0.0 if it.rarity == ItemInstance.Rarity.COMMON else 0.045)


## The line around an item in the bag and the bank: its rarity, faint (owner 2026-12-28).
static func edge(it: ItemInstance) -> Color:
	return Color(0.55, 0.5, 0.42, 0.35) if it.rarity == ItemInstance.Rarity.COMMON else Color(it.color().lerp(Color(0.55, 0.5, 0.42), 0.15), 0.42)


## Like item(), for places of any shape (the bag, equipment slots, tabs): a picture lies on its
## side when the item does, and a long weapon leans across a place that is about square.
static func fitted(c: CanvasItem, base: ItemData, r: Rect2, tint := Color.WHITE) -> void:
	var entry := region(base.id)
	if entry.is_empty():
		item(c, base, r, tint)
		return
	var src: Vector2 = entry[1].size
	var shape := r.size.x / r.size.y
	var angle := 0.0
	var room := r.size
	if base.grid_size.y > base.grid_size.x and shape > 1.4:
		angle = PI * 0.5
		room = Vector2(r.size.y, r.size.x)
	elif base.weapon and src.y > src.x * 1.8 and shape > 0.7:
		angle = PI * 0.25
		# the largest size whose turned corners stay inside
		room = src * minf(r.size.x, r.size.y) * sqrt(2.0) / (src.x + src.y)
	c.draw_set_transform(r.get_center(), angle)
	draw(c, base.id, Rect2(-room * 0.5, room), tint)
	c.draw_set_transform(Vector2.ZERO)
