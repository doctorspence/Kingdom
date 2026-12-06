class_name Gullet
extends Node3D
## The Gullet: an abandoned quarry held by bandits (GULLET_DESIGN.md, floor plan in
## GULLET_MAP.svg). Built from a block of rock with rooms and tunnels carved out.
## Local meters: x east, z south, the ground floor is y = 0.
## Map pixels convert as x = (px - 700) / 10, z = (py - 430) / 10.
##
##   1 Entrance yard   2 Old tunnels   3 Bandit camp (two stories)   4 Shrine alcove
##   5 The Excavation (two stories)   6 Deep chamber (boss)
## A small river runs through the camp and the Excavation.

const STONE := "res://levels/common/materials/dark_stone.tres"
const WOOD := "res://levels/common/materials/wood.tres"
const DARK_WOOD := "res://levels/common/materials/dark_wood.tres"

## Builders for each area (a RefCounted holding this node, see the file headers).
const TIMBERS := preload("res://game/world/gullet_timbers.gd")
const CAMP := preload("res://game/world/gullet_camp.gd")
const DIG := preload("res://game/world/gullet_dig.gd")
const DEEP := preload("res://game/world/gullet_deep.gd")
const WATER := preload("res://game/world/gullet_water.gd")
const DAMP := preload("res://game/world/gullet_damp.gd")
const SHRINE_ALCOVE := preload("res://game/world/gullet_shrine_alcove.gd")

## Carved space: [x0, z0, x1, z1, height, floor y (optional, default 0)]
const CARVES := [
	[-59, 16, -42, 34, 6],            # 1 entrance yard
	[-43.5, 23, -25, 27, 3.8],        # 2 tunnel: yard to the first bend
	[-29, 11, -25, 27, 3.8],          #   up the long hall
	[-41, 11, -25, 15, 3.8],          #   west along the bottom of the loop
	[-41, -7, -37, 15, 3.8],          #   north up the west side
	[-41, -7, -14, -3, 3.8],          #   east to the camp's west door
	[-28, 11.3, -16.3, 14.7, 3.6],    #   barricade route: east...
	[-19.7, -6.7, -16.3, 14.7, 3.6],  #   ...and north to the camp door
	[-35, 7.5, -30.8, 11.5, 4.0],     #   the nook for the archer
	[-50, 2.3, -37, 5.7, 3.6],        #   branch to the hidden chest (secret wall at x -45)
	[-57, 1, -48.5, 7, 4.5],          #   hidden chest room
	[-14.5, -19, 27.5, 9, 10.0],      # 3 bandit camp (ground floor, upper walkway inside it)
	[27, -4.2, 31.5, 0.2, 3.8],       #   east corridor to the Excavation
	[15.3, 8, 18.7, 15.8, 3.8],       #   south to the shrine
	[9, 14.2, 25, 21, 5.0],           # 4 shrine alcove
	[25, -18, 33.5, -14, 7.2, 2.0],   #   rope bridge passage (upper level)
	[30, -28, 68, 5, 11.0],           # 5 the Excavation
	[47, 3.5, 51, 24, 3.8],           #   corridor south to the fog gate
	[6, 23.2, 59, 41, 9.0],           # 6 deep chamber
	[-43.5, 28.5, 6.5, 31.5, 3.6],    #   shortcut back to the entrance (opens after the boss)
	[-62.5, 20.85, -57.5, 24.15, 3.6], #   the way in: the quarry descent (quarry_descent.gd) arrives here, open on its west end
]
## Rock around everything: center x, y, z, then size.
const ROCK := [0.0, 6.0, 0.0, 150.0, 18.0, 100.0]

## Wooden walkways: [x0, z0, x1, z1, top y]. 0.4 thick.
const DECKS := [
	[-12.5, -18.6, 25.5, -13.4, 4.0],   # camp: upper walkway
	[32.5, -27.2, 66.0, -21.5, 4.0],    # Excavation: north gallery
	[32.5, -27.2, 37.5, -10.5, 4.0],    # Excavation: west gallery
	[25.4, -16.6, 32.6, -15.2, 4.0],    # the rope bridge deck
]

## The river, in two lengths with a hidden culvert between. [points], width.
const RIVER := [
	[[16, -18.8], [15.2, -13], [17.5, -8], [19, -3.5], [22.5, -1.2], [26, -0.7], [29, -0.7], [31.5, -0.7],
	[34, 0.3], [38, 1.8], [43, 2.4], [49, 1.4], [55, 2.6], [61, 2.0], [66, 3.4]],
]
const RIVER_WIDTH := 1.9

## Torch and fire lights, in map pixels: [px, py, brightness, height]
const LIGHTS := [
	[120, 612, 0.8, 2.2], [255, 612, 0.8, 2.2], [440, 575, 0.6, 2.2], [300, 395, 0.6, 2.2], [545, 372, 0.6, 2.2],
	[1000, 402, 0.6, 2.2], [590, 262, 1.4, 5.8], [945, 262, 1.4, 5.8], [575, 500, 1.3, 3.5], [950, 500, 1.3, 3.5],
	[1045, 178, 0.9, 5.8], [1350, 178, 0.9, 5.8], [1040, 460, 0.9, 3.5], [1350, 455, 0.9, 3.5], [1190, 490, 0.5, 2.2],
	[1190, 570, 0.5, 2.2], [520, 430, 0.5, 2.2], [1190, 636, 0.6, 2.2], [785, 820, 0.8, 3.0], [1270, 700, 0.8, 3.0],
	[240, 730, 0.4, 2.2], [900, 606, 1.0, 2.5], [1090, 330, 0.8, 3.5], [1000, 740, 0.6, 4.0],
	# camp, second pass: tents, east half, deck archers
	[670, 472, 1.1, 3.2], [825, 475, 1.1, 3.2], [880, 445, 1.2, 3.6], [650, 292, 1.0, 5.4], [880, 292, 1.0, 5.4],
	# Excavation, round 3: the falls wall, the north gallery, the east block stack
	[1130, 463, 1.1, 3.0], [1230, 463, 1.1, 3.0], [1120, 166, 1.0, 5.0], [1235, 166, 1.0, 5.0], [1345, 285, 1.0, 3.2],
]

## Pillars in the deep chamber (cover from Harl's Black Shard): map pixels.
const PILLARS := [[880, 700], [880, 800], [1080, 690], [1080, 810], [1200, 730], [960, 750]]


## How wide the roof holes are cut, as a share of the radius in SHAFTS: small holes.
const HOLE_SCALE := 0.6
## Light through a hole by day, the share left under the moon, and the bounce off the floor.
const SHAFT_ENERGY := 11.0
const SHAFT_NIGHT := 0.12
const SHAFT_BOUNCE := 0.5
const SHAFT_HAZE_ALPHA := 0.12
const SHAFT_DAY_COLOR := Color(0.86, 0.88, 0.9)
const SHAFT_NIGHT_COLOR := Color(0.45, 0.6, 0.95)

var _shaft_lights: Array = []  # [Light3D, day energy]
var _shaft_mat: ShaderMaterial
var _shaft_haze: Array = []
var _shaft_motes: Array = []
var _mote_mat: StandardMaterial3D

## Ceiling holes: [x, z, radius, ceiling y at that spot]
const SHAFTS := [
	[-51.0, 25.0, 3.0, 6.0],   # entrance yard
	[-4.0, -4.0, 2.4, 10.0],   # camp
	[14.0, -10.0, 2.0, 10.0],  # camp, east end
	[44.0, -12.0, 3.2, 11.0],  # Excavation, west
	[60.0, -8.0, 2.6, 11.0],   # Excavation, east
	[30.0, 32.0, 2.4, 9.0],    # deep chamber
	[48.0, 36.0, 1.8, 9.0],    # deep chamber, east
	[16.0, 18.0, 1.4, 5.0],    # shrine
]


static func px(x: float, y: float) -> Vector3:
	return Vector3((x - 700.0) * 0.1, 0.0, (y - 430.0) * 0.1)


