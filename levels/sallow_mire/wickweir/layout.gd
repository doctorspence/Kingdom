extends RefCounted
## Rectangles in metres from the one threshold. North is negative Z.
## The room outline drives floors, walls, scatter clearance and the test perimeter.
const ORIGIN := Vector3(-98, 4.1, -90)
const ENTRY := Rect2(-9, -18, 18, 18)
const TOWER := Rect2(-10, -47, 20, 18)
const SANCTUM := Rect2(-12, -77, 24, 24)
const YARD := Rect2(-35, -33, 16, 14)
const MILL := Rect2(-48, -54, 16, 14)
const EBB := Rect2(-32, -73, 16, 14)
const CHAPEL := Rect2(18, -59, 16, 14)
const LOOMS := Rect2(34, -38, 16, 14)
const FLOOD := Rect2(16, -20, 16, 14)
const WEST_CACHE := Rect2(-34, -16, 10, 8)
const EAST_CACHE := Rect2(36, -71, 10, 8)
const ROOMS := [ENTRY, TOWER, SANCTUM, YARD, MILL, EBB, CHAPEL, LOOMS, FLOOD, WEST_CACHE, EAST_CACHE]
const HEIGHTS := [7, 10, 12, 8, 7, 8, 9, 8, 8, 6, 6]
const PATHS := [
	# Spine. The bell hangs above the path and the sealed gate is behind it.
	Rect2(-3,-53,6,35),
	# West. Herb Yard, crooked mill, Ebb and the cache off the south branch.
	Rect2(-19,-41,9,6), Rect2(-19,-41,6,18), Rect2(-44,-29,31,6),
	Rect2(-44,-47,6,38), Rect2(-44,-15,15,6),
	Rect2(-37,-69,6,22), Rect2(-37,-69,13,6),
	# The drain shortcut to the north-west corner of the tower.
	Rect2(-27,-66,6,18), Rect2(-27,-54,16,6), Rect2(-17,-54,6,15),
	Rect2(-17,-45,10,6),
	# East. Reed Chapel, northern cache, looms, Flood.
	Rect2(10,-41,11,6), Rect2(15,-55,6,20), Rect2(15,-55,30,6),
	Rect2(23,-70,6,18), Rect2(23,-70,18,6),
	Rect2(39,-55,6,24), Rect2(32,-34,10,6), Rect2(32,-34,6,24),
	Rect2(24,-16,14,6),
	# East return, under the ferry chains.
	Rect2(11,-37,6,27), Rect2(7,-37,10,6), Rect2(11,-16,13,6),
]

static func clearings() -> PackedVector3Array:
	var spots := PackedVector3Array()
	for box: Rect2 in ROOMS + PATHS + [Rect2(-3,0,6,26)]:
		var center := box.get_center() + Vector2(ORIGIN.x,ORIGIN.z)
		var half := box.size * .5
		var along := Vector2.RIGHT if half.x > half.y else Vector2.DOWN
		var radius := minf(half.x,half.y)
		var length := maxf(half.x,half.y) - radius
		var count := maxi(1, ceili(length*2/radius))
		for i in count+1:
			var p := center + along*lerpf(-length,length,float(i)/count)
			spots.append(Vector3(p.x,p.y,radius*1.42+1.8))
			if length == 0:
				break
	return spots
