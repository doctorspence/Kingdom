extends RefCounted
## Overlooks (docs/world_bible/TERRAIN_IMPROVEMENT_PLAN.md, P1): a land script may list
## view_wedges, each a viewpoint and the direction it looks. ForestScatter and PlantScatter leave
## out anything in front of a viewpoint whose top would rise into the view, so the woods open
## where you stand and you see out over the trees further down the slope.
##
## A wedge: [x, z, yaw, half_angle, length, eye] in the zone's own metres.
##   yaw: the way it looks, in degrees (0 = north (-z), 90 = west, -90 = east, 180 = south).
##   half_angle: degrees either side of yaw. length: how far out the clearing reaches (m).
##   eye: the eye's height above the ground at x, z (1.8 standing; more on a tower).
##   Optional 7th value: the eye's height in the zone's own metres instead (for a viewpoint just
##   outside the zone's square, where the zone's own ground there isn't the walked ground).
## The view line falls DROP per metre from the eye (about 6 degrees), so trees well below the
## viewpoint stay as a canopy to look out over. Within NEAR m every tall thing goes, any direction.

## How tall a scattered tree counts as, times its scale (m).
const TREE_TOP := 22.0
## How fast the protected view line falls away from the eye (rise per metre).
const DROP := 0.105
## Around the viewpoint itself: cleared in every direction (m).
const NEAR := 6.0


## True if something at p (zone metres) whose top is at top_y would block one of the views.
static func blocks(terrain: Object, views: Array, p: Vector2, top_y: float) -> bool:
	for v: Array in views:
		var o := Vector2(float(v[0]), float(v[1]))
		var d := p.distance_to(o)
		if d > float(v[4]):
			continue
		if d > NEAR:
			var yaw := deg_to_rad(float(v[2]))
			var fwd := Vector2(-sin(yaw), -cos(yaw))
			if absf(rad_to_deg(fwd.angle_to(p - o))) > float(v[3]):
				continue
		var eye: float = float(v[6]) if v.size() > 6 else float(terrain.call(&"height_at", o.x, o.y)) + float(v[5])
		if top_y > eye - d * DROP:
			return true
	return false
