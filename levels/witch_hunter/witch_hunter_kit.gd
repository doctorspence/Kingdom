extends RefCounted
## The witch-hunter zone's asset kit. `asset(id, variant)` gives one reusable
## asset: meshes, what is solid about it and how far away it is still drawn.
## Pieces the project already has (outpost, hideout, props, scanned nature) are
## reused as they are; the rest are built here, once, from the shared painted
## materials. Front of every piece is local +Z, the base sits at y = 0.
##
## Returned Dictionary:
##   parts: [[Mesh, Transform3D], ...]
##   solid: [[centre, size], ...] boxes (empty = walk through it)
##   far:   draw distance in metres
##   shadow: whether it casts the moon's shadow
## Lit props are not here: they are whole scenes (LIT).

const STONE := preload("res://levels/common/materials/stone.tres")
const DARK := preload("res://levels/common/materials/dark_stone.tres")
const ROCK := preload("res://levels/common/materials/rock.tres")
const IRON := preload("res://levels/common/materials/iron.tres")
const WOOD := preload("res://levels/common/materials/dark_wood.tres")
const PLANK := preload("res://levels/common/materials/wood.tres")
const CANVAS := preload("res://levels/common/materials/canvas.tres")
const BARK := preload("res://levels/common/materials/bark.tres")

const LIT := {
	"lantern_post": "res://assets/props/lighting/LT04_lantern_post.scn",
	"fire_basket": "res://assets/props/lighting/LT01_fire_basket.scn",
	"brazier": "res://assets/props/lighting/LT03_plinth_brazier.scn",
	"candles": "res://assets/props/lighting/LT07_shrine_candles.scn",
	"torch": "res://assets/outpost/vfx/FX01_standing_wooden_torch.scn",
	"cauldron": "res://assets/props/camp/CM02_cauldron_tripod.scn",
}

const OUT := "res://assets/outpost/"
const HIDE := "res://assets/hideout/"
const PROP := "res://assets/props/"
const NATURE := "res://assets/nature/"

## id -> [scene path, solid?]
const REUSED := {
	"fence_wood": [OUT + "cottages/CO07_garden_fence.scn", true],
	"fence_rail": [OUT + "stable/ST13_horse_fence_section.scn", true],
	"market_stall": [OUT + "buildings/B05_small_market_stall.scn", true],
	"merchant_table": [OUT + "market/MK04_merchant_table.scn", true],
	"cart": [OUT + "carpenter/CR11_wooden_cart.scn", true],
	"handcart": [OUT + "stable/ST23_wheelbarrow.scn", true],
	"barrel": [HIDE + "Storage_Containers/barrel_large.scn", true],
	"barrel_stack": [HIDE + "Storage_Containers/barrel_stack.scn", true],
	"barrels": [OUT + "castle_approach/CP14_supply_barrels.scn", true],
	"crate": [HIDE + "Storage_Containers/crate_large.scn", true],
	"crates": [OUT + "castle_approach/CP15_supply_crates.scn", true],
	"sacks": [HIDE + "Storage_Containers/sack_slumped.scn", false],
	"grain_sacks": [OUT + "market/MK08_grain_sacks.scn", true],
	"signpost": [HIDE + "Environmental_Props/sign_post.scn", true],
	"warning_sign": [OUT + "castle_approach/CP18_warning_sign.scn", true],
	"notice_board": [OUT + "inn/IN20_tavern_notice_board.scn", true],
	"bench": [OUT + "inn/IN03_outdoor_bench.scn", true],
	"woodpile": [OUT + "blacksmith/BS13_firewood_stack.scn", true],
	"hay": [OUT + "stable/ST04_rectangular_hay_bales.scn", true],
	"trough": [OUT + "stable/ST08_water_trough.scn", true],
	"scaffold": [HIDE + "Wooden_Structures/scaffold.scn", true],
	"platform": [HIDE + "Wooden_Structures/platform_4x2.scn", true],
	"ladder": [HIDE + "Wooden_Structures/ladder_3m.scn", false],
	"post": [HIDE + "Wooden_Structures/post_240cm.scn", true],
	"hitching_post": [OUT + "stable/ST12_hitching_post.scn", true],
	"banner_pole": [OUT + "castle_approach/CP03_banner_pole.scn", false],
	"pottery": [OUT + "market/MK14_clay_pots.scn", false],
	"wheel_broken": [OUT + "props/DT10_broken_wagon_wheel.scn", false],
	"tent_leanto": [PROP + "camp/CM01_leanto_tent.scn", true],
	"tent_small": [HIDE + "Camp_Equipment/tent_small.scn", true],
	"barricade": [HIDE + "Wooden_Structures/barricade.scn", true],
	"road_barrier": [OUT + "castle_approach/CP06_wooden_road_barrier.scn", true],
	"meat_rack": [HIDE + "Camp_Equipment/meat_rack.scn", true],
	"weapon_rack": [OUT + "blacksmith/BS19_weapon_rack.scn", true],
	"spear_rack": [OUT + "castle_approach/CP11_spear_rack.scn", true],
	"packs": [PROP + "camp/CM04_pack_pile.scn", false],
	"bones": [PROP + "bones/BN03_scattered_bones.scn", false],
	"skulls": [PROP + "bones/BN02_skulls.scn", false],
	"body_covered": [PROP + "bones/BN07_body_under_cloth.scn", false],
	"anvil": [OUT + "blacksmith/BS03_anvil_on_stump.scn", true],
	"rubble_stone": [OUT + "props/DT14_stone_piles.scn", false],
}

## id -> [gltf folder, draw distance, solid?, scale]
const SCANNED := {
	"fern": ["fern_02", 45.0, false, 1.5],
	"shrub": ["shrub_02", 80.0, false, 0.9],
	"shrub_small": ["shrub_03", 45.0, false, 1.6],
	"nettle": ["nettle_plant", 35.0, false, 2.2],
	"branches": ["dry_branches_medium_01", 40.0, false, 1.2],
	"cliff_big": ["rock_face_01", 260.0, true, 1.0],
	"cliff_small": ["rock_face_02", 200.0, true, 1.0],
}

var _cache := {}
var _scanned := {}
var _mats := {}


func asset(id: String, variant: int) -> Dictionary:
	var key := "%s#%d" % [id, variant]
	if not _cache.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		if REUSED.has(id):
			_cache[key] = _from_scene(REUSED[id][0], REUSED[id][1])
		elif SCANNED.has(id):
			_cache[key] = _from_scan(id, variant)
		else:
			_cache[key] = _built(id, variant, rng)
	return _cache[key]


