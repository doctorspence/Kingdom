extends SceneTree
## One-off hand fixes to the witch-hunter heightmap (levels/witch_hunter/source/witch_hunter_height_m.f32),
## applied after F:/game assets/map/witch_hunter/make_heightmap.py made it. Rerunning that Python
## script would undo them: run this again afterwards, then tools/build_witch_hunter.gd -- ground.
## Run:  godot --headless --path . -s tools/witch_hunter_ground_fixes.gd
## Meant to run once per fresh heightmap (a second run only nudges the feathered edges a little more).

const PATH := "res://levels/witch_hunter/source/witch_hunter_height_m.f32"
const RES := 505
const SIZE := 360.0
const STEP := SIZE / (RES - 1)


func _init() -> void:
	var heights := FileAccess.get_file_as_bytes(PATH).to_float32_array()
	assert(heights.size() == RES * RES)
	var changed := _town_bank(heights)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_buffer(heights.to_byte_array())
	f.close()
	print("ground fixes: %d heights changed" % changed)
	quit()


## The bank between the settlement square (pad at 10.5 m) and the Hunters Hall terrace (13.5 m)
## was a lumpy rock-faced hump at map (100, 182). Make it one even grass slope, 3 m over 10 m
## (about 17 degrees), from map y 176 to 186, feathered into the old ground at the ends (x 84-128).
func _town_bank(heights: PackedFloat32Array) -> int:
	var changed := 0
	for r in RES:
		var y := SIZE - r * STEP
		if y < 174.0 or y > 188.0:
			continue
		for c in RES:
			var x := c * STEP
			if x < 80.0 or x > 132.0:
				continue
			var t := smoothstep(176.0, 186.0, y)
			var slope := lerpf(10.5, 13.5, t)
			# full strength from x 88 to 124, fading out over 4 m each side; and over 2 m at the
			# top and bottom of the band so the pads themselves are untouched.
			var w := smoothstep(84.0, 88.0, x) * (1.0 - smoothstep(124.0, 128.0, x))
			w *= smoothstep(174.0, 176.0, y) * (1.0 - smoothstep(186.0, 188.0, y))
			if w <= 0.0:
				continue
			var i := r * RES + c
			var h := lerpf(heights[i], slope, w)
			if absf(h - heights[i]) > 0.001:
				changed += 1
			heights[i] = h
	return changed
