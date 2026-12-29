extends Node3D
## The quarry's workings. Since the Gullet mouth art pass (2026-12-29) everything here (block stacks, half-cut blocks,
## crane, spoil, carts, rack) is built by game/world/mouth/works.gd with its own timber and carved stone. The node stays
## for the zone's lists of roots. The walk lines and spawn circles it kept clear are kept by the new part.

@export var terrain: SculptedTerrain