func _ready() -> void:
	var combiner := CSGCombiner3D.new()
	combiner.use_collision = true
	var mat: Material = load(STONE)
	var rock := CSGBox3D.new()
	rock.position = Vector3(ROCK[0], ROCK[1], ROCK[2])
	rock.size = Vector3(ROCK[3], ROCK[4], ROCK[5])
	rock.material = mat
	combiner.add_child(rock)
	for c in CARVES:
		var y0: float = c[5] if c.size() > 5 else 0.0
		var box := CSGBox3D.new()
		box.operation = CSGShape3D.OPERATION_SUBTRACTION
		box.position = Vector3((c[0] + c[2]) * 0.5, y0 + (c[4] - y0) * 0.5, (c[1] + c[3]) * 0.5)
		box.size = Vector3(c[2] - c[0], c[4] - y0, c[3] - c[1])
		box.material = mat
		combiner.add_child(box)
	var wood: Material = load(WOOD)
	for d in DECKS:
		var slab := CSGBox3D.new()
		slab.position = Vector3((d[0] + d[2]) * 0.5, d[4] - 0.2, (d[1] + d[3]) * 0.5)
		slab.size = Vector3(d[2] - d[0], 0.4, d[3] - d[1])
		slab.material = wood
		combiner.add_child(slab)
	# Deep chamber pillars.
	for p in PILLARS:
		var v := px(p[0], p[1])
		var pillar := CSGBox3D.new()
		pillar.position = Vector3(v.x, 4.5, v.z)
		pillar.size = Vector3(2.0, 9.0, 2.0)
		pillar.material = mat
		combiner.add_child(pillar)
	# Holes in the cave ceiling: daylight (cool blue) falls through them.
	for s in SHAFTS:
		var hole := CSGCylinder3D.new()
		hole.operation = CSGShape3D.OPERATION_SUBTRACTION
		hole.radius = s[2] * HOLE_SCALE
		hole.height = 20.0
		hole.sides = 9
		hole.position = Vector3(s[0], s[3] + 9.0, s[1])
		hole.rotation = Vector3(deg_to_rad(randf_range(-4, 4)), 0.0, deg_to_rad(randf_range(-4, 4)))
		hole.material = mat
		combiner.add_child(hole)
	add_child(combiner)

	_roughen(combiner)
	_build_cave_detail(mat)
	_build_shafts()
	# The builders for each area live in their own files (split out 2026-12-04, no visual change).
	# The order here is the build order: it fixes the node order and the sequence of random numbers.
	var camp = CAMP.new(self)
	var dig = DIG.new(self)
	var deep = DEEP.new(self)
	var water = WATER.new(self)
	TIMBERS.new(self).build()
	dig.build_rails()
	camp.build_scaffolds()
	_build_atmosphere()
	water.build_falls()
	camp.build_camp()
	dig.build_dressing()
	_build_props(deep)
	deep.build_cave_assets()
	GulletProps.place(self)
	camp.light_stairs()
	_build_realism()
	water.build_river()
	DAMP.new(self).start()  # mud banks, wet rock, puddles, drips (waits for the rock collision)
	_build_lights()
	camp.build_stairs_and_ladders()
	SHRINE_ALCOVE.new(self).build()


func _box(pos: Vector3, size: Vector3, color: Color, rot_y := 0.0, solid := true, wooden := false) -> Node3D:
	var body: Node3D = StaticBody3D.new() if solid else Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	bm.material = _wood_pick() if wooden else m
	mi.mesh = bm
	body.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
	body.position = pos + Vector3(0, size.y * 0.5, 0)
	body.rotation.y = rot_y
	add_child(body)
	return body


## Crates, carts, bedrolls and the black stone: graybox set dressing.
func _build_props(deep) -> void:
	# Entrance yard: its dressing lives in gullet_yard.gd (Gullet art overhaul, area 2).
	preload("res://game/world/gullet_yard.gd").build(self)
	var crate_kinds := ["crate_large", "crate_small", "crate_open", "barrel_small", "crate_large", "crate_broken"]
	for ci in 6:
		var pp: Array = [[600, 500], [620, 505], [610, 480], [930, 500], [945, 480], [660, 255]][ci]
		_asset("Storage_Containers/" + crate_kinds[ci], px(pp[0], pp[1]), randf() * 3.0, ci != 5)
	for p in [[620, 440], [640, 455], [690, 500]]:
		_asset("Camp_Equipment/bedding_open", px(p[0], p[1]), 0.4)
	# Excavation: an ore cart and the black stone formations (shard crystals).
	deep.shards(px(1090, 380), 0.8, 11)
	deep.shards(px(1340, 420), 0.7, 23)
	# Deep chamber: the exposed black stone in the south wall, and rubble.
	deep.shards(px(1000, 820), 1.6, 5)
	for p in [[830, 720], [900, 780], [1130, 770], [1150, 700], [990, 700]]:
		var c := px(p[0], p[1])
		for k in 7:
			_rock_chunk(c + Vector3(randf_range(-1.2, 1.2), 0.2, randf_range(-1.2, 1.2)), randf_range(0.25, 0.7))