## Plain colour materials made here (moss, mud, the dark inside a doorway...).
func _flat(name_: String, color: Color, rough := 1.0) -> StandardMaterial3D:
	if not _mats.has(name_):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic_specular = 0.2 if rough > 0.5 else 0.5
		_mats[name_] = m
	return _mats[name_]


func _moss() -> Material:
	# Cool blue-green, light enough that the zone tint does not turn it into black holes.
	return _flat("moss", Color(0.15, 0.22, 0.22))


func _void() -> Material:
	if not _mats.has("void"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.012, 0.01, 0.022)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats["void"] = m
	return _mats["void"]


# --- Reused scenes and scans -------------------------------------------------

func _from_scene(path: String, solid: bool) -> Dictionary:
	var node: Node = (load(path) as PackedScene).instantiate()
	var parts := []
	_gather(node, Transform3D.IDENTITY, parts)
	node.free()
	var box := _bounds(parts)
	# A few were built with their origin at the top: stand them on the ground.
	if box.position.y < -0.25:
		for part in parts:
			part[1] = Transform3D(Basis.IDENTITY, Vector3(0, -box.position.y, 0)) * (part[1] as Transform3D)
		box.position.y = 0.0
	var boxes := []
	if solid:
		boxes.append([box.get_center(), box.size * Vector3(0.9, 1.0, 0.9)])
	var big := maxf(box.size.x, maxf(box.size.y, box.size.z))
	return {"parts": parts, "solid": boxes, "far": clampf(big * 40.0, 45.0, 130.0), "shadow": big > 1.2}


func _gather(node: Node, at: Transform3D, parts: Array) -> void:
	if node is Node3D:
		at = at * (node as Node3D).transform
	if node is MeshInstance3D and node.mesh:
		var mesh: Mesh = node.mesh
		var instance := node as MeshInstance3D
		for s in mesh.get_surface_count():
			if instance.get_surface_override_material(s) or instance.material_override:
				mesh = mesh.duplicate()
				for i in mesh.get_surface_count():
					mesh.surface_set_material(i, instance.get_active_material(i))
				break
		parts.append([mesh, at])
	for child in node.get_children():
		_gather(child, at, parts)


func _bounds(parts: Array) -> AABB:
	var box := AABB()
	for i in parts.size():
		var b: AABB = (parts[i][1] as Transform3D) * (parts[i][0] as Mesh).get_aabb()
		box = b if i == 0 else box.merge(b)
	return box


## The scans hold several plants side by side: each variant is one of them, centred.
func _from_scan(id: String, variant: int) -> Dictionary:
	var info: Array = SCANNED[id]
	var folder: String = info[0]
	if not _scanned.has(folder):
		var node: Node = (load(NATURE + folder + "/" + folder + ".gltf") as PackedScene).instantiate()
		var found := []
		_gather(node, Transform3D.IDENTITY, found)
		node.free()
		_scanned[folder] = found
	var list: Array = _scanned[folder]
	var piece: Array = list[variant % list.size()]
	var box := _bounds([piece])
	var scale_: float = info[3]
	var centre := Vector3(box.get_center().x, maxf(box.position.y, -0.2), box.get_center().z)
	var at := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_), -centre * scale_) * (piece[1] as Transform3D)
	var boxes := []
	if info[2]:
		boxes.append([Vector3(0, box.size.y * 0.45 * scale_, 0), box.size * scale_ * Vector3(0.75, 0.9, 0.6)])
	return {"parts": [[piece[0], at]], "solid": boxes, "far": info[1], "shadow": info[2]}


# --- The two trees the project did not have --------------------------------------

