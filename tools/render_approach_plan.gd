extends Node
## Draws the plan of the way from the Tithelands outpost to Highcrown's keep as one
## place (docs/approach/approach_plan.png): the village, its north gate, the zone
## border you walk straight over, the Order's war camp, the barbican, ditch and
## drawbridge, the Great Gate and the keep. To scale, north up, in realm metres:
## the Tithelands as they are, Highcrown moved so its drawbridge road (x 0) runs
## straight on from the village road (Highcrown x = realm x, z = realm z + 412).
## Windowed (it renders text):
##   Godot_console.exe --path . --script res://tests/run.gd -- ../tools/render_approach_plan

const OUT := "res://docs/approach/approach_plan.png"
const HC_DZ := -412.0          # Highcrown z -> realm z
const PX := 2.35               # pixels per metre
const X0 := -250.0             # realm x at the map's left edge
const Z0 := 45.0               # realm z at the map's top... (south is +z: top is the most negative)
const MAP_W := 500.0 * PX
const MAP_H := 610.0 * PX
const PANEL := 560.0
const MARGIN := 40.0

var font: Font
var c: Control


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	font = ThemeDB.fallback_font
	var vp := SubViewport.new()
	vp.size = Vector2i(int(MAP_W + PANEL + MARGIN * 3), int(MAP_H + MARGIN * 2 + 60))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	add_child(vp)
	# Under the drawing: the paper, then the two zones' ground pictures, cut to the map frame.
	var paper := ColorRect.new()
	paper.color = Color(0.93, 0.89, 0.79)
	paper.size = Vector2(vp.size)
	vp.add_child(paper)
	var map_rect := Rect2(Vector2(MARGIN, MARGIN + 50), Vector2(MAP_W, MAP_H))
	var clip := Control.new()
	clip.position = map_rect.position
	clip.size = map_rect.size
	clip.clip_contents = true
	vp.add_child(clip)
	for g in [["res://maps/minimap_tithelands.png", -182.0, -182.0, 364.0], ["res://maps/minimap_highcrown.png", -230.0, -230.0 + HC_DZ, 460.0]]:
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(g[0])))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		var r := _rect_m(g[1], g[2], g[1] + g[3], g[2] + g[3])
		tr.position = r.position - map_rect.position
		tr.size = r.size
		tr.modulate = Color(1, 1, 1, 0.75)
		clip.add_child(tr)
	c = Control.new()
	c.size = Vector2(vp.size)
	c.draw.connect(_draw_all)
	vp.add_child(c)
	for i in 4:
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/approach"))
	vp.get_texture().get_image().save_png(OUT)
	print("saved ", OUT)
	get_tree().quit()


## Realm metres -> pixel. The map's top is z = -560 (north), its bottom z = +45.
func p(x: float, z: float) -> Vector2:
	return Vector2(MARGIN + (x - X0) * PX, MARGIN + 50 + (z + 560.0) * PX)


func hc(x: float, z: float) -> Vector2:
	return p(x, z + HC_DZ)


func _rect_m(x0: float, z0: float, x1: float, z1: float) -> Rect2:
	var a := p(minf(x0, x1), minf(z0, z1))
	var b := p(maxf(x0, x1), maxf(z0, z1))
	return Rect2(a, b - a)


func _text(at: Vector2, s: String, size := 15, col := Color(0.12, 0.1, 0.08), align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= (width if width > 0 else font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) * 0.5
	c.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, width, size, 5, Color(0.96, 0.92, 0.82, 0.9))
	c.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, width, size, col)


func _dashed(a: Vector2, b: Vector2, col: Color, w := 2.0, dash := 10.0) -> void:
	c.draw_dashed_line(a, b, col, w, dash)


func _draw_all() -> void:
	var map_rect := Rect2(Vector2(MARGIN, MARGIN + 50), Vector2(MAP_W, MAP_H))
	_text(Vector2(MARGIN, MARGIN + 18), "From the outpost to the keep: one place, walked without loading", 26)
	_text(Vector2(MARGIN, MARGIN + 40), "Plan, to scale, north up. Ground: the Tithelands and Highcrown as built; Highcrown placed so its road runs straight on from the village road.", 14, Color(0.3, 0.26, 0.2))
	c.draw_rect(map_rect, Color(0.2, 0.16, 0.1), false, 2.0)
	_zone_labels()
	_village()
	_border()
	_camp()
	_castle()
	_route()
	_scale_and_north()
	_panel(Vector2(MARGIN * 2 + MAP_W, MARGIN + 50))


