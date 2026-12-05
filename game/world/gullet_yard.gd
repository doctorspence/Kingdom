extends RefCounted
## The Entrance Yard's dressing (Gullet area 2 in docs/gullet_overhaul/AUDIT.md; area 1 in
## GULLET_DESIGN.md). Split out of gullet.gd's _build_props on 2026-12-01 (technical director,
## no visual change) so the yard can be dressed without editing the big shared gullet.gd.
## `g` is the Gullet node (game/world/gullet.gd): use g.call(&"px", x, y), g.call(&"_asset", ...), and add children to g.
## Gullet coordinates: x east, z south, floor y 0. The yard is x -59..-42, z 16..34, 6 m high.
##
## Art overhaul (2026-12-02, environment artist): the yard reads as a worked quarry taken over in a
## hurry. Dressed cut faces are set into the rough walls (stepped courses, wedge pits), stacked cut
## stone on bearers, a lashed lifting tripod with a windlass, a tool rack, timber props waiting to be
## set, wooden carts and barrows, buckets, sacks and spoil, with the old dark oak against fresh pale
## timber for the outlaws' repairs. Everything sits on the edges and in the corners: the doorway line
## from the west door to the east tunnel, the two bandits and the floor between them, and the roof
## shaft at (-51, 25) stay open. Solid pieces are big ones against a wall only.
## Walls (yaw of a piece that faces into the yard): north z 16 -> 0, south z 34 -> PI, west x -59 -> PI/2, east x -42 -> -PI/2.


static func build(g: Node3D) -> void:
	# Hideout pieces kept from the first dressing: the broken barricade, a crate and a barrel.
	g.call(&"_asset", "Wooden_Structures/barricade", g.call(&"px", 160.0, 600.0), 0.3, true)
	g.call(&"_asset", "Storage_Containers/crate_large", g.call(&"px", 240.0, 650.0), 0.0, true)
	g.call(&"_asset", "Storage_Containers/barrel_small", g.call(&"px", 255.0, 640.0) + Vector3(0.6, 0, 0.8), 0.0, true)
	# The broken crate, moved out of the middle (it sat under the roof shaft) to the north-west edge.
	g.call(&"_asset", "Storage_Containers/crate_broken", Vector3(-55.9, 0, 18.9), 1.1)

	# Seen from the two official viewpoints (camera 1.8 m up, 70 deg vertical fov): the west door looks east and
	# sees the north wall for x > -51.7, the far east wall and the south-east; the east tunnel looks west and sees
	# the west wall, the north wall for x < -51.3 and the south wall for x < -51.3. The supplies are scaled up
	# (picks, wedges and ropes need to read at 10-15 m) and two hung lanterns light the dark south side.

	# Dressed cut faces set into the rough walls (they stand 0.6-0.8 m out; the rock hides their backs).
	_p(g, "cut_face", 0, Vector3(-50.6, 0, 16.0), 0.0, true)
	_p(g, "cut_face", 2, Vector3(-51.2, 0, 34.0), PI, true)
	_p(g, "cut_face", 1, Vector3(-59.0, 0, 31.8), PI * 0.5, true)
	_p(g, "cut_face", 1, Vector3(-42.0, 0, 19.4), -PI * 0.5, true)

	# Cut stone stacked on bearers: north-west corner, south-east corner.
	_p(g, "stack_cut", 0, Vector3(-57.1, 0, 17.4), 0.0, true)
	_p(g, "stack_cut", 1, Vector3(-44.9, 0, 33.0), PI + 0.05, true, 1.1)

	# The lifting tripod with its windlass in the south-west corner (back leg to the wall), seen from the east door.
	_p(g, "tripod", 0, Vector3(-56.0, 0, 31.2), PI + 0.35, false, 1.25)

	# Timber: props waiting to be set against the west wall north of the door, hewn beams south of it, round props on the south wall.
	_p(g, "props_lean", 0, Vector3(-58.5, 0, 18.7), PI * 0.5, false, 1.25)
	_p(g, "timber_pile", 0, Vector3(-57.7, 0, 27.6), PI * 0.5 + 0.06, true, 1.3)
	_p(g, "timber_pile", 1, Vector3(-52.6, 0, 33.1), PI + 0.04, true, 1.3)

	# Tool rack and tools on the north wall by the lantern (seen from the west door); hand tools dropped where the work stopped.
	_p(g, "rack", 0, Vector3(-45.6, 0, 16.05), 0.0, true, 1.6)
	_p(g, "tools", 0, Vector3(-49.0, 0, 17.9), 0.6, false, 1.6)
	_p(g, "tools", 0, Vector3(-55.2, 0, 28.8), 2.2, false, 1.5)

	# A wooden cart on the east wall south of the tunnel exit (shafts pointing north, clear of z 23-27), barrows, buckets.
	_p(g, "cart", 1, Vector3(-43.3, 0, 31.0), PI * 0.5, true, 1.3)
	_p(g, "barrow", 1, Vector3(-48.4, 0, 33.1), -0.2, false, 1.2)
	_p(g, "barrow", 0, Vector3(-47.9, 0, 17.6), 0.5, false, 1.25)
	_p(g, "bucket", 1, Vector3(-49.2, 0, 31.9), 0.3, false, 1.3)
	_p(g, "bucket", 0, Vector3(-46.9, 0, 17.2), 2.0, false, 1.4)

	# Spoil by the west corner, and a few chipped blocks at the cut faces.
	_p(g, "spoil", 0, Vector3(-58.0, 0, 33.0), 2.0, false)
	var rubble := QuarryKit.mesh("rubble", 1)
	for r in [[-54.4, 16.9, 0.2], [-43.8, 17.8, 1.4], [-58.2, 25.2, 2.6], [-49.2, 33.3, 0.9]]:
		QuarryKit.place(g, rubble, Vector3(r[0], 0, r[1]), r[2], false, false)

	# Hurried occupation: sacks, a bedroll, water, a tool box and a rope coil (hideout pieces, not solid).
	g.call(&"_asset", "Storage_Containers/sack_slumped", Vector3(-55.2, 0, 17.3), 0.4)
	g.call(&"_asset", "Storage_Containers/sack_grain", Vector3(-55.0, 0, 18.1), 1.2)
	g.call(&"_asset", "Camp_Equipment/bedding_open", Vector3(-44.6, 0, 18.9), -0.5)
	g.call(&"_asset", "Storage_Containers/barrel_water", Vector3(-42.9, 0, 21.6), 0.0, true)
	g.call(&"_asset", "Storage_Containers/mining_box_tools", Vector3(-51.7, 0, 17.2), 0.2)
	g.call(&"_asset", "Mining_Equipment/rope_coil", Vector3(-58.1, 0, 29.6), 0.8)

	# Two more hung miner's lanterns over the work (the yard was lit only on its north side): one over the
	# tripod and timber in the south-west, one over the cart and cut-stone stack in the south-east.
	g.call(&"_hung_lantern", Vector3(-54.8, 3.4, 28.8), 0.7)
	g.call(&"_hung_lantern", Vector3(-45.3, 3.4, 31.6), 0.7)


## One quarry-kit piece at Gullet-local `pos` (floor y 0), turned `yaw` radians; solid = a box collider for big pieces at walls.
static func _p(g: Node3D, kind: String, variant: int, pos: Vector3, yaw: float, solid: bool, size := 1.0) -> void:
	var mi := QuarryKit.place(g, QuarryKit.piece(kind, variant), pos, yaw, solid)
	mi.scale = Vector3.ONE * size