## A weeping willow: a short split trunk, arching limbs and curtains of long leaf strands.
func willow(variant: int) -> Dictionary:
	var key := "willow#%d" % variant
	if not _cache.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var wood := MB.new()
		var leaves := SurfaceTool.new()
		leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(2.1, 2.7), rng.randf_range(-0.5, 0.5))
		wood.tube(BARK, Vector3(0, -0.3, 0), top * 0.5 + Vector3(rng.randf_range(-0.2, 0.2), 0, 0), 0.62, 0.45, 9)
		wood.tube(BARK, top * 0.5, top, 0.45, 0.36, 8)
		var limbs := rng.randi_range(6, 8)
		for l in limbs:
			var a := TAU * l / limbs + rng.randf_range(-0.35, 0.35)
			var out := Vector3(cos(a), 0, sin(a))
			var elbow := top + out * rng.randf_range(0.8, 1.4) + Vector3(0, rng.randf_range(1.4, 2.4), 0)
			# The outer limb droops and tapers to a twig, so no straight dark beam sticks out of the curtain.
			var tip := elbow + out * rng.randf_range(1.0, 1.8) + Vector3(0, rng.randf_range(-0.7, -0.1), 0)
			wood.tube(BARK, top, elbow, 0.17, 0.09, 6)
			wood.tube(BARK, elbow, tip, 0.09, 0.02, 5)
			for k in 13:
				var t := rng.randf()
				var from := elbow.lerp(tip, t) if k < 10 else top.lerp(elbow, rng.randf_range(0.6, 1.0))
				from += Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.3), rng.randf_range(-0.5, 0.5))
				var length := minf(rng.randf_range(1.4, 3.6), from.y - 1.1)
				var side := Vector3(rng.randf_range(0.22, 0.38), 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
				var drift := out * rng.randf_range(0.05, 0.45)
				var mid := from + drift * 0.8 + Vector3(0, -length * 0.45, 0)
				var end := from + drift + Vector3(0, -length, 0)
				var normal := (out + Vector3.UP * 0.8).normalized()
				var rows := [[from, 0.0], [mid, 0.5], [end, 1.0]]
				for r in 2:
					var a0: Vector3 = rows[r][0]
					var a1: Vector3 = rows[r + 1][0]
					for v: Array in [[a0 - side, Vector2(0, rows[r][1])], [a0 + side, Vector2(1, rows[r][1])], [a1 + side, Vector2(1, rows[r + 1][1])],
							[a0 - side, Vector2(0, rows[r][1])], [a1 + side, Vector2(1, rows[r + 1][1])], [a1 - side, Vector2(0, rows[r + 1][1])]]:
						leaves.set_normal(normal)
						leaves.set_uv(v[1])
						leaves.add_vertex(v[0])
		leaves.set_material(_strands())
		_cache[key] = {"wood": wood.commit(), "leaves": leaves.commit(), "radius": 0.55}
	return _cache[key]


func _strands() -> StandardMaterial3D:
	if not _mats.has("strands"):
		var img := Image.create(32, 128, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 88
		for stem in 4:
			var x := 4 + stem * 8
			var length := rng.randi_range(90, 127)
			for y in length:
				if rng.randf() < 0.15:
					x = clampi(x + rng.randi_range(-1, 1), 1, 30)
				img.set_pixel(x, y, Color(0.10, 0.13, 0.13))
				if y % 5 == 0:
					var way := 1 if (y / 5) % 2 else -1
					# blue-teal leaves (ART_DIRECTION foliage #142320 .. #4E6E63), not spring green
					var shade := Color(0.09, 0.16, 0.15).lerp(Color(0.22, 0.33, 0.31), rng.randf())
					for k in 7:
						for w in 2:
							var px := x + way * (k / 2 + w)
							if px >= 0 and px < 32 and y + k < 128:
								img.set_pixel(px, y + k, shade)
		img.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		m.distance_fade_min_distance = 0.7
		m.distance_fade_max_distance = 2.4
		_mats["strands"] = m
	return _mats["strands"]


## A Scots pine: a long bare reddish trunk, a few kinked limbs, flat clouds of needles high up.
func scots_pine(variant: int) -> Dictionary:
	var key := "scots#%d" % variant
	if not _cache.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var red := BARK.duplicate() as StandardMaterial3D
		red.albedo_color = Color(0.78, 0.45, 0.34)
		var wood := MB.new()
		var needles := SurfaceTool.new()
		needles.begin(Mesh.PRIMITIVE_TRIANGLES)
		var height := rng.randf_range(9.5, 12.0)
		var lean := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
		var last := Vector3(0, -0.3, 0)
		var radius := 0.34
		for i in range(1, 6):
			var t := i / 5.0
			var p := Vector3(0, height * t, 0) + lean * t * t + Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
			wood.tube(red if i > 2 else BARK, last, p, radius, radius * 0.8, 8)
			last = p
			radius *= 0.8
		var pads := rng.randi_range(5, 7)
		for k in pads:
			var t := lerpf(0.62, 1.0, float(k) / (pads - 1))
			var root := Vector3(0, height * t, 0) + lean * t * t
			var a := k * 2.4 + rng.randf_range(-0.5, 0.5)
			var reach := rng.randf_range(0.9, 2.4) * (1.0 if k < pads - 1 else 0.2)
			var centre := root + Vector3(cos(a), 0, sin(a)) * reach + Vector3(0, rng.randf_range(0.0, 0.7), 0)
			wood.tube(red, root, centre, 0.1, 0.045, 5)
			var spread := rng.randf_range(1.1, 1.7)
			for i in 16:
				var around := TAU * i / 16.0 + rng.randf_range(-0.2, 0.2)
				var dir := Vector3(cos(around), 0, sin(around))
				var at := centre + Vector3(0, rng.randf_range(-0.15, 0.35), 0)
				GeneratedTree._fan(needles, at, dir, spread * rng.randf_range(0.7, 1.15), spread * 0.32, 0.25, rng, 0.35 if i % 2 else -0.35)
		needles.set_material(GeneratedTree._fan_material())
		_cache[key] = {"wood": wood.commit(), "leaves": needles.commit(), "radius": 0.34}
	return _cache[key]


# --- Mesh building -------------------------------------------------------------

class MB:
	var tools := {}

	func _tool(mat: Material) -> SurfaceTool:
		if not tools.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(-1)  # flat facets
			tools[mat] = st
		return tools[mat]

	## A triangle facing away from `inside`.
	func tri(mat: Material, a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> void:
		if (b - a).cross(c - a).dot((a + b + c) / 3.0 - inside) > 0.0:
			var t := b
			b = c
			c = t
		var st := _tool(mat)
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)

	func quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3) -> void:
		tri(mat, a, b, c, inside)
		tri(mat, a, c, d, inside)

	## Eight corners: bottom ring then top ring, same order.
	func hexa(mat: Material, p: Array) -> void:
		var mid := Vector3.ZERO
		for v: Vector3 in p:
			mid += v / 8.0
		quad(mat, p[0], p[1], p[2], p[3], mid)
		quad(mat, p[4], p[5], p[6], p[7], mid)
		for i in 4:
			var j := (i + 1) % 4
			quad(mat, p[i], p[j], p[j + 4], p[i + 4], mid)

	## A block; `top` shrinks the upper face (tapered stone).
	func box(mat: Material, centre: Vector3, size: Vector3, basis := Basis.IDENTITY, top := 1.0) -> void:
		var h := size * 0.5
		var p := []
		for y: float in [-1.0, 1.0]:
			var k := 1.0 if y < 0.0 else top
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				p.append(centre + basis * Vector3(corner.x * h.x * k, y * h.y, corner.y * h.z * k))
		hexa(mat, p)

	## A round bar or trunk piece from a to b, closed at the ends.
	func tube(mat: Material, a: Vector3, b: Vector3, ra: float, rb: float, sides := 6) -> void:
		var dir := (b - a).normalized()
		var side := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD).normalized()
		var up := dir.cross(side)
		var mid := (a + b) * 0.5
		for i in sides:
			var u := TAU * i / sides
			var v := TAU * (i + 1) / sides
			var d0 := side * cos(u) + up * sin(u)
			var d1 := side * cos(v) + up * sin(v)
			quad(mat, a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb, mid)
			tri(mat, a, a + d0 * ra, a + d1 * ra, mid)
			tri(mat, b, b + d0 * rb, b + d1 * rb, mid)

	## A rough lump of rock (a jittered, squashed ball). `cap` paints upward faces.
	func lump(mat: Material, centre: Vector3, radii: Vector3, rough: float, rng: RandomNumberGenerator, cap: Material = null, basis := Basis.IDENTITY) -> void:
		var rows := 5
		var sides := 8
		var grid := []
		for j in rows + 1:
			var lat := -PI / 2.0 + PI * j / rows
			var ring := []
			var shared := 1.0 + rng.randf_range(-rough, rough)
			for i in sides:
				var lon := TAU * (i + (0.5 if j % 2 else 0.0)) / sides
				var k := shared if j == 0 or j == rows else 1.0 + rng.randf_range(-rough, rough)
				ring.append(centre + basis * (Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon)) * radii * k))
			grid.append(ring)
		for j in rows:
			for i in sides:
				var n := (i + 1) % sides
				for t: Array in [[grid[j][i], grid[j][n], grid[j + 1][n]], [grid[j][i], grid[j + 1][n], grid[j + 1][i]]]:
					var use := mat
					if cap:
						var normal: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
						if normal.length() > 0.001 and absf(normal.normalized().y) > 0.72 and (t[0].y + t[1].y) * 0.5 > centre.y:
							use = cap
					tri(use, t[0], t[1], t[2], centre)

	func commit() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for mat: Material in tools:
			var st: SurfaceTool = tools[mat]
			st.generate_normals()
			st.set_material(mat)
			st.commit(mesh)
		return mesh