## A zone picture covering [x0, x0+size] x [z0, z0+size] (realm m), cut to the map.
func _draw_clipped(tex: Texture2D, x0: float, z0: float, size: float, clip: Rect2, tint: Color) -> void:
	var full := _rect_m(x0, z0, x0 + size, z0 + size)
	var shown := full.intersection(clip)
	if shown.size.x <= 0 or shown.size.y <= 0:
		return
	var ts := Vector2(tex.get_size())
	var src := Rect2((shown.position - full.position) / full.size * ts, shown.size / full.size * ts)
	c.draw_texture_rect_region(tex, shown, src, tint)


func _zone_labels() -> void:
	_text(p(-240, 30), "THE TITHELANDS", 18, Color(0.25, 0.3, 0.15))
	_text(p(-240, -548), "HIGHCROWN", 18, Color(0.3, 0.2, 0.15))


# --- The village (Tithelands, as built, with its north end changed) ------------------

func _village() -> void:
	var wood := Color(0.45, 0.3, 0.17)
	# Buildings and yards (outpost_layout.gd PADS): x, z, half width, half depth.
	var pads := [
		[0, -168, 19, 6, ""], [-24, -158, 9, 5, "Market"], [-44, -160, 6, 4, "Forge"], [26, -152, 10, 5, "Inn"],
		[41, -169, 9, 5, "Stable"], [28, -89, 7, 5, "Cottage"], [-28, -86, 7, 4, "Cottage"], [-50, -72, 9, 4, "Cottages"],
		[-14, -100, 4, 3, "Carpenter"],
	]
	for pd in pads:
		var r := _rect_m(pd[0] - pd[2], pd[1] - pd[3], pd[0] + pd[2], pd[1] + pd[3])
		if pd[4] == "":
			continue
		c.draw_rect(r, Color(0.55, 0.38, 0.22, 0.85))
		c.draw_rect(r, Color(0.2, 0.12, 0.06), false, 1.5)
		_text(r.position + Vector2(0, -4), pd[4], 13)
	_text(p(8, -132) , "Knight's Gap", 14, Color(0.2, 0.18, 0.12))
	_text(p(-190, -140), "THE OUTPOST", 15, Color(0.35, 0.18, 0.08))
	_text(p(-190, -133), "the Order's village", 13, Color(0.35, 0.18, 0.08))
	# NEW: the village palisade along its north side, with the north gate on the road.
	var zg := -176.0
	for seg in [[-78.0, -8.0], [8.0, 78.0]]:
		c.draw_line(p(seg[0], zg), p(seg[1], zg), wood, 5.0)
	for x in [-78.0, 78.0]:
		c.draw_line(p(x, zg), p(x, zg + 22), wood, 5.0)
	for gx in [-8.0, 8.0]:
		c.draw_rect(Rect2(p(gx, zg) - Vector2(7, 7), Vector2(14, 14)), Color(0.4, 0.26, 0.14))
	_text(p(84, -171), "NEW  Village north gate + toll: the Knights'", 13, Color(0.1, 0.35, 0.1))
	_text(p(84, -164), "      checkpoint, a timber gatehouse in a palisade", 13, Color(0.1, 0.35, 0.1))
	# REMOVED: the moat, drawbridge and painted castle just beyond it.
	var red := Color(0.75, 0.1, 0.08)
	var moat := _rect_m(-74, -194, 74, -183)
	_dashed(moat.position, moat.position + Vector2(moat.size.x, 0), red, 2.0)
	_dashed(moat.position + Vector2(0, moat.size.y), moat.end, red, 2.0)
	var fake := _rect_m(-70, -212, 70, -203)
	c.draw_rect(fake, Color(0.75, 0.1, 0.08, 0.12))
	_dashed(fake.position, fake.position + Vector2(fake.size.x, 0), red, 2.0)
	_text(p(-246, -199), "REMOVE  the outpost's moat, drawbridge", 13, red)
	_text(p(-246, -192), "and painted castle (they stood here)", 13, red)


func _border() -> void:
	var col := Color(0.15, 0.3, 0.6)
	_dashed(p(-250, -182), p(250, -182), col, 3.0, 14.0)
	_text(p(-246, -184.5), "ZONE BORDER: walk straight over it, no loading", 14, col)


# --- The war camp (Highcrown's Siege Lines, as built, road straightened) --------------

