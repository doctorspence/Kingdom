extends RefCounted
## Tithelands overhaul round 3, item T5: spawn composition and roadside storytelling (env-C).
## Same shapes as dressing_spawn.gd (see overhaul_dressing.gd header). Non-solid, outside the intro corridor
## (x -3..3, z -41..85; x -3..1, z 103..121). Heights come from the terrain at load.

const P := "outpost:props/"
const DEAD := "res://levels/tithelands/overhaul/"


static func groups() -> Array:
	var items: Array = []
	# Two tall dark trees frame the first view north (mid-ground silhouette either side of the road).
	items.append([DEAD + "dead_tree_b.res", -7.0, 86.0, 150.0, -0.1, {"scale": 1.9, "shadow": false}])
	items.append([DEAD + "dead_tree_a.res", 15.2, 79.0, 70.0, -0.1, {"scale": 1.75, "shadow": false}])
	# An abandoned cart tipped on the east verge: one wheel off, a dropped sack and a spilled basket.
	items.append(["outpost:carpenter/CR11_wooden_cart", 14.4, 83.4, 170.0, 0.0, {"tilt": Vector3(0.0, 0.0, -17.0), "scale": 1.08, "tint": Color(0.5, 0.45, 0.38)}])
	items.append([P + "DT10_broken_wagon_wheel", 11.4, 86.4, 40.0, 0.0, {"tint": Color(0.5, 0.45, 0.38)}])
	items.append([P + "DT03_empty_sack", 17.0, 82.0, 120.0, 0.0, {"tint": Color(0.5, 0.45, 0.38)}])
	items.append(["outpost:market/MK07_vegetable_basket", 12.6, 80.4, 60.0, 0.0, {"tilt": Vector3(100.0, 0.0, 0.0), "tint": Color(0.5, 0.45, 0.38)}])
	# Fallen branches under the roadside trees.
	items.append(["nature:dry_branches_medium_01", 14.2, 73.4, 25.0, 0.0, {"scale": 1.3}])
	items.append(["nature:dry_branches_medium_01", -7.5, 93.0, 110.0, 0.0, {"scale": 1.1}])
	return [[0.0, 0.0, 0.0, items]]


static func debris() -> Array:
	return [
		# Stones fallen from the wall foot, never onto the road.
		["disc", "kit:block_broken", -6.4, 138.0, 1.3, 4, 301, 0.35, 0.6, 0.12, {}],
		["disc", "kit:rubble", -6.4, 138.0, 1.6, 5, 302, 0.4, 0.7, 0.04, {}],
		["disc", "kit:block_broken", 6.4, 146.0, 1.3, 4, 303, 0.35, 0.6, 0.12, {}],
		["disc", "kit:rubble", 6.4, 146.0, 1.6, 5, 304, 0.4, 0.7, 0.04, {}],
	]