func _one(m: MB, solid: Array, far: float, shadow := true) -> Dictionary:
	return {"parts": [[m.commit(), Transform3D.IDENTITY]], "solid": solid, "far": far, "shadow": shadow}


# --- Built pieces ---------------------------------------------------------------

func _built(id: String, variant: int, rng: RandomNumberGenerator) -> Dictionary:
	var m := MB.new()
	match id:
		# Rock
		"boulder_big", "boulder":
			var r := 1.35 if id == "boulder_big" else 0.75
			m.lump(ROCK, Vector3(0, r * 0.45, 0), Vector3(r, r * rng.randf_range(0.65, 0.9), r * rng.randf_range(0.8, 1.1)), 0.24, rng, _moss() if variant % 2 == 0 else null)
			return _one(m, [[Vector3(0, r * 0.5, 0), Vector3(r * 1.5, r, r * 1.5)]], 220.0 if r > 1.0 else 130.0)
		"rocks_small":
			for i in 6:
				var r := rng.randf_range(0.16, 0.5)
				m.lump(ROCK, Vector3(rng.randf_range(-0.9, 0.9), r * 0.3, rng.randf_range(-0.9, 0.9)), Vector3(r, r * 0.7, r * 0.9), 0.28, rng, _moss() if i == 0 else null)
			return _one(m, [], 65.0, false)
		"outcrop":
			for i in 5:
				var h := rng.randf_range(1.2, 3.2) * (1.0 if i else 1.2)
				var at := Vector3(rng.randf_range(-1.5, 1.5), h * 0.3, rng.randf_range(-1.0, 1.0)) if i else Vector3(0, h * 0.35, 0)
				var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.05, 0.3))
				m.lump(ROCK, at, Vector3(rng.randf_range(0.55, 1.0), h * 0.65, rng.randf_range(0.5, 0.85)), 0.22, rng, null, tilt)
			return _one(m, [[Vector3(0, 1.2, 0), Vector3(3.0, 2.4, 2.0)]], 240.0)
		"cave_mouth":
			# A ring of heavy rock round a black arched hollow.
			var pts := []
			for i in 13:
				var a := PI * i / 12.0
				pts.append(Vector3(-cos(a) * 2.0, sin(a) * 2.7, 0.25))
			for i in pts.size() - 1:
				m.tri(_void(), Vector3(0, 0, 0.0), pts[i] * Vector3(1, 1, 0), pts[i + 1] * Vector3(1, 1, 0), Vector3(0, 1, -5))
			for i in range(0, 13, 2):
				var p: Vector3 = pts[i]
				m.lump(ROCK, p * Vector3(1.22, 1.1, 1) + Vector3(0, 0.1, rng.randf_range(-0.2, 0.2)), Vector3(rng.randf_range(0.75, 1.05), rng.randf_range(0.75, 1.0), rng.randf_range(0.8, 1.2)), 0.25, rng, _moss())
			m.lump(ROCK, Vector3(-2.9, 0.7, 0.1), Vector3(1.2, 1.4, 1.3), 0.25, rng, _moss())
			m.lump(ROCK, Vector3(2.9, 0.6, 0.0), Vector3(1.3, 1.2, 1.2), 0.25, rng, _moss())
			m.lump(ROCK, Vector3(0.2, 3.6, -0.5), Vector3(2.6, 1.0, 1.5), 0.2, rng, _moss())
			return _one(m, [[Vector3(-2.7, 1.2, 0), Vector3(1.6, 2.4, 2.0)], [Vector3(2.7, 1.2, 0), Vector3(1.6, 2.4, 2.0)], [Vector3(0, 1.4, -0.4), Vector3(3.6, 2.8, 0.6)]], 200.0)
		# Wood and ground
		"log_fallen":
			var a := Vector3(-1.75, 0.3, rng.randf_range(-0.2, 0.2))
			var mid := Vector3(0.1, 0.34, rng.randf_range(-0.15, 0.15))
			var b := Vector3(1.75, 0.24, rng.randf_range(-0.2, 0.2))
			m.tube(BARK, a, mid, 0.36, 0.31, 8)
			m.tube(BARK, mid, b, 0.31, 0.25, 8)
			for i in 3:
				var from := a.lerp(b, rng.randf_range(0.15, 0.85))
				m.tube(BARK, from, from + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.3, 0.7), rng.randf_range(-0.7, 0.7)), 0.09, 0.03, 5)
			for i in 4:
				m.lump(_moss(), a.lerp(b, rng.randf_range(0.05, 0.95)) + Vector3(0, 0.27, 0), Vector3(rng.randf_range(0.2, 0.45), 0.07, rng.randf_range(0.15, 0.25)), 0.3, rng)
			return _one(m, [[Vector3(0, 0.3, 0), Vector3(3.5, 0.6, 0.6)]], 80.0)
		"log_seat":
			m.tube(BARK, Vector3(-0.8, 0.24, 0), Vector3(0.8, 0.24, 0), 0.24, 0.22, 8)
			return _one(m, [[Vector3(0, 0.24, 0), Vector3(1.6, 0.46, 0.45)]], 55.0)
		"stump":
			var r := rng.randf_range(0.4, 0.55)
			m.tube(BARK, Vector3(0, -0.1, 0), Vector3(0, rng.randf_range(0.5, 0.8), 0), r * 1.15, r * 0.85, 9)
			for i in 5:
				var a := TAU * i / 5.0 + rng.randf()
				m.tube(BARK, Vector3(cos(a) * r * 0.6, 0.25, sin(a) * r * 0.6), Vector3(cos(a) * r * 2.4, -0.1, sin(a) * r * 2.4), 0.16, 0.05, 5)
			m.lump(_moss(), Vector3(r * 0.3, 0.62, 0), Vector3(0.26, 0.08, 0.3), 0.3, rng)
			return _one(m, [[Vector3(0, 0.35, 0), Vector3(r * 1.7, 0.7, r * 1.7)]], 65.0)
		"snag":
			var h := rng.randf_range(2.8, 4.2)
			var lean := Vector3(rng.randf_range(-0.5, 0.5), h, rng.randf_range(-0.5, 0.5))
			m.tube(BARK, Vector3(0, -0.2, 0), lean * 0.55, 0.34, 0.24, 7)
			m.tube(BARK, lean * 0.55, lean, 0.24, 0.1, 6)
			for i in 3:
				var from := lean * rng.randf_range(0.45, 0.9)
				m.tube(BARK, from, from + Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(0.2, 0.9), rng.randf_range(-1.1, 1.1)), 0.09, 0.02, 4)
			return _one(m, [[Vector3(0, 1.4, 0), Vector3(0.6, 2.8, 0.6)]], 170.0)
		"roots":
			for i in 7:
				var a := TAU * i / 7.0 + rng.randf_range(-0.35, 0.35)
				var p := Vector3(0, 0.28, 0)
				var r := 0.17
				for step in 4:
					var q := p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.35, 0.55)
					q.y = [0.3, 0.06, 0.16, -0.12][step]
					m.tube(BARK, p, q, r, r * 0.7, 5)
					p = q
					r *= 0.7
					a += rng.randf_range(-0.5, 0.5)
			return _one(m, [], 50.0, false)
		"moss_patch":
			for i in 9:
				m.lump(_moss(), Vector3(rng.randf_range(-0.8, 0.8), 0.0, rng.randf_range(-0.8, 0.8)), Vector3(rng.randf_range(0.25, 0.6), rng.randf_range(0.04, 0.1), rng.randf_range(0.25, 0.55)), 0.35, rng)
			return _one(m, [], 40.0, false)
		"mud_bank":
			var mud := _flat("mud", Color(0.05, 0.04, 0.05), 0.35)
			for i in 4:
				m.lump(mud, Vector3(rng.randf_range(-1.4, 1.4), -0.05, rng.randf_range(-0.7, 0.7)), Vector3(rng.randf_range(0.9, 1.7), rng.randf_range(0.18, 0.38), rng.randf_range(0.6, 1.1)), 0.2, rng)
			return _one(m, [], 90.0, false)
		"reeds":
			var blade := _flat("reed", Color(0.20, 0.23, 0.17))
			var head := _flat("cattail", Color(0.13, 0.07, 0.05))
			for i in 20:
				var base := Vector3(rng.randf_range(-0.55, 0.55), -0.15, rng.randf_range(-0.55, 0.55))
				var top := base + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.9, 1.75), rng.randf_range(-0.3, 0.3))
				var side := Vector3(0.03, 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
				for face: Vector3 in [side.rotated(Vector3.UP, PI / 2.0), -side.rotated(Vector3.UP, PI / 2.0)]:
					m.tri(blade, base - side, base + side, top, base - face)
				if i % 4 == 0:
					m.tube(head, top.lerp(base, 0.14), top.lerp(base, 0.0), 0.04, 0.032, 5)
			return _one(m, [], 70.0, false)
		"lily_pads":
			var pad := _flat("lily", Color(0.07, 0.15, 0.11), 0.4)
			for i in 11:
				var c := Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(0.0, 0.012), rng.randf_range(-1.4, 1.4))
				var r := rng.randf_range(0.14, 0.34)
				var turn := rng.randf() * TAU
				for k in 7:
					var a := turn + TAU * k / 8.0
					var b := turn + TAU * (k + 1) / 8.0
					m.tri(pad, c, c + Vector3(cos(a) * r, 0, sin(a) * r), c + Vector3(cos(b) * r, 0, sin(b) * r), c + Vector3.DOWN)
			return _one(m, [], 60.0, false)
		"boardwalk":
			for i in 7:
				m.box(WOOD, Vector3(rng.randf_range(-0.07, 0.07), 0.04 + rng.randf_range(-0.015, 0.015), -1.07 + i * 0.36), Vector3(1.4, 0.07, 0.3), Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)))
			for sx: float in [-0.62, 0.62]:
				for sz: float in [-1.0, 1.0]:
					m.tube(WOOD, Vector3(sx, -1.4, sz), Vector3(sx, 0.2, sz), 0.09, 0.08, 6)
			return _one(m, [[Vector3(0, 0.0, 0), Vector3(1.4, 0.16, 2.5)]], 90.0)
		"dead_post":
			var top := Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.8, 1.6), rng.randf_range(-0.2, 0.2))
			m.tube(WOOD, Vector3(0, -0.5, 0), top, 0.11, 0.07, 6)
			return _one(m, [], 70.0, false)
		"skeleton_boat":
			for side: float in [-1.0, 1.0]:
				var last := Vector3(0, 0.42, -1.6)
				for i in range(1, 7):
					var t := i / 6.0
					var p := Vector3(side * sin(t * PI) * 0.65, 0.42 - sin(t * PI) * 0.06, -1.6 + t * 3.2)
					m.tube(WOOD, last, p, 0.06, 0.06, 5)
					if i < 6:
						m.tube(WOOD, p, Vector3(0, 0.03, p.z), 0.045, 0.045, 4)
						if side > 0.0 or i < 3:
							m.box(WOOD, Vector3(p.x * 0.7, 0.18, p.z - 0.25), Vector3(0.05, 0.24, 0.55), Basis(Vector3(0, 0, 1), -side * 0.7))
					last = p
			m.tube(WOOD, Vector3(0, 0.04, -1.6), Vector3(0, 0.04, 1.6), 0.07, 0.07, 5)
			return _one(m, [], 70.0)
		# Gothic stone
		"arch_ruin", "arch_broken":
			var broken := id == "arch_broken"
			for side: float in [-1.0, 1.0]:
				if broken and side > 0.0:
					m.box(STONE, Vector3(1.75, 0.35, 0), Vector3(0.75, 0.7, 0.75), Basis(Vector3.UP, 0.2))
					continue
				m.box(DARK, Vector3(side * 1.75, 0.18, 0), Vector3(0.95, 0.36, 0.95))
				for i in 8:
					m.box(STONE, Vector3(side * 1.75 + rng.randf_range(-0.02, 0.02), 0.55 + i * 0.36, 0), Vector3(0.66, 0.345, 0.66), Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)))
				m.box(DARK, Vector3(side * 1.75, 3.45, 0), Vector3(0.86, 0.22, 0.86))
			# The pointed head: two arcs of wedge stones.
			for side: float in [-1.0, 1.0]:
				var count := 7 if not (broken and side > 0.0) else 0
				for i in count:
					if broken and i > 4:
						continue
					var a := (i + 0.5) / 7.0 * 1.04
					var centre := Vector3(side * (-1.75 + 3.5 * cos(a)), 3.55 + 3.5 * sin(a) * 0.62, 0)
					var tangent := Vector2(-side * 3.5 * sin(a), 3.5 * cos(a) * 0.62)
					m.box(STONE if i % 3 else DARK, centre, Vector3(0.46, 0.47, 0.6), Basis(Vector3(0, 0, 1), atan2(tangent.y, tangent.x)))
			if not broken:
				m.box(DARK, Vector3(0, 5.55, 0), Vector3(0.34, 0.8, 0.7), Basis.IDENTITY, 0.4)
			m.lump(_moss(), Vector3(-1.75, 3.6, 0), Vector3(0.45, 0.1, 0.45), 0.3, rng)
			var posts := [[Vector3(-1.75, 1.8, 0), Vector3(0.75, 3.6, 0.75)]]
			if not broken:
				posts.append([Vector3(1.75, 1.8, 0), Vector3(0.75, 3.6, 0.75)])
			return _one(m, posts, 240.0)
		"column", "column_broken":
			var h := 3.5 if id == "column" else rng.randf_range(0.9, 1.7)
			m.box(DARK, Vector3(0, 0.15, 0), Vector3(0.9, 0.3, 0.9))
			m.tube(STONE, Vector3(0, 0.3, 0), Vector3(0, h - 0.3, 0), 0.31, 0.27, 8)
			if id == "column":
				m.box(DARK, Vector3(0, h - 0.2, 0), Vector3(0.62, 0.18, 0.62))
				m.box(STONE, Vector3(0, h - 0.02, 0), Vector3(0.8, 0.2, 0.8))
			else:
				m.lump(STONE, Vector3(0, h - 0.3, 0), Vector3(0.29, 0.22, 0.29), 0.4, rng)
				m.tube(STONE, Vector3(0.7, 0.24, 0.4), Vector3(1.7, 0.24, 0.9), 0.25, 0.25, 8)
			return _one(m, [[Vector3(0, h * 0.5, 0), Vector3(0.75, h, 0.75)]], 160.0)
		"wall_ruin":
			var tops := [4, 5, 5, 3, 4, 2, 2, 3]
			if variant % 2:
				tops.reverse()
			for i in 8:
				for j in int(tops[i]):
					var x := -1.75 + i * 0.5 + (0.12 if j % 2 else 0.0)
					m.box(STONE if rng.randf() < 0.75 else DARK, Vector3(x, 0.17 + j * 0.34, rng.randf_range(-0.025, 0.025)), Vector3(0.49, 0.335, 0.52), Basis(Vector3.UP, rng.randf_range(-0.04, 0.04)))
			for i in 4:
				m.box(STONE, Vector3(rng.randf_range(-2.0, 2.0), 0.12, rng.randf_range(0.55, 1.1)), Vector3(0.45, 0.28, 0.34), Basis(Vector3(1, 0.6, 0.2).normalized(), rng.randf_range(-0.4, 0.4)))
			m.lump(_moss(), Vector3(-0.7, 1.7, 0), Vector3(0.5, 0.09, 0.3), 0.3, rng)
			return _one(m, [[Vector3(0, 0.75, 0), Vector3(4.0, 1.5, 0.55)]], 150.0)
		"gate_pillar":
			var lean := Basis(Vector3(0, 0, 1), rng.randf_range(0.03, 0.11) * (-1.0 if variant % 2 else 1.0))
			m.box(DARK, Vector3(0, 0.2, 0), Vector3(1.05, 0.4, 1.05))
			m.box(STONE, lean * Vector3(0, 1.65, 0), Vector3(0.82, 2.5, 0.82), lean, 0.84)
			m.box(DARK, lean * Vector3(0, 3.02, 0), Vector3(1.0, 0.26, 1.0), lean)
			m.box(STONE, lean * Vector3(0, 3.36, 0), Vector3(0.6, 0.44, 0.6), lean, 0.05)
			return _one(m, [[Vector3(0, 1.6, 0), Vector3(0.9, 3.2, 0.9)]], 170.0)
		"iron_fence":
			for i in 11:
				var x := -1.2 + i * 0.24
				var h := 1.5 + (0.12 if i % 5 == 0 else 0.0) + rng.randf_range(-0.03, 0.03)
				var lean := rng.randf_range(-0.03, 0.03)
				m.tube(IRON, Vector3(x, -0.1, 0), Vector3(x + lean, h, 0), 0.022, 0.022, 4)
				m.box(IRON, Vector3(x + lean, h + 0.09, 0), Vector3(0.08, 0.18, 0.03), Basis.IDENTITY, 0.05)
			for y: float in [0.28, 1.28]:
				m.box(IRON, Vector3(0, y, 0), Vector3(2.5, 0.06, 0.05))
			return _one(m, [[Vector3(0, 0.8, 0), Vector3(2.5, 1.6, 0.14)]], 90.0)
		"iron_gate":
			for side: float in [-1.0, 1.0]:
				var hinge := Vector3(side * 1.65, 0, 0)
				var turn := Basis(Vector3.UP, 0.0 if side < 0.0 else -0.85)  # one leaf stands open
				for i in 8:
					var out := -side * (0.1 + i * 0.21)
					var h := 2.5 + 0.7 * sin(PI * 0.5 * i / 7.0)
					m.tube(IRON, hinge + turn * Vector3(out, 0.12, 0), hinge + turn * Vector3(out, h, 0), 0.028, 0.028, 4)
					m.box(IRON, hinge + turn * Vector3(out, h + 0.13, 0), Vector3(0.11, 0.26, 0.035), turn, 0.05)
				for y: float in [0.35, 2.15]:
					m.box(IRON, hinge + turn * Vector3(-side * 0.84, y, 0), Vector3(1.62, 0.09, 0.06), turn)
				m.tube(IRON, hinge, hinge + Vector3(0, 2.7, 0), 0.06, 0.06, 6)
			return _one(m, [[Vector3(-0.85, 1.4, 0), Vector3(1.6, 2.8, 0.16)]], 130.0)
		"statue_mourner", "statue_knight":
			m.box(DARK, Vector3(0, 0.15, 0), Vector3(1.25, 0.3, 1.25))
			m.box(STONE, Vector3(0, 0.65, 0), Vector3(0.92, 0.72, 0.92), Basis.IDENTITY, 0.9)
			m.box(DARK, Vector3(0, 1.07, 0), Vector3(1.05, 0.14, 1.05))
			if id == "statue_mourner":
				m.tube(STONE, Vector3(0, 1.14, 0), Vector3(0, 1.9, 0), 0.46, 0.28, 8)
				m.tube(STONE, Vector3(0, 1.9, 0), Vector3(0, 2.5, 0.04), 0.28, 0.24, 8)
				m.lump(STONE, Vector3(0, 2.68, 0.08), Vector3(0.23, 0.28, 0.25), 0.04, rng)
				m.box(_void(), Vector3(0, 2.65, 0.31), Vector3(0.2, 0.28, 0.04))
				for side: float in [-1.0, 1.0]:
					m.tube(STONE, Vector3(side * 0.27, 2.38, 0.0), Vector3(side * 0.06, 2.1, 0.3), 0.11, 0.075, 6)
			else:
				for side: float in [-1.0, 1.0]:
					m.box(STONE, Vector3(side * 0.17, 1.55, 0), Vector3(0.24, 0.85, 0.28), Basis.IDENTITY, 0.85)
					m.tube(STONE, Vector3(side * 0.38, 2.5, 0), Vector3(side * 0.08, 2.1, 0.32), 0.12, 0.08, 6)
					m.lump(DARK, Vector3(side * 0.36, 2.55, 0), Vector3(0.18, 0.14, 0.19), 0.05, rng)
				m.box(STONE, Vector3(0, 2.3, 0), Vector3(0.56, 0.68, 0.34), Basis(Vector3.RIGHT, 0.03), 1.15)
				m.tube(STONE, Vector3(0, 2.68, 0), Vector3(0, 3.02, 0), 0.17, 0.14, 8)
				m.box(DARK, Vector3(0, 2.88, 0.16), Vector3(0.2, 0.05, 0.04))
				m.box(DARK, Vector3(0, 1.65, 0.38), Vector3(0.1, 1.0, 0.05), Basis.IDENTITY, 1.2)
				m.box(DARK, Vector3(0, 2.18, 0.38), Vector3(0.42, 0.08, 0.09))
			m.lump(_moss(), Vector3(-0.3, 1.14, 0.25), Vector3(0.25, 0.06, 0.2), 0.3, rng)
			return _one(m, [[Vector3(0, 1.5, 0), Vector3(1.1, 3.0, 1.1)]], 170.0)
		"grave_round", "grave_gothic", "grave_cross", "grave_slab":
			var mat: Material = STONE if variant % 3 != 1 else DARK
			var tilt := Basis(Vector3.RIGHT, rng.randf_range(-0.13, 0.13)) * Basis(Vector3(0, 0, 1), rng.randf_range(-0.13, 0.13))
			var h := rng.randf_range(0.75, 1.1)
			if id == "grave_slab":
				m.box(mat, Vector3(0, 0.07, 0), Vector3(0.85, 0.18, 1.8), Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)), 0.92)
				m.box(DARK if mat == STONE else STONE, Vector3(0, 0.175, -0.1), Vector3(0.1, 0.04, 1.1))
				m.box(DARK if mat == STONE else STONE, Vector3(0, 0.175, -0.45), Vector3(0.45, 0.04, 0.1))
			elif id == "grave_cross":
				m.box(mat, tilt * Vector3(0, h * 0.55, 0), Vector3(0.18, h * 1.3, 0.16), tilt, 0.85)
				m.box(mat, tilt * Vector3(0, h * 0.92, 0), Vector3(0.68, 0.17, 0.14), tilt)
				m.box(DARK, Vector3(0, 0.06, 0), Vector3(0.55, 0.16, 0.45))
			else:
				m.box(mat, tilt * Vector3(0, h * 0.42, 0), Vector3(0.6, h, 0.15), tilt)
				var top := h * 0.92
				if id == "grave_round":
					var last := Vector3(-0.3, top, 0)
					for i in range(1, 7):
						var a := PI * i / 6.0
						var p := Vector3(-cos(a) * 0.3, top + sin(a) * 0.24, 0)
						for face: float in [-0.075, 0.075]:
							m.tri(mat, tilt * Vector3(0, top, face), tilt * (last + Vector3(0, 0, face)), tilt * (p + Vector3(0, 0, face)), tilt * Vector3(0, top, 0))
						m.quad(mat, tilt * (last + Vector3(0, 0, -0.075)), tilt * (p + Vector3(0, 0, -0.075)), tilt * (p + Vector3(0, 0, 0.075)), tilt * (last + Vector3(0, 0, 0.075)), tilt * Vector3(0, top, 0))
						last = p
				else:
					m.box(mat, tilt * Vector3(0, top + 0.19, 0), Vector3(0.6, 0.38, 0.15), tilt, 0.05)
			return _one(m, [[Vector3(0, h * 0.5, 0), Vector3(0.6, h, 0.25)]] if id != "grave_slab" else [], 75.0)
		"tomb_chest":
			m.box(DARK, Vector3(0, 0.1, 0), Vector3(2.35, 0.2, 1.15))
			m.box(STONE, Vector3(0, 0.55, 0), Vector3(2.05, 0.7, 0.9))
			for i in 4:
				m.box(DARK, Vector3(-0.72 + i * 0.48, 0.55, 0.46), Vector3(0.3, 0.46, 0.03))
				m.box(DARK, Vector3(-0.72 + i * 0.48, 0.55, -0.46), Vector3(0.3, 0.46, 0.03))
			m.box(DARK, Vector3(0.04, 0.98, 0), Vector3(2.25, 0.16, 1.08), Basis(Vector3.UP, 0.05))
			m.tube(STONE, Vector3(-0.55, 1.15, 0), Vector3(0.75, 1.12, 0), 0.17, 0.11, 7)
			m.lump(STONE, Vector3(-0.74, 1.18, 0), Vector3(0.15, 0.13, 0.15), 0.05, rng)
			return _one(m, [[Vector3(0, 0.55, 0), Vector3(2.2, 1.1, 1.05)]], 110.0)
		"crypt":
			m.box(DARK, Vector3(0, 0.12, 0), Vector3(3.3, 0.24, 3.9))
			m.box(STONE, Vector3(0, 1.35, 0), Vector3(2.8, 2.3, 3.3))
			for sx: float in [-1.42, 1.42]:
				for sz: float in [-1.66, 1.66]:
					m.box(DARK, Vector3(sx, 1.35, sz), Vector3(0.34, 2.35, 0.34))
					m.box(STONE, Vector3(sx, 2.85, sz), Vector3(0.32, 0.65, 0.32), Basis.IDENTITY, 0.05)
			m.box(DARK, Vector3(0, 2.58, 0), Vector3(3.1, 0.18, 3.6))
			# Steep stone roof with its gables.
			var roof := [Vector3(-1.45, 2.65, -1.7), Vector3(1.45, 2.65, -1.7), Vector3(1.45, 2.65, 1.7), Vector3(-1.45, 2.65, 1.7)]
			var front := Vector3(0, 3.75, 1.7)
			var back := Vector3(0, 3.75, -1.7)
			var core := Vector3(0, 2.9, 0)
			m.quad(DARK, roof[0], roof[3], front, back, core)
			m.quad(DARK, roof[1], roof[2], front, back, core)
			m.tri(STONE, roof[3], roof[2], front, core)
			m.tri(STONE, roof[0], roof[1], back, core)
			# The doorway, pointed and black, with a jamb each side.
			m.box(_void(), Vector3(0, 0.98, 1.66), Vector3(1.0, 1.55, 0.03))
			m.tri(_void(), Vector3(-0.5, 1.75, 1.675), Vector3(0.5, 1.75, 1.675), Vector3(0, 2.4, 1.675), Vector3(0, 2.0, 0))
			for side: float in [-1.0, 1.0]:
				m.box(DARK, Vector3(side * 0.62, 1.0, 1.72), Vector3(0.24, 1.6, 0.2))
				m.box(DARK, Vector3(side * 0.31, 2.13, 1.72), Vector3(0.9, 0.18, 0.2), Basis(Vector3(0, 0, 1), -side * 0.91))
			m.box(STONE, Vector3(0, 4.05, 1.65), Vector3(0.1, 0.62, 0.1))
			m.box(STONE, Vector3(0, 4.12, 1.65), Vector3(0.38, 0.1, 0.1))
			m.lump(_moss(), Vector3(-0.8, 2.75, -0.7), Vector3(0.6, 0.12, 0.7), 0.3, rng)
			return _one(m, [[Vector3(0, 1.4, 0), Vector3(3.0, 2.8, 3.5)]], 180.0)
		"obelisk":
			m.box(DARK, Vector3(0, 0.2, 0), Vector3(1.15, 0.4, 1.15))
			m.box(STONE, Vector3(0, 0.65, 0), Vector3(0.82, 0.5, 0.82))
			m.box(STONE, Vector3(0, 2.2, 0), Vector3(0.62, 2.6, 0.62), Basis.IDENTITY, 0.55)
			m.box(DARK, Vector3(0, 3.75, 0), Vector3(0.35, 0.5, 0.35), Basis.IDENTITY, 0.05)
			return _one(m, [[Vector3(0, 1.9, 0), Vector3(0.9, 3.8, 0.9)]], 200.0)
		# Wooden things the project did not have yet
		"well":
			for i in 12:
				var a := TAU * i / 12.0
				for j in 3:
					m.box(STONE, Vector3(sin(a) * 0.85, 0.16 + j * 0.29, cos(a) * 0.85), Vector3(0.46, 0.28, 0.26), Basis(Vector3.UP, a))
			m.tube(_void(), Vector3(0, 0.3, 0), Vector3(0, 0.55, 0), 0.74, 0.74, 12)
			for side: float in [-1.0, 1.0]:
				m.box(WOOD, Vector3(side * 0.95, 1.2, 0), Vector3(0.14, 2.4, 0.14))
				m.box(WOOD, Vector3(0, 2.55, side * 0.36), Vector3(2.4, 0.07, 0.85), Basis(Vector3.RIGHT, side * 0.55))
			m.tube(WOOD, Vector3(-0.95, 1.8, 0), Vector3(0.95, 1.8, 0), 0.1, 0.1, 8)
			m.tube(IRON, Vector3(0.1, 1.75, 0), Vector3(0.1, 1.0, 0), 0.012, 0.012, 4)
			return _one(m, [[Vector3(0, 0.6, 0), Vector3(1.9, 1.2, 1.9)]], 130.0)
		"tent_ridge":
			var back := [Vector3(-1.4, 0, -1.2), Vector3(0, 1.8, -1.2), Vector3(1.4, 0, -1.2)]
			var front := [Vector3(-1.4, 0, 1.2), Vector3(0, 1.8, 1.2), Vector3(1.4, 0, 1.2)]
			var core := Vector3(0, 0.6, 0)
			m.quad(CANVAS, back[0], front[0], front[1], back[1], core)
			m.quad(CANVAS, back[1], front[1], front[2], back[2], core)
			m.tri(CANVAS, back[0], back[1], back[2], core)
			# Front flaps drawn aside.
			m.tri(CANVAS, front[0], front[1], Vector3(-0.55, 0.0, 1.25), core)
			m.tri(CANVAS, front[2], front[1], Vector3(0.7, 0.0, 1.25), core)
			m.tri(_void(), Vector3(-0.55, 0, 1.18), front[1], Vector3(0.7, 0, 1.18), core)
			for z: float in [-1.32, 1.32]:
				m.tube(WOOD, Vector3(0, 0, z), Vector3(0, 1.98, z), 0.05, 0.05, 5)
			m.tube(WOOD, Vector3(0, 1.84, -1.4), Vector3(0, 1.84, 1.4), 0.045, 0.045, 5)
			return _one(m, [[Vector3(0, 0.6, 0), Vector3(2.2, 1.2, 2.4)]], 130.0)
		"spike_barricade":
			m.tube(WOOD, Vector3(-1.5, 0.55, 0), Vector3(1.5, 0.55, 0), 0.16, 0.16, 7)
			for i in 6:
				var x := -1.25 + i * 0.5
				for side: float in [-1.0, 1.0]:
					var a := Vector3(x + side * 0.08, 0.0, -side * 0.55)
					var tip := Vector3(x - side * 0.05, 1.25 + rng.randf_range(-0.1, 0.1), side * 0.65)
					var shoulder := a.lerp(tip, 0.82)
					m.tube(WOOD, a, shoulder, 0.07, 0.065, 6)
					m.tube(PLANK, shoulder, tip, 0.065, 0.004, 6)
			return _one(m, [[Vector3(0, 0.6, 0), Vector3(3.0, 1.2, 0.9)]], 110.0)
	push_warning("witch-hunter kit: unknown asset " + id)
	return {"parts": [], "solid": [], "far": 0.0, "shadow": false}