func _camp() -> void:
	var wood := Color(0.42, 0.28, 0.15)
	_text(hc(74, 214), "Cleared ground: the castle's", 13, Color(0.3, 0.25, 0.15))
	_text(hc(74, 221), "field of fire, nothing built", 13, Color(0.3, 0.25, 0.15))
	for pal in [[-135, 135, -12.6, 135], [12.6, 135, 135, 135], [-108, 160.2, -10.8, 160.2], [10.8, 160.2, 99, 160.2],
			[-10.8, 160.2, -5.5, 152], [10.8, 160.2, 5.5, 152]]:
		c.draw_line(hc(pal[0], pal[1]), hc(pal[2], pal[3]), wood, 4.0)
	for st in [[-126, 108, -10.8, 108], [10.8, 108, 126, 108], [-117, 145.8, -18, 148.5], [18, 148.5, 117, 145.8]]:
		_dashed(hc(st[0], st[1]), hc(st[2], st[3]), Color(0.3, 0.2, 0.1), 2.0, 4.0)
	for t in [[-54, 144], [-72, 149.4], [-36, 171], [-90, 171], [54, 144], [75.6, 151.2], [36, 172.8], [93.6, 171],
			[-117, 126], [117, 126], [-24, 186], [84, 186]]:
		var q := hc(t[0], t[1])
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -9), q + Vector2(9, 7), q + Vector2(-9, 7)]), Color(0.92, 0.88, 0.78))
		c.draw_polyline(PackedVector2Array([q + Vector2(0, -9), q + Vector2(9, 7), q + Vector2(-9, 7), q + Vector2(0, -9)]), Color(0.3, 0.2, 0.1), 1.5)
	for e in [["ballista", -30.6, 126], ["ballista", 30.6, 126], ["ballista", -81, 118.8], ["ballista", 81, 118.8],
			["trebuchet", -63, 176.4], ["trebuchet", 63, 180]]:
		var q := hc(e[1], e[2])
		var big: bool = e[0] == "trebuchet"
		c.draw_rect(Rect2(q - Vector2(6, 6) * (1.6 if big else 1.0), Vector2(12, 12) * (1.6 if big else 1.0)), Color(0.35, 0.22, 0.12))
	var camp_col := Color(0.35, 0.18, 0.08)
	var cy := 118.0
	for line in ["THE ORDER'S WAR CAMP", "(Siege Lines): tents,", "trench lines with", "checkpoints on the road,", "engines mustered under", "the walls, facing out"]:
		_text(hc(-228, cy), line, 14 if cy == 118.0 else 13, camp_col)
		cy += 7.0
	_text(hc(-58, 177), "trebuchet", 12)
	_text(hc(-24, 131), "ballista", 12)


# --- The castle (Highcrown as built) -------------------------------------------------