## Daylight (or moonlight) falling through each ceiling hole: a narrow spotlight, a
## faint shaft in the dust, and a weak bounce off the floor beneath it.
func _build_shafts() -> void:
	# Soft haze: the cone fades to nothing at its silhouette edge (no hard cone outline),
	# at the roof hole and toward the floor, so it reads as dusty air, not a solid shape.
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.8, 0.84, 0.9, 1.0);
uniform float amount = 0.06;
uniform float height = 6.0;
varying float vy;
void vertex() { vy = clamp(VERTEX.y / height + 0.5, 0.0, 1.0); }
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	f = f * f * f;
	float fade = smoothstep(0.0, 0.25, vy) * (0.35 + 0.65 * smoothstep(1.0, 0.45, vy));
	ALBEDO = tint.rgb;
	ALPHA = f * fade * amount;
}
"""
	var shaft_mat := ShaderMaterial.new()
	shaft_mat.shader = sh
	_shaft_mat = shaft_mat
	var mote_mat := StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mote_mat.albedo_color = Color(0.9, 0.92, 0.95, 0.5)
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mote_mat = mote_mat
	for s in SHAFTS:
		var top: float = s[3]
		var spot := SpotLight3D.new()
		spot.position = Vector3(s[0], top + 1.5, s[1])
		spot.rotation_degrees = Vector3(-90, 0, 0)
		spot.light_color = SHAFT_DAY_COLOR
		spot.light_energy = SHAFT_ENERGY
		spot.spot_range = top + 6.0
		spot.spot_angle = 24.0
		spot.spot_angle_attenuation = 1.9
		spot.shadow_enabled = true
		add_child(spot)
		_shaft_lights.append([spot, SHAFT_ENERGY])
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = s[2] * HOLE_SCALE * 0.9
		cm.bottom_radius = s[2] * HOLE_SCALE * 2.0
		cm.height = top
		cm.radial_segments = 16
		cone.material_override = shaft_mat.duplicate()
		cone.material_override.set_shader_parameter("height", top)
		_shaft_haze.append(cone.material_override)
		cone.mesh = cm
		cone.position = Vector3(s[0], top * 0.5, s[1])
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cone)
		# Dust motes drifting slowly down through the light.
		var gp := GPUParticles3D.new()
		gp.amount = 36
		gp.lifetime = 9.0
		gp.preprocess = 9.0
		gp.position = Vector3(s[0], top * 0.55, s[1])
		gp.visibility_aabb = AABB(Vector3(-4, -top, -4), Vector3(8, top * 1.2, 8))
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(s[2] * HOLE_SCALE * 1.2, top * 0.45, s[2] * HOLE_SCALE * 1.2)
		pm.direction = Vector3(0.3, -1, 0.1)
		pm.spread = 40.0
		pm.initial_velocity_min = 0.03
		pm.initial_velocity_max = 0.12
		pm.gravity = Vector3.ZERO
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.15
		pm.scale_min = 0.5
		pm.scale_max = 1.3
		gp.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.025, 0.025)
		q.material = mote_mat
		gp.draw_pass_1 = q
		add_child(gp)
		_shaft_motes.append(gp)


## The roof holes follow the sky: bright and blue by day, barely there at night.
func _process(_delta: float) -> void:
	var k := lerpf(1.0, SHAFT_NIGHT, DayNight.night)
	var col := SHAFT_DAY_COLOR.lerp(SHAFT_NIGHT_COLOR, DayNight.night)
	for s: Array in _shaft_lights:
		(s[0] as Light3D).light_energy = float(s[1]) * k
		(s[0] as Light3D).light_color = col
	for m: ShaderMaterial in _shaft_haze:
		m.set_shader_parameter("amount", SHAFT_HAZE_ALPHA * k)
		m.set_shader_parameter("tint", col)
	if _mote_mat:
		_mote_mat.albedo_color.a = 0.5 * clampf(k * 1.5, 0.0, 1.0)


## Used to rough up the walls with jutting boulders, stalagmites and stalactites. The walls are
## roughened by _roughen (and coloured by gullet_rock.gdshader), and this was a worked quarry, not a
## natural cave, so there is nothing to add here any more (the few kept stalactites are in
## _build_realism). Kept so the build order and the call in _ready() stay as they were.
func _build_cave_detail(_mat: Material) -> void:
	pass


# ---- Quarry evidence: rubble fans, puddles (built once the floor mesh exists) ----

var _chunk_meshes: Array[ArrayMesh] = []
var _floor_grid := {}


## A jagged lump: a box with its corners pushed about, flat-shaded faces (QuarryKit.rock_box).
## Size 1, centred, so scale it to taste.
func _angular_mesh(seed_value: int, jag: float, material: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	QuarryKit.rock_box(st, Vector3.ZERO, Vector3.ONE, rng.randf() * TAU, rng, jag)
	st.generate_normals()
	st.set_material(material)
	return st.commit()


## Floor height at (x, z) nearest to y_hint, from the floor triangles; NAN when there is no floor.
func _floor_y_at(x: float, z: float, y_hint: float) -> float:
	if _floor_grid.is_empty():
		var tris := _floor_v.size() / 3
		for t in tris:
			var a := _floor_v[t * 3]
			var b := _floor_v[t * 3 + 1]
			var c := _floor_v[t * 3 + 2]
			var x0 := int(floorf(minf(a.x, minf(b.x, c.x))))
			var x1 := int(floorf(maxf(a.x, maxf(b.x, c.x))))
			var z0 := int(floorf(minf(a.z, minf(b.z, c.z))))
			var z1 := int(floorf(maxf(a.z, maxf(b.z, c.z))))
			for gx in range(x0, x1 + 1):
				for gz in range(z0, z1 + 1):
					var key := Vector2i(gx, gz)
					if not _floor_grid.has(key):
						_floor_grid[key] = PackedInt32Array()
					(_floor_grid[key] as PackedInt32Array).append(t)
	var cell := Vector2i(int(floorf(x)), int(floorf(z)))
	if not _floor_grid.has(cell):
		return NAN
	var best := NAN
	for t: int in (_floor_grid[cell] as PackedInt32Array):
		var a := _floor_v[t * 3]
		var b := _floor_v[t * 3 + 1]
		var c := _floor_v[t * 3 + 2]
		var d := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(d) < 0.000001:
			continue
		var l1 := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d
		var l2 := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d
		var l3 := 1.0 - l1 - l2
		if l1 < 0.0 or l2 < 0.0 or l3 < 0.0:
			continue
		var y := l1 * a.y + l2 * b.y + l3 * c.y
		if absf(y - y_hint) < 1.2 and (is_nan(best) or absf(y - y_hint) < absf(best - y_hint)):
			best = y
	return best


## Where a worked tunnel's floor meets its wall: from the nominal wall step inward until floor is found.
## Returns Vector2(x, z), or (NAN, NAN).
func _wall_foot(c: Array, along: float, side: float) -> Vector2:
	var along_x: bool = (c[2] - c[0]) > (c[3] - c[1])
	var span: float = (c[3] - c[1]) if along_x else (c[2] - c[0])
	var y0: float = c[5] if c.size() > 5 else 0.0
	for i in 24:
		var across := side * (span * 0.5 - 0.1 * i)
		var x: float = c[0] + along if along_x else (c[0] + c[2]) * 0.5 + across
		var z: float = (c[1] + c[3]) * 0.5 + across if along_x else c[1] + along
		if not is_nan(_floor_y_at(x, z, y0)):
			return Vector2(x, z)
	return Vector2(NAN, NAN)


## The old tunnels were worked by hand: heaps of spoil kicked to the wall feet, and wet low spots.
## Every piece is non-solid; nothing here touches the walking collision.
func _quarry_evidence() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	var puddle_mesh := CylinderMesh.new()
	puddle_mesh.top_radius = 1.0
	puddle_mesh.bottom_radius = 1.0
	puddle_mesh.height = 0.01
	puddle_mesh.radial_segments = 14
	puddle_mesh.rings = 1
	puddle_mesh.cap_bottom = false
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.05, 0.07, 0.08, 0.8)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.roughness = 0.05
	pm.metallic_specular = 1.0
	puddle_mesh.material = pm
	for c in CARVES:
		if not _is_worked_tunnel(c):
			continue
		var y0: float = c[5] if c.size() > 5 else 0.0
		var along_x: bool = (c[2] - c[0]) > (c[3] - c[1])
		var length: float = (c[2] - c[0]) if along_x else (c[3] - c[1])
		var span: float = (c[3] - c[1]) if along_x else (c[2] - c[0])
		# Rubble fans at the wall feet.
		for f in 1 + int(length / 12.0):
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var foot := _wall_foot(c, rng.randf_range(1.5, maxf(1.6, length - 1.5)), side)
			if is_nan(foot.x):
				continue
			var inward := Vector2(0.0, -side) if along_x else Vector2(-side, 0.0)
			var tang := Vector2(1.0, 0.0) if along_x else Vector2(0.0, 1.0)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for k in rng.randi_range(6, 10):
				var out := rng.randf_range(0.05, 1.3)
				var p2 := foot + inward * (out + 0.1) + tang * rng.randf_range(-1.0, 1.0) * (1.0 - out * 0.4)
				var fy := _floor_y_at(p2.x, p2.y, y0)
				if is_nan(fy):
					continue
				var s := rng.randf_range(0.14, 0.4) * (1.15 - out * 0.5)
				var sz := Vector3(s * rng.randf_range(0.9, 1.5), s * rng.randf_range(0.55, 0.85), s * rng.randf_range(0.9, 1.4))
				QuarryKit.rock_box(st, Vector3(p2.x, fy + sz.y * 0.25, p2.y), sz, rng.randf() * TAU, rng, 0.38)
			st.generate_normals()
			st.set_material(_chunk())
			var fm := st.commit()
			if fm.get_surface_count() > 0:
				var fmi := MeshInstance3D.new()
				fmi.mesh = fm
				add_child(fmi)
		# A damp low spot: the lowest of a few tries, a flat dark glossy disc (floor bumps bury its rim).
		if rng.randf() < 0.75:
			var best := Vector3(NAN, 9999.0, NAN)
			for k in 8:
				var across := rng.randf_range(-1.0, 1.0) * (span * 0.5 - 0.9)
				var along := rng.randf_range(1.0, length - 1.0)
				var px_: float = c[0] + along if along_x else (c[0] + c[2]) * 0.5 + across
				var pz_: float = (c[1] + c[3]) * 0.5 + across if along_x else c[1] + along
				var fy := _floor_y_at(px_, pz_, y0)
				if not is_nan(fy) and fy < best.y:
					best = Vector3(px_, fy, pz_)
			if not is_nan(best.x):
				var pu := MeshInstance3D.new()
				pu.mesh = puddle_mesh
				pu.position = best + Vector3(0.0, 0.05, 0.0)
				pu.rotation.y = rng.randf() * TAU
				pu.scale = Vector3(rng.randf_range(0.5, 1.0), 1.0, rng.randf_range(0.35, 0.8))
				pu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(pu)


func _build_lights() -> void:
	for l in LIGHTS:
		var v := px(l[0], l[1])
		_hung_lantern(Vector3(v.x, l[3], v.z), l[2])
	var fire := Campfire.new()
	fire.position = px(765, 400)
	fire.light_energy = 4.6
	fire.light_range = 18.0
	fire.wispy_smoke = true
	add_child(fire)


## A miner's lantern hanging on its rope: every lamp light in the dungeon comes from
## something you can see.
func _hung_lantern(at: Vector3, strength: float) -> void:
	_rope_to_ceiling(at)
	_iron_box(at + Vector3(0, 0.18, 0), Vector3(0.24, 0.05, 0.24))
	_iron_box(at - Vector3(0, 0.18, 0), Vector3(0.22, 0.04, 0.22))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.8, 0.45)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.58, 0.2)
	glass.emission_energy_multiplier = 2.2
	var box := BoxMesh.new()
	box.size = Vector3(0.15, 0.28, 0.15)
	box.material = glass
	var pane := MeshInstance3D.new()
	pane.mesh = box
	pane.position = at
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = Color(1.0, 0.64, 0.32)
	# Shadowless, so a tight falloff keeps each one a pool instead of a wash on the rock. The two
	# east camp lanterns sit close to the shrine corridor and get a short range so nothing
	# leaks through the rock into it.
	var near_shrine := at.x > 11.0 and at.z > -1.0 and at.z < 6.0
	light.light_energy = strength * 4.6
	light.omni_range = 7.5 if near_shrine else 10.0
	light.omni_attenuation = 2.0
	add_child(light)
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", strength * 4.9, randf_range(0.25, 0.5))
	tw.tween_property(light, "light_energy", strength * 4.2, randf_range(0.25, 0.5))


## Runs the lantern's rope (not solid) up to whatever is above it. Waits until the cave shell
## and the other builders have their collision, then looks up. Ceiling within 8 m: rope to it.
## Higher or open: an iron arm out from the nearest wall within 3 m, with a short rope. No
## wall near: a slim iron post up from the floor.
func _rope_to_ceiling(at: Vector3) -> void:
	# Wait for the rough rock's collision (it is built a few frames after _ready), then two more frames.
	for i in 90:
		await get_tree().physics_frame
		if i >= 6 and _rough_collision_ready():
			break
	for i in 2:
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	var n0 := get_child_count()
	_rope_build(at)
	# Thin ropes and arms cast no shadows (they would only add work to the campfire's shadow map).
	for i in range(n0, get_child_count()):
		var gi := get_child(i) as GeometryInstance3D
		if gi != null:
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _rope_build(at: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	# Rays are cast in world space; `at` and every result below are Gullet-local (the Gullet sits inside the Tithelands).
	var top := _lray(space, at + Vector3(0, 0.3, 0), Vector3.UP, 9.0)
	if top.is_finite() and top.y - at.y < 8.0:
		var hit_y: float = top.y + 0.05
		_timber_between(at + Vector3(0, 0.2, 0), Vector3(at.x, hit_y, at.z), 0.025)
		_iron_box(Vector3(at.x, hit_y - 0.04, at.z), Vector3(0.12, 0.08, 0.12))
		return
	var best := Vector3.INF
	var best_d := 3.01
	var arm_y := at.y + 0.9
	var arm_end := Vector3(at.x, arm_y, at.z)
	for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var w := _lray(space, arm_end, d, 3.0)
		if w.is_finite():
			var dist: float = w.distance_to(arm_end)
			if dist < best_d:
				best_d = dist
				best = w
	if best.is_finite():
		_timber_between(Vector3(best.x, arm_y, best.z), arm_end, 0.05)
		_iron_box(Vector3(best.x, arm_y, best.z), Vector3(0.14, 0.14, 0.14))
		_timber_between(at + Vector3(0, 0.2, 0), arm_end, 0.025)
		return
	var fl := _lray(space, at, Vector3.DOWN, 8.0)
	var fy: float = fl.y if fl.is_finite() else 0.0
	_timber_between(Vector3(at.x, fy, at.z), arm_end, 0.05)
	_timber_between(at + Vector3(0, 0.2, 0), arm_end, 0.025)


## A ray from a Gullet-local point in a Gullet-local direction; the hit in Gullet-local space, or Vector3.INF.
func _lray(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, length: float) -> Vector3:
	var h := _ray(space, to_global(from), global_transform.basis * dir, length)
	if h.has("position"):
		return to_local(h["position"] as Vector3)
	return Vector3.INF


func _rough_collision_ready() -> bool:
	for c in get_children():
		if c is StaticBody3D and c.get_child_count() > 0:
			var cs := c.get_child(0) as CollisionShape3D
			if cs != null and cs.shape is ConcavePolygonShape3D:
				return true
	return false


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, length: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * length)
	return space.intersect_ray(q)


# ---- Rough cave surface -------------------------------------------------------
# The carved rock is made of big flat boxes. After it is built, its stone faces are
# chopped into small triangles and pushed (toward the inside of the room only) by
# noise, so walls, ceilings and floors become lumpy and jagged. The pushed mesh is
# also the walkable collision. The flat rock stays behind it, so there are no holes.

const ROUGH_EDGE := 1.2

var _noise_a := FastNoiseLite.new()
var _noise_b := FastNoiseLite.new()
var _noise_l := FastNoiseLite.new()

func _rough_at(p: Vector3) -> float:
	# Three scales: wide flowing hollows and swells, medium fractured ridges, small grit.
	var big := _noise_l.get_noise_3dv(p)
	var ridge := 1.0 - absf(_noise_a.get_noise_3dv(p))
	ridge = ridge * ridge * 1.4 - 0.5
	var grit := _noise_b.get_noise_3dv(p)
	return clampf(0.75 * big + 0.45 * ridge + 0.2 * grit, -1.0, 1.0)


func _roughen(combiner: CSGCombiner3D) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var baked: ArrayMesh = combiner.bake_static_mesh()
	if baked == null or baked.get_surface_count() == 0:
		return
	_noise_a.seed = 7
	_noise_a.frequency = 0.26
	_noise_l.seed = 3
	_noise_l.frequency = 0.085
	_noise_b.seed = 19
	_noise_b.frequency = 0.9
	var wood_mesh := ArrayMesh.new()
	var rock_verts := PackedVector3Array()
	var rock_norms := PackedVector3Array()
	var collide := PackedVector3Array()
	var back_v := PackedVector3Array()
	var back_n := PackedVector3Array()
	var cut_v := PackedVector3Array()
	var cut_n := PackedVector3Array()
	var cut_amp := PackedFloat32Array()
	var cut_sign := PackedFloat32Array()
	for s in baked.get_surface_count():
		var arr := baked.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx = arr[Mesh.ARRAY_INDEX]
		var m := baked.surface_get_material(s)
		var is_stone := m != null and m.resource_path == STONE
		if not is_stone:
			wood_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			wood_mesh.surface_set_material(wood_mesh.get_surface_count() - 1, m)
		var count: int = idx.size() if idx != null and idx.size() > 0 else vs.size()
		var i := 0
		while i + 2 < count:
			var ia: int = idx[i] if idx != null and idx.size() > 0 else i
			var ib: int = idx[i + 1] if idx != null and idx.size() > 0 else i + 1
			var ic: int = idx[i + 2] if idx != null and idx.size() > 0 else i + 2
			i += 3
			var a := vs[ia]
			var b := vs[ib]
			var c := vs[ic]
			if not is_stone:
				collide.append_array(PackedVector3Array([a, b, c]))
				continue
			if _on_outer_shell(a, b, c):
				continue
			if _is_descent_cap(a, b, c):
				continue
			var n := ns[ia]
			var sign_ := 1.0 if (b - a).cross(c - a).dot(n) >= 0.0 else -1.0
			if not (_in_pillar(a) and _in_pillar(b) and _in_pillar(c)):
				back_v.append_array(PackedVector3Array([a, b, c]))
				back_n.append_array(PackedVector3Array([ns[ia], ns[ib], ns[ic]]))
			var amp := 0.34 if n.y > 0.7 else 2.3
			cut_v.append_array(PackedVector3Array([a, b, c]))
			cut_n.append(n)
			cut_amp.append(amp)
			cut_sign.append(sign_)
	_conform_split(cut_v, cut_n, cut_amp, cut_sign, rock_verts, rock_norms)
	var raw_v := rock_verts
	var raw_n := rock_norms
	rock_verts = PackedVector3Array()
	rock_norms = PackedVector3Array()
	_finish_rough(raw_v, raw_n, rock_verts, rock_norms, collide)
	if rock_verts.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = rock_verts
	arrays[Mesh.ARRAY_NORMAL] = rock_norms
	arrays[Mesh.ARRAY_COLOR] = _tint_colors(rock_verts, false)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _rock_material())
	if not _floor_v.is_empty():
		var farr := []
		farr.resize(Mesh.ARRAY_MAX)
		farr[Mesh.ARRAY_VERTEX] = _floor_v
		farr[Mesh.ARRAY_NORMAL] = _floor_n
		farr[Mesh.ARRAY_COLOR] = _tint_colors(_floor_v, true)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, farr)
		mesh.surface_set_material(1, _floor_material())
		_scatter_pebbles()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	_build_backing(back_v, back_n)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(collide)
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	combiner.use_collision = false
	combiner.visible = false
	if wood_mesh.get_surface_count() > 0:
		var wmi := MeshInstance3D.new()
		wmi.mesh = wood_mesh
		add_child(wmi)


func _in_pillar(p: Vector3) -> bool:
	for pl in PILLARS:
		var v := px(pl[0], pl[1])
		if absf(p.x - v.x) < 1.05 and absf(p.z - v.z) < 1.05 and p.y < 9.05:
			return true
	return false


## The flat rock, pushed 1.5 m back behind the carved surface (floors 0.5 m down), so any
## crack between displaced triangles at corners and wall/floor seams shows rock, not void.
func _build_backing(bv: PackedVector3Array, bn: PackedVector3Array) -> void:
	var sums := {}
	for i in bv.size():
		var k := _vkey(bv[i])
		sums[k] = sums.get(k, Vector3.ZERO) + bn[i]
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	for i in bv.size():
		var nn: Vector3 = (sums[_vkey(bv[i])] as Vector3).normalized()
		var off := 0.5 if nn.y > 0.75 else 1.5
		ov.append(bv[i] - nn * off)
		on.append(bn[i])
	if ov.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = ov
	arrays[Mesh.ARRAY_NORMAL] = on
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var fill := StandardMaterial3D.new()
	fill.albedo_color = Color(0.05, 0.038, 0.028)  # unlit: it only closes the cracks
	fill.roughness = 1.0
	mesh.surface_set_material(0, fill)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _on_outer_shell(a: Vector3, b: Vector3, c: Vector3) -> bool:
	for axis in 3:
		var lim: float = [ROCK[3] * 0.5, ROCK[1] + ROCK[4] * 0.5, ROCK[5] * 0.5][axis]
		var lo: float = [-ROCK[3] * 0.5, ROCK[1] - ROCK[4] * 0.5, -ROCK[5] * 0.5][axis]
		if (absf(a[axis] - lim) < 0.01 and absf(b[axis] - lim) < 0.01 and absf(c[axis] - lim) < 0.01) \
				or (absf(a[axis] - lo) < 0.01 and absf(b[axis] - lo) < 0.01 and absf(c[axis] - lo) < 0.01):
			return true
	return false


func _push(p: Vector3, n: Vector3, amp: float) -> Vector3:
	var v := _rough_at(p)
	if absf(n.y) > 0.8 and amp < 0.5:
		return p + n * (amp * (v * 0.6 if v > 0.0 else v * 0.2))
	var d := amp * (v * 0.4 if v > 0.0 else v * 0.65)
	if amp > 1.0 and absf(n.y) < 0.5:
		# Rock strata: each layer swells out slowly and drops back sharply, so walls
		# grow shelves and undercut lips like weathered sedimentary rock.
		var t := p.y * 0.55 + _noise_l.get_noise_3dv(p * 1.3) * 1.9
		var f := t - floorf(t)
		var prof := pow(f / 0.78, 1.6) if f < 0.78 else 1.0 - (f - 0.78) / 0.22
		d += (prof - 0.35) * 0.5 * clampf(p.y / 1.2, 0.0, 1.0)
	return p + n * d


func _subdivide(a: Vector3, b: Vector3, c: Vector3, n: Vector3, sign_: float, amp: float,
		out_v: PackedVector3Array, out_n: PackedVector3Array, collide: PackedVector3Array, depth: int) -> void:
	var longest := maxf(a.distance_squared_to(b), maxf(b.distance_squared_to(c), c.distance_squared_to(a)))
	if longest > ROUGH_EDGE * ROUGH_EDGE and depth < 7:
		var ab := (a + b) * 0.5
		var bc := (b + c) * 0.5
		var ca := (c + a) * 0.5
		_subdivide(a, ab, ca, n, sign_, amp, out_v, out_n, collide, depth + 1)
		_subdivide(ab, b, bc, n, sign_, amp, out_v, out_n, collide, depth + 1)
		_subdivide(ca, bc, c, n, sign_, amp, out_v, out_n, collide, depth + 1)
		_subdivide(ab, bc, ca, n, sign_, amp, out_v, out_n, collide, depth + 1)
		return
	out_v.append(a)
	out_v.append(b)
	out_v.append(c)
	out_n.append(n)
	out_n.append(n)
	out_n.append(n)
	_raw_amp.append(amp)
	_raw_sign.append(sign_)


var _raw_amp := PackedFloat32Array()
var _raw_sign := PackedFloat32Array()


func _vkey(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 50.0), roundi(p.y * 50.0), roundi(p.z * 50.0))


## Second pass: vertices at the same spot move together (along the average of the
## faces that meet there), so corners between walls stay joined.
func _finish_rough(raw_v: PackedVector3Array, raw_n: PackedVector3Array, out_v: PackedVector3Array,
		out_n: PackedVector3Array, collide: PackedVector3Array) -> void:
	var sums := {}
	var amps := {}
	for i in raw_v.size():
		var k := _vkey(raw_v[i])
		sums[k] = sums.get(k, Vector3.ZERO) + raw_n[i]
		amps[k] = maxf(amps.get(k, 0.0), _raw_amp[i / 3])
	var moved := {}
	for i in raw_v.size():
		var k := _vkey(raw_v[i])
		if not moved.has(k):
			var nn: Vector3 = (sums[k] as Vector3).normalized()
			moved[k] = _push(raw_v[i], nn, amps[k])
	var smooth := {}
	var tri_n := PackedVector3Array()
	for t in raw_v.size() / 3:
		var pa: Vector3 = moved[_vkey(raw_v[t * 3])]
		var pb: Vector3 = moved[_vkey(raw_v[t * 3 + 1])]
		var pc: Vector3 = moved[_vkey(raw_v[t * 3 + 2])]
		var fn := (pb - pa).cross(pc - pa) * _raw_sign[t]
		tri_n.append(fn)
		for j in 3:
			var k := _vkey(raw_v[t * 3 + j])
			smooth[k] = smooth.get(k, Vector3.ZERO) + fn
	for t in raw_v.size() / 3:
		for j in 3:
			var k := _vkey(raw_v[t * 3 + j])
			var p: Vector3 = moved[k]
			var sn: Vector3 = (smooth[k] as Vector3).normalized()
			if raw_n[t * 3].y > 0.7:
				_floor_v.append(p)
				_floor_n.append(sn)
			else:
				out_v.append(p)
				out_n.append(sn)
			collide.append(p)


# ---- Timber, scaffolding and set dressing --------------------------------------
# Every timber piece is a long box lying along its length, so the wood grain always
# runs the long way: up and down on posts, along the span on beams and boards.

var _wood_variants: Array[StandardMaterial3D] = []
var _rope_mat: StandardMaterial3D
var _iron_mat: StandardMaterial3D
var _chunk_mat: Material


func _wood_pick() -> StandardMaterial3D:
	if _wood_variants.is_empty():
		var base := load(WOOD) as StandardMaterial3D
		for tint in [Color(1.15, 0.95, 0.78), Color(0.95, 0.8, 0.66), Color(1.3, 1.05, 0.85),
				Color(0.8, 0.7, 0.6), Color(1.05, 0.9, 0.8)]:
			var m := base.duplicate() as StandardMaterial3D
			m.albedo_color = tint
			m.uv1_scale = Vector3(0.9, 0.9, 0.9)
			_wood_variants.append(m)
	return _wood_variants[randi() % _wood_variants.size()]


func _iron() -> StandardMaterial3D:
	if _iron_mat == null:
		_iron_mat = StandardMaterial3D.new()
		_iron_mat.albedo_color = Color(0.12, 0.11, 0.1)
		_iron_mat.metallic = 0.7
		_iron_mat.roughness = 0.55
	return _iron_mat


func _rope() -> StandardMaterial3D:
	if _rope_mat == null:
		_rope_mat = StandardMaterial3D.new()
		_rope_mat.albedo_color = Color(0.4, 0.31, 0.19)
		_rope_mat.roughness = 1.0
	return _rope_mat


func _chunk() -> Material:
	if _chunk_mat == null:
		_chunk_mat = _rock_material(true)
	return _chunk_mat


## axis: 0 = runs along x, 1 = runs up, 2 = runs along z. length is along that axis.
func _timber(pos: Vector3, length: float, t1: float, t2: float, axis: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(length, t1, t2)
	bm.material = _wood_pick()
	mi.mesh = bm
	if axis == 1:
		mi.rotation_degrees.z = 90.0
	elif axis == 2:
		mi.rotation_degrees.y = 90.0
	mi.position = pos
	add_child(mi)
	return mi


func _timber_between(a: Vector3, b: Vector3, t: float) -> void:
	var dir := b - a
	var mi := _timber((a + b) * 0.5, dir.length(), t, t, 0)
	mi.basis = Basis(Quaternion(Vector3.RIGHT, dir.normalized()))


func _rope_ring(pos: Vector3, radius: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.1
	cm.radial_segments = 8
	cm.material = _rope()
	mi.mesh = cm
	mi.position = pos
	add_child(mi)


func _iron_box(pos: Vector3, size: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _iron()
	mi.mesh = bm
	mi.position = pos
	add_child(mi)


## A wall torch: iron bracket, wrapped head, small flame and a flickering light.
func _torch(pos: Vector3, energy := 4.0) -> void:
	_iron_box(pos - Vector3(0, 0.35, 0), Vector3(0.05, 0.55, 0.05))
	var head := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.08
	hm.bottom_radius = 0.05
	hm.height = 0.26
	hm.radial_segments = 8
	hm.material = _rope()
	head.mesh = hm
	head.position = pos
	add_child(head)
	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.07
	fm.height = 0.3
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.75, 0.35)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.55, 0.15)
	fmat.emission_energy_multiplier = 2.5
	fm.material = fmat
	flame.mesh = fm
	flame.position = pos + Vector3(0, 0.24, 0)
	add_child(flame)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 0.3, 0)
	light.light_color = Color(1.0, 0.74, 0.5)
	light.light_energy = energy
	light.omni_range = 7.0
	light.omni_attenuation = 2.6
	add_child(light)
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", energy * 1.2, randf_range(0.1, 0.22))
	tw.tween_property(light, "light_energy", energy * 0.8, randf_range(0.1, 0.22))


## Quarry rubble: an angular broken lump (not a squashed sphere). Non-solid, as it always was.
## Draws the same six random numbers as before so later random placements do not shift.
func _rock_chunk(pos: Vector3, size: float) -> void:
	if _chunk_meshes.is_empty():
		for i in 5:
			_chunk_meshes.append(_angular_mesh(311 + i * 17, 0.4, _chunk()))
	var mi := MeshInstance3D.new()
	mi.mesh = _chunk_meshes[int(absf(pos.x * 7.0 + pos.z * 13.0) * 10.0) % _chunk_meshes.size()]
	mi.scale = Vector3(size * randf_range(0.8, 1.5), size * randf_range(0.8, 1.3), size * randf_range(0.8, 1.4))
	mi.rotation = Vector3(randf() * 0.5, randf() * TAU, randf() * 0.5)
	mi.position = pos - Vector3(0.0, size * 0.22, 0.0)
	add_child(mi)


var _floor_v := PackedVector3Array()
var _floor_n := PackedVector3Array()


## Pebbly gravel for the cave floor (ambientCG Rocks011).
func _floor_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/cave_floor.gdshader")
	m.set_shader_parameter("scree_c", load("res://assets/textures_painted/scree/color.png"))
	m.set_shader_parameter("scree_n", load("res://assets/textures_painted/scree/normal.png"))
	m.set_shader_parameter("scree_r", load("res://assets/textures_painted/scree/rough.png"))
	m.set_shader_parameter("dirt_c", load("res://assets/textures_painted/dirt_dark/color.png"))
	m.set_shader_parameter("dirt_n", load("res://assets/textures_painted/dirt_dark/normal.png"))
	m.set_shader_parameter("dirt_r", load("res://assets/textures_painted/dirt_dark/rough.png"))
	m.set_shader_parameter("mud_c", load("res://assets/textures_painted/mud/color.png"))
	var pn := FastNoiseLite.new()
	pn.frequency = 0.04
	pn.fractal_octaves = 4
	pn.seed = 17
	var pt := NoiseTexture2D.new()
	pt.noise = pn
	pt.seamless = true
	pt.width = 512
	pt.height = 512
	m.set_shader_parameter("patch_tex", pt)
	return m


## Scatter pebbles, flakes and small stones over the floor so the ground has real clutter.
func _scatter_pebbles() -> void:
	if _floor_v.size() < 3:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var tris := _floor_v.size() / 3
	var areas := PackedFloat32Array()
	var total := 0.0
	for t in tris:
		var a := _floor_v[t * 3]
		var ar := ((_floor_v[t * 3 + 1] - a).cross(_floor_v[t * 3 + 2] - a)).length() * 0.5
		total += ar
		areas.append(total)
	var count := clampi(int(total * 1.6), 500, 9000)
	var mat := _rock_material(true)
	# Angular chips and flakes of broken rock, not smooth pebbles.
	var sm := _angular_mesh(2024, 0.55, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sm
	mm.instance_count = count
	for i in count:
		var r := rng.randf() * total
		var lo := 0
		var hi := tris - 1
		while lo < hi:
			var mid := (lo + hi) / 2
			if areas[mid] < r:
				lo = mid + 1
			else:
				hi = mid
		var a := _floor_v[lo * 3]
		var b := _floor_v[lo * 3 + 1]
		var c := _floor_v[lo * 3 + 2]
		var u := rng.randf()
		var v := rng.randf()
		if u + v > 1.0:
			u = 1.0 - u
			v = 1.0 - v
		var p := a + (b - a) * u + (c - a) * v
		# Mostly tiny grit, a few fist-sized stones.
		var s := rng.randf_range(0.03, 0.09)
		if rng.randf() < 0.07:
			s = rng.randf_range(0.12, 0.28)
		var bs := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
		bs = bs.scaled(Vector3(s * rng.randf_range(0.8, 1.5), s * rng.randf_range(0.7, 1.2), s * rng.randf_range(0.8, 1.3)))
		mm.set_instance_transform(i, Transform3D(bs, p - Vector3(0, s * 0.18, 0)))
		var g := rng.randf_range(0.55, 1.0)
		mm.set_instance_color(i, Color(g, g * 0.97, g * 0.93))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_quarry_evidence()


# ---- Atmosphere: ground fog, hazy light shafts, waterfalls ---------------------

func _fog_volume(shape: int, pos: Vector3, size: Vector3, albedo: Color, density: float, emission := Color.BLACK) -> void:
	var fv := FogVolume.new()
	fv.shape = shape
	fv.size = size
	fv.position = pos
	var fm := FogMaterial.new()
	fm.albedo = albedo
	fm.density = density
	fm.emission = emission
	fm.height_falloff = 0.0
	fv.material = fm
	add_child(fv)


## Low cool mist over the floors of the big rooms and a soft haze inside every light shaft.
func _build_atmosphere() -> void:
	for c in CARVES:
		var w: float = c[2] - c[0]
		var d: float = c[3] - c[1]
		if minf(w, d) < 8.0:
			continue
		_fog_volume(RenderingServer.FOG_VOLUME_SHAPE_BOX, Vector3((c[0] + c[2]) * 0.5, 1.0, (c[1] + c[3]) * 0.5),
				Vector3(w, 2.0, d), Color(0.62, 0.64, 0.68), 0.012)
	for s in SHAFTS:
		_fog_volume(RenderingServer.FOG_VOLUME_SHAPE_CYLINDER, Vector3(s[0], s[3] * 0.5, s[1]),
				Vector3(s[2] * 2.4, s[3], s[2] * 2.4), Color(0.78, 0.8, 0.84), 0.03)


# ---- The bandit camp: a lived-in layout ----------------------------------------

func _mesh_at(mesh: Mesh, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	add_child(mi)
	return mi



const HIDEOUT := "res://assets/hideout/"


## Instance a baked hideout asset (e.g. "Camp_Equipment/tent_small"). Props are walk-through
## unless solid, so they can never trap a player or block an enemy.
func _asset(path: String, pos: Vector3, rot_y := 0.0, solid := false, scl := 1.0) -> Node3D:
	var ps := load(HIDEOUT + path + ".scn") as PackedScene
	if ps == null:
		push_warning("Gullet: missing asset " + path)
		return null
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scl
	if not solid:
		var col := n.get_node_or_null("Collision")
		if col:
			col.queue_free()
	add_child(n)
	return n


# ---- Crack-free subdivision ------------------------------------------------------
# Every triangle edge is first made to include each vertex that lies on it (the baked CSG
# leaves T-junctions), then every segment is cut at fixed spots computed from its two ends,
# so two faces meeting along a seam always share identical points. Interiors are filled
# with a jittered lattice and a Delaunay triangulation. Displacement is a function of
# position only, so shared points move together and no cracks can open.

func _vkey_lt(a: Vector3i, b: Vector3i) -> bool:
	if a.x != b.x:
		return a.x < b.x
	if a.y != b.y:
		return a.y < b.y
	return a.z < b.z


func _edge_points(p0: Vector3, p1: Vector3, grid: Dictionary, cell: float, cache: Dictionary) -> PackedVector3Array:
	var k0 := _vkey(p0)
	var k1 := _vkey(p1)
	var flip := _vkey_lt(k1, k0)
	var lo := p1 if flip else p0
	var hi := p0 if flip else p1
	var ck := [mini(k0.x, k1.x) * 1000003 + k0.y + k1.y, k0 if not flip else k1, k1 if not flip else k0]
	var res: PackedVector3Array
	if cache.has(ck):
		res = cache[ck]
	else:
		var lo_c := Vector3i(floori((minf(lo.x, hi.x) - 0.02) / cell), floori((minf(lo.y, hi.y) - 0.02) / cell), floori((minf(lo.z, hi.z) - 0.02) / cell))
		var hi_c := Vector3i(floori((maxf(lo.x, hi.x) + 0.02) / cell), floori((maxf(lo.y, hi.y) + 0.02) / cell), floori((maxf(lo.z, hi.z) + 0.02) / cell))
		var found: Array = []
		var klo := _vkey(lo)
		var khi := _vkey(hi)
		var dir := hi - lo
		var len2 := dir.length_squared()
		for cx in range(lo_c.x, hi_c.x + 1):
			for cy in range(lo_c.y, hi_c.y + 1):
				for cz in range(lo_c.z, hi_c.z + 1):
					var bucket = grid.get(Vector3i(cx, cy, cz))
					if bucket == null:
						continue
					for q in bucket:
						var kq := _vkey(q)
						if kq == klo or kq == khi:
							continue
						var tt: float = (q - lo).dot(dir) / len2
						if tt <= 0.0 or tt >= 1.0:
							continue
						if (lo + dir * tt).distance_to(q) < 0.02:
							found.append([tt, q])
		found.sort_custom(func(x, y): return x[0] < y[0])
		var chain := PackedVector3Array([lo])
		for f in found:
			chain.append(f[1])
		chain.append(hi)
		res = PackedVector3Array([lo])
		for j in chain.size() - 1:
			var q0 := chain[j]
			var q1 := chain[j + 1]
			var k := maxi(1, ceili(q0.distance_to(q1) / ROUGH_EDGE))
			for s in range(1, k):
				res.append(q0.lerp(q1, float(s) / k))
			res.append(q1)
		cache[ck] = res
	if flip:
		var r := PackedVector3Array()
		for j in range(res.size() - 1, -1, -1):
			r.append(res[j])
		return r
	return res


func _conform_split(tv: PackedVector3Array, tn: PackedVector3Array, tamp: PackedFloat32Array,
		tsign: PackedFloat32Array, out_v: PackedVector3Array, out_n: PackedVector3Array) -> void:
	var cell := 4.0
	var grid := {}
	var seen := {}
	for p in tv:
		var k := _vkey(p)
		if seen.has(k):
			continue
		seen[k] = true
		var c := Vector3i(floori(p.x / cell), floori(p.y / cell), floori(p.z / cell))
		if not grid.has(c):
			grid[c] = []
		grid[c].append(p)
	var cache := {}
	var bad := 0
	var s := ROUGH_EDGE
	for t in tv.size() / 3:
		var corners := [tv[t * 3], tv[t * 3 + 1], tv[t * 3 + 2]]
		var n: Vector3 = tn[t]
		var sg: float = tsign[t]
		var orig_area: float = ((corners[1] - corners[0]).cross(corners[2] - corners[0])).length() * 0.5
		if orig_area < 1e-6:
			continue
		var loop := PackedVector3Array()
		for e in 3:
			var pts := _edge_points(corners[e], corners[(e + 1) % 3], grid, cell, cache)
			for j in pts.size() - 1:
				loop.append(pts[j])
		var d := 0
		if absf(n.y) >= absf(n.x) and absf(n.y) >= absf(n.z):
			d = 1
		elif absf(n.z) >= absf(n.x):
			d = 2
		var ua := (d + 1) % 3
		var va := (d + 2) % 3
		var pts3 := PackedVector3Array(loop)
		var pts2 := PackedVector2Array()
		for p in loop:
			pts2.append(Vector2(p[ua], p[va]))
		var tri2 := PackedVector2Array([Vector2(corners[0][ua], corners[0][va]), Vector2(corners[1][ua], corners[1][va]), Vector2(corners[2][ua], corners[2][va])])
		var minp := Vector2(minf(tri2[0].x, minf(tri2[1].x, tri2[2].x)), minf(tri2[0].y, minf(tri2[1].y, tri2[2].y)))
		var maxp := Vector2(maxf(tri2[0].x, maxf(tri2[1].x, tri2[2].x)), maxf(tri2[0].y, maxf(tri2[1].y, tri2[2].y)))
		if orig_area > s * s * 0.8:
			for i in range(floori(minp.x / s), ceili(maxp.x / s) + 1):
				for j in range(floori(minp.y / s), ceili(maxp.y / s) + 1):
					var h1 := fmod(absf(sin(i * 12.9898 + j * 78.233) * 43758.5453), 1.0)
					var h2 := fmod(absf(sin(i * 39.346 + j * 11.135) * 24634.6345), 1.0)
					var q := Vector2((i + 0.5 + (h1 - 0.5) * 0.5) * s, (j + 0.5 + (h2 - 0.5) * 0.5) * s)
					if not Geometry2D.is_point_in_polygon(q, tri2):
						continue
					var near := false
					for e in 3:
						var cp := Geometry2D.get_closest_point_to_segment(q, tri2[e], tri2[(e + 1) % 3])
						if cp.distance_to(q) < s * 0.45:
							near = true
							break
					if near:
						continue
					var p3 := corners[0] as Vector3
					var du := q.x - p3[ua]
					var dv := q.y - p3[va]
					var pd: float = p3[d] - (n[ua] * du + n[va] * dv) / n[d]
					var v3 := Vector3.ZERO
					v3[ua] = q.x
					v3[va] = q.y
					v3[d] = pd
					pts2.append(q)
					pts3.append(v3)
		var idx := Geometry2D.triangulate_delaunay(pts2)
		var area_sum := 0.0
		var made := PackedVector3Array()
		for i in range(0, idx.size(), 3):
			var pa := pts3[idx[i]]
			var pb := pts3[idx[i + 1]]
			var pc := pts3[idx[i + 2]]
			var cr := (pb - pa).cross(pc - pa)
			var ar := cr.length() * 0.5
			if ar < 1e-7:
				continue
			area_sum += ar
			if cr.dot(n) * sg < 0.0:
				var tmp := pb
				pb = pc
				pc = tmp
			made.append(pa)
			made.append(pb)
			made.append(pc)
		if absf(area_sum - orig_area) > orig_area * 0.08 + 0.01:
			bad += 1
			made = PackedVector3Array([corners[0], corners[1], corners[2]])
		for i in made.size() / 3:
			out_v.append(made[i * 3])
			out_v.append(made[i * 3 + 1])
			out_v.append(made[i * 3 + 2])
			out_n.append(n)
			out_n.append(n)
			out_n.append(n)
			_raw_amp.append(tamp[t])
			_raw_sign.append(sg)
	print("Gullet rock: %d triangles, %d fell back" % [out_v.size() / 3, bad])


# ---- Realism: weathering tints, stalactites, puddles, dust ---------------------

var _tint_noise := FastNoiseLite.new()


## The cut rock: a grey-buff limestone shader (game/world/shaders/gullet_rock.gdshader) that reads
## the per-vertex masks made in _tint_colors. Warm light comes from the torches, not the albedo.
func _rock_material(plain: bool = false) -> Material:
	var m := ShaderMaterial.new()
	m.set_shader_parameter("plain", plain)
	m.shader = load("res://game/world/shaders/gullet_rock.gdshader")
	m.set_shader_parameter("rock_c", load("res://assets/textures_painted/cave_rock/color.png"))
	m.set_shader_parameter("rock_n", load("res://assets/textures_painted/cave_rock/normal.png"))
	return m


## The narrow tunnels the quarrymen timbered (same test as gullet_timbers.gd): the pick-mark zones.
func _is_worked_tunnel(c: Array) -> bool:
	var y0: float = c[5] if c.size() > 5 else 0.0
	return minf(c[2] - c[0], c[3] - c[1]) < 8.0 and c[4] - y0 <= 4.6


## Per-vertex masks for the rock shader. Walls: r = damp (low on the wall, and in wet patches),
## b = pick marks (inside the timbered tunnels, in patches), a = seeps (strong in the tunnels).
## The floor keeps its own colour: large soft patches of dirt and wet ground.
func _tint_colors(verts: PackedVector3Array, is_floor: bool) -> PackedColorArray:
	_tint_noise.seed = 41
	_tint_noise.frequency = 0.07
	var out := PackedColorArray()
	out.resize(verts.size())
	var worked: Array = []
	for c in CARVES:
		if _is_worked_tunnel(c):
			worked.append(c)
	for i in verts.size():
		var p := verts[i]
		var n := _tint_noise.get_noise_3dv(p * (1.0 if is_floor else 0.8))
		var c: Color
		if is_floor:
			var v := 0.82 + 0.3 * n
			var wet := clampf((-n - 0.15) * 2.5, 0.0, 1.0)
			v *= 1.0 - 0.38 * wet
			c = Color(v, v * 0.97, v * (0.93 + 0.05 * wet))
		else:
			var in_tunnel := 0.0
			for w in worked:
				if p.x > w[0] - 1.0 and p.x < w[2] + 1.0 and p.z > w[1] - 1.0 and p.z < w[3] + 1.0:
					in_tunnel = 1.0
					break
			var damp := clampf(1.0 - p.y / 1.5, 0.0, 1.0) * clampf(0.55 + 0.9 * n, 0.2, 1.0)
			damp = maxf(damp, clampf((n - 0.12) * 3.0, 0.0, 0.7) * clampf(1.0 - p.y / 3.2, 0.0, 1.0))
			var pick := in_tunnel * clampf((_tint_noise.get_noise_3dv(p * 4.5 + Vector3(9, 4, 2)) + 0.35) * 2.5, 0.0, 1.0)
			c = Color(damp, 0.0, pick, 0.3 + 0.7 * in_tunnel)
		out[i] = c
	return out


func _dust(pos: Vector3, extents: Vector3, amount: int) -> void:
	var gp := GPUParticles3D.new()
	gp.amount = amount
	gp.lifetime = 9.0
	gp.preprocess = 9.0
	gp.position = pos
	gp.visibility_aabb = AABB(-extents - Vector3.ONE, extents * 2.0 + Vector3.ONE * 2.0)
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.gravity = Vector3(0.0, -0.01, 0.0)
	pm.direction = Vector3(0.3, -0.2, 0.1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.14
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.25
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.022)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.8, 0.88, 1.0, 0.14)
	mat.albedo_texture = _soft_dot()
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = mat
	gp.draw_pass_1 = q
	add_child(gp)


func _build_realism() -> void:
	# This was a quarry, not a natural cave: no dripstone in the worked rooms. Three small ones stay
	# in the deep chamber, the one natural fissure. The random draw is kept so later placements
	# (which share the global generator) land where they always did.
	for s in [[-8.0, 9.9, -12.0], [8.0, 9.9, -14.0], [20.0, 9.9, 4.0], [-9.0, 9.9, 3.0], [40.0, 10.9, -4.0], [55.0, 10.9, -14.0],
			[64.0, 10.9, -2.0], [12.0, 8.9, 28.0], [22.0, 8.9, 37.0], [42.0, 8.9, 29.0], [55.0, 8.9, 38.0], [-55.0, 5.9, 19.0], [-47.0, 5.9, 31.0]]:
		var yaw := randf() * TAU
		if s[2] > 25.0 and s[0] > 10.0 and s[0] < 56.0 and s[0] != 22.0:
			_asset("Cave_Geometry/stalactites", Vector3(s[0], s[1], s[2]), yaw, false, 0.55)
	# A few damp puddles.
	for p in [[-48.0, 20.0], [-33.0, 22.0], [12.0, -9.0], [26.0, 2.0], [45.0, -12.0], [20.0, 30.0], [50.0, 37.0]]:
		_asset("Cave_Geometry/water_pool", Vector3(p[0], 0.0, p[1]), randf() * TAU, false, 0.8)
	# Dust drifting in every shaft of daylight.
	for sh in SHAFTS:
		_dust(Vector3(sh[0], sh[3] * 0.5, sh[1]), Vector3(sh[2] * 0.8, sh[3] * 0.5, sh[2] * 0.8), 90)


## Soft round sprite so particles are blobs, not squares.
func _soft_dot() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	t.gradient = Gradient.new()
	t.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	return t


## The west end of the doorway the quarry descent comes through is left open: the tunnel
## (quarry_descent.gd) carries on from there, so its end wall must not be drawn or collide.
func _is_descent_cap(a: Vector3, b: Vector3, c: Vector3) -> bool:
	var cap: Array = CARVES[CARVES.size() - 1]
	for v in [a, b, c]:
		if absf(v.x - cap[0]) > 0.02 or v.z < cap[1] - 0.02 or v.z > cap[3] + 0.02 or v.y < -0.1 or v.y > cap[4] + 0.1:
			return false
	return true