func _castle() -> void:
	var stone := Color(0.42, 0.4, 0.38)
	var dark := Color(0.2, 0.19, 0.18)
	# The dry ditch and the drawbridge over it.
	var ditch := _rect_m(-148.5, 87.3 + HC_DZ, 144.0, 98.1 + HC_DZ)
	c.draw_rect(ditch, Color(0.3, 0.27, 0.2, 0.65))
	_text(hc(-146, 96.5), "dry ditch", 12, Color(0.95, 0.9, 0.8))
	c.draw_rect(_rect_m(-3.5, 86.9 + HC_DZ, 3.5, 99.0 + HC_DZ), Color(0.55, 0.38, 0.2))
	# NEW: the barbican, a small walled forecourt in front of the drawbridge.
	var bx := 13.0
	for seg in [[-bx, 99.5, -bx, 112.0], [bx, 99.5, bx, 112.0], [-bx, 112.0, -4.0, 112.0], [4.0, 112.0, bx, 112.0]]:
		c.draw_line(hc(seg[0], seg[1]), hc(seg[2], seg[3]), Color(0.1, 0.35, 0.1), 5.0)
	_text(hc(17, 110), "NEW  Barbican: walled forecourt + outer gate", 13, Color(0.1, 0.35, 0.1))
	_text(hc(17, 103), "the drawbridge (7 m) over the ditch", 13)
	# Walls (highcrown_layout.gd WALLS).
	for w in [[-135, 84.6, 135, 84.6], [135, 84.6, 135, -5.4], [-135, 84.6, -135, -5.4], [-135, -5.4, 135, -5.4],
			[100.8, -5.4, 100.8, -102.6], [-100.8, -5.4, -100.8, -102.6], [-100.8, -102.6, 100.8, -102.6],
			[-18, 83.7, -18, 54], [18, 83.7, 18, 54], [-18, 54, 18, 54]]:
		c.draw_line(hc(w[0], w[1]), hc(w[2], w[3]), stone, 6.0)
		c.draw_line(hc(w[0], w[1]), hc(w[2], w[3]), dark, 1.5)
	for t in [[-135, 84.6, 8], [135, 84.6, 8], [-67.5, 84.6, 5.5], [67.5, 84.6, 5.5], [-135, 66, 5.5], [135, 26, 5.5],
			[-135, -5.4, 7], [135, -5.4, 7], [-100.8, -102.6, 8], [100.8, -102.6, 8], [-100.8, -54, 5.5], [100.8, -54, 5.5],
			[-36, -102.6, 5.5]]:
		c.draw_circle(hc(t[0], t[1]), t[2] * PX, stone)
		c.draw_arc(hc(t[0], t[1]), t[2] * PX, 0, TAU, 24, dark, 1.5)
	# The Great Gate: twin-tower gatehouse.
	for gx in [-7.5, 7.5]:
		c.draw_circle(hc(gx, 84.6), 5.0 * PX, stone)
		c.draw_arc(hc(gx, 84.6), 5.0 * PX, 0, TAU, 24, dark, 1.5)
	_text(hc(20, 80), "GREAT GATE (twin-tower gatehouse)", 13, Color(0.35, 0.1, 0.08))
	_text(hc(22, 66), "Gate Yard (Odo Vane)", 12)
	_text(hc(-128, 40), "OUTER BAILEY (12 m up)", 14, Color(0.2, 0.2, 0.2))
	_text(hc(-128, -10), "Rule Wall + Rule Gate", 12)
	_text(hc(-92, -40), "INNER CASTLE (24 m)", 14, Color(0.2, 0.2, 0.2))
	# The keep.
	var k := _rect_m(-12.6, -84.5 - 12.6 + HC_DZ, 12.6, -84.5 + 12.6 + HC_DZ)
	c.draw_rect(k, Color(0.35, 0.33, 0.32))
	c.draw_rect(k, dark, false, 2.0)
	_text(hc(16, -82), "THE KEEP (78 m, spire)", 15, Color(0.35, 0.1, 0.08))
	_text(hc(-60, -64), "Great Hall", 12)
	# The North Postern and on to the Sallow Mire.
	var np := hc(36, -102.6)
	c.draw_line(np, np + Vector2(0, -38), Color(0.15, 0.3, 0.6), 3.0)
	c.draw_colored_polygon(PackedVector2Array([np + Vector2(0, -46), np + Vector2(-7, -34), np + Vector2(7, -34)]), Color(0.15, 0.3, 0.6))
	_text(np + Vector2(10, -30), "North Postern: on to the Sallow Mire (also walked, no loading)", 13, Color(0.15, 0.3, 0.6))
	# The Gorge Path, the side way in along the river cliffs.
	var gorge := PackedVector2Array()
	for g in [[117, 162], [144, 135], [152, 115], [152, 89], [155, 72], [158.5, 58]]:
		gorge.append(hc(g[0], g[1]))
	c.draw_polyline(gorge, Color(0.5, 0.35, 0.2), 2.5)
	_text(hc(150, 150), "Gorge Path", 12)
	_text(hc(150, 157), "(side way)", 12)


# --- The road and the walk -----------------------------------------------------------

func _route() -> void:
	var road := Color(0.72, 0.58, 0.36)
	# The village road north (x ~0) over the border, straight through the camp to the drawbridge.
	c.draw_line(p(0, 40), p(0, -176), road, 9.0)
	c.draw_line(p(0, -176), hc(0, 112), Color(0.1, 0.35, 0.1, 0.9), 9.0)
	c.draw_line(hc(0, 54), hc(0, -72), road, 7.0)
	_text(hc(14, 199), "NEW  road straight on", 13, Color(0.1, 0.35, 0.1))
	_text(hc(14, 206), "(was a bend from the east)", 13, Color(0.1, 0.35, 0.1))
	# The view: from the village gate the gatehouse is ~150 m up the road, the keep beyond.
	var a := p(-3, -176)
	var b := hc(-3, 86)
	_dashed(a, b, Color(0.6, 0.15, 0.1, 0.8), 1.5, 6.0)
	var vy := 168.0
	for line in ["From the village gate:", "the gatehouse 150 m", "ahead over the camp,", "the keep 320 m"]:
		_text(hc(-228, vy), line, 13, Color(0.6, 0.15, 0.1))
		vy += 7.0
	# Distance marks down the left edge.
	var marks := [[-132.0, "Knight's Gap"], [-176.0, "village gate"], [-182.0, "border"],
		[-210.0, "camp starts"], [-300.0, "barbican"], [-325.0, "drawbridge"], [-327.4, ""], [-417.4, "Rule Gate"], [-496.5, "keep"]]
	var prev_y := -100.0
	for m in marks:
		var y := p(0, m[0]).y
		c.draw_line(Vector2(MARGIN, y), Vector2(MARGIN + 12, y), Color(0.2, 0.16, 0.1), 2.0)
		if m[1] != "" and absf(y - prev_y) > 14:
			_text(Vector2(MARGIN + 16, y + 5), m[1], 12, Color(0.3, 0.25, 0.18))
			prev_y = y


func _scale_and_north() -> void:
	var base := Vector2(MARGIN + 20, MARGIN + 50 + MAP_H - 24)
	var len_m := 100.0
	c.draw_rect(Rect2(base - Vector2(4, 22), Vector2(len_m * PX + 30, 32)), Color(0.96, 0.92, 0.82, 0.85))
	c.draw_line(base, base + Vector2(len_m * PX, 0), Color(0.1, 0.1, 0.1), 3.0)
	for i in 3:
		c.draw_line(base + Vector2(i * len_m * PX * 0.5, -6), base + Vector2(i * len_m * PX * 0.5, 6), Color(0.1, 0.1, 0.1), 2.0)
	_text(base + Vector2(0, -10), "0", 12)
	_text(base + Vector2(len_m * PX - 18, -10), "100 m", 12)
	var n := Vector2(MARGIN + MAP_W - 40, MARGIN + 100)
	c.draw_colored_polygon(PackedVector2Array([n + Vector2(0, -26), n + Vector2(10, 6), n + Vector2(-10, 6)]), Color(0.15, 0.12, 0.1))
	_text(n + Vector2(-6, 24), "N", 16)


# --- Notes ---------------------------------------------------------------------------

func _panel(at: Vector2) -> void:
	var r := Rect2(at, Vector2(PANEL, MAP_H))
	c.draw_rect(r, Color(0.97, 0.94, 0.86))
	c.draw_rect(r, Color(0.2, 0.16, 0.1), false, 2.0)
	var y := at.y + 30
	var x := at.x + 18
	var w := PANEL - 36
	var sections := [
		["The walk north (how a real castle town works)", [
			"1. Farmland and the old road.",
			"2. Knight's Gap: the ridge before the village.",
			"3. The outpost: the Order's village outside its castle (market, forge, inn, stable). Civilian, poorer; the Knights keep order.",
			"4. The village north gate: a timber gatehouse in the village palisade, with the toll. The Knights' checkpoint moves here.",
			"5. Over the zone border without a loading screen.",
			"6. Cleared ground: nothing built close to the walls (a real castle keeps a field of fire).",
			"7. The war camp: the Order's army mustered under its own walls. Trench lines with checkpoints on the road; engines face out, guarding the approach.",
			"8. The barbican: a small walled forecourt and outer gate before the ditch.",
			"9. The drawbridge over the dry ditch, into the Great Gate's twin-tower gatehouse.",
			"10. Gate Yard, outer bailey, Rule Wall, inner castle, the keep.",
		]],
		["What changes", [
			"- Outpost: remove the moat, drawbridge and painted castle at its north end. Close the village with a palisade and a north gate where the road leaves.",
			"- Highcrown sits where it really is: its Great Gate about 150 m north of the village gate, its road straight on from the village road (Highcrown moves 40 m east).",
			"- The road through the war camp runs straight from the border to the barbican (it bends in from the east today).",
			"- Add the barbican in front of the drawbridge.",
			"- What the outpost shows of the castle (the skyline) moves to the castle's real place and size, then becomes the real castle when walking without loading is in.",
			"- The Gorge Path stays as the side way in along the east cliffs.",
			"- The border: the ground blends from the village's height down to the camp's (6 m) over the cleared ground.",
		]],
	]
	for sec in sections:
		_text(Vector2(x, y), sec[0], 17, Color(0.3, 0.12, 0.06))
		y += 26
		for line: String in sec[1]:
			var lines := _wrap(line, w, 13)
			for l in lines:
				_text(Vector2(x, y), l, 13, Color(0.15, 0.12, 0.1))
				y += 18
			y += 4
		y += 14


func _wrap(s: String, width: float, size: int) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for word in s.split(" "):
		var t := word if cur == "" else cur + " " + word
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and cur != "":
			out.append(cur)
			cur = "   " + word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out
