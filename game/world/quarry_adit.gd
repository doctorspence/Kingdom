extends Node3D
## The Gullet's way in, in the quarry's lowest face: the tunnel's first 9 m, its oak shoring, the plank way, one lantern and all
## the collision that decides where you can walk. What you see from outside (rock, timber mouth, cart and stores, ground, light)
## is made by the parts in game/world/mouth/, added here. Local +z points out of the face (toward the quarry floor); the origin
## is on the floor at the foot of the face. The CaveDoor that leads down stays its own node in front of it.

const W := 3.3      # opening width
const H := 3.6      # opening height
const DEPTH := 9.0  # how far the tunnel runs before it is lost in the dark
const PARTS := ["cliff", "walls", "portal", "yard", "works", "ground", "air"]  # game/world/mouth/<name>.gd

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1201
	var rock := SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	rock.set_smooth_group(0xFFFFFFFF)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.set_smooth_group(0xFFFFFFFF)
	var fx := SurfaceTool.new()
	fx.begin(Mesh.PRIMITIVE_TRIANGLES)
	fx.set_smooth_group(0xFFFFFFFF)
	_tunnel(rock)
	_timbers(wood, fx)
	_plankway(wood)
	var rock_m := QuarryDescent.rock_mat()
	for pair in [[rock, rock_m], [wood, _oak()], [fx, QuarryDescent.fixture_mat()]]:
		var st: SurfaceTool = pair[0]
		st.generate_normals()
		st.set_material(pair[1])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		add_child(mi)
	# (the tunnel carries on: quarry_descent.gd continues it, so no dark curtain at the end)
	_collision()
	_inner_lantern()
	_add_parts.call_deferred()


## Everything you see from outside is made by the parts in game/world/mouth/ (rock, timber, the carter's yard, the ground, the light).
func _add_parts() -> void:
	var zone := get_tree().root.find_child("Terrain", true, false)
	for t in get_tree().root.find_children("Terrain", "", true, false):
		if t is SculptedTerrain and (t as SculptedTerrain).get_parent().is_ancestor_of(self):
			zone = t
	for p: String in PARTS:
		if p != PARTS[0]:   # one part a frame: all at once stopped the game for two seconds
			await get_tree().process_frame
			if not is_inside_tree():
				return
		var s := load("res://game/world/mouth/%s.gd" % p) as GDScript
		if s == null or not s.can_instantiate():
			push_warning("Gullet mouth: the part '%s' has script errors and is left out" % p)
			continue
		var n: Node3D = s.new()
		n.name = p.capitalize()
		n.set(&"terrain", zone as SculptedTerrain)
		add_child(n)
		n.call(&"build")


## The mouth's own dry grey oak (the older sets' texture leans red); the beams' vertex tints are blue-grey, so warm them back.
static func _oak() -> StandardMaterial3D:
	var m := QuarryDescent.timber_mat().duplicate() as StandardMaterial3D
	m.albedo_texture = load("res://assets/quarry_mouth/polyhaven/rough_wood/rough_wood_diff.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/quarry_mouth/polyhaven/rough_wood/rough_wood_nor.jpg")
	m.albedo_color = Color(1.75, 1.5, 1.28)
	return m


# ---- Inside -----------------------------------------------------------------------------------

func _tunnel(st: SurfaceTool) -> void:
	QuarryKit.rock_box(st, Vector3(0, -0.17, 0.2), Vector3(W + 1.4, 0.3, 1.8), 0.0, _rng, 0.03)  # the doorstep
	var z := -0.6
	var i := 0
	while z > -DEPTH:
		var seg := _rng.randf_range(0.9, 2.0)
		seg = minf(seg, z + DEPTH)
		var jag := 0.18 + 0.1 * float(i % 2)
		for side: float in [-1.0, 1.0]:
			var thick := _rng.randf_range(0.8, 1.3)
			QuarryKit.rock_box(st, Vector3(side * (W * 0.5 + thick * 0.5), H * 0.5, z - seg * 0.5), Vector3(thick, H + 0.4, seg), 0.0, _rng, jag)
		QuarryKit.rock_box(st, Vector3(0, H + 0.5, z - seg * 0.5), Vector3(W + 1.6, _rng.randf_range(0.8, 1.2), seg), 0.0, _rng, jag * 0.8)
		QuarryKit.rock_box(st, Vector3(0, -0.15, z - seg * 0.5), Vector3(W + 0.6, 0.3, seg), 0.0, _rng, 0.04)
		z -= seg
		i += 1


## Oak shoring sets of three kinds (full set with knee braces, old sagging set with a split cap and
## a fresh prop, a set with lagging boards behind it) and a spare prop leaning by the wall.
func _timbers(wood: SurfaceTool, fx: SurfaceTool) -> void:
	var d := Vector3(0, 0, -1)
	var kinds := [[-2.6, 0], [-4.9, 1], [-7.2, 2]]
	for kv in kinds:
		QuarryDescent.frame(wood, fx, Vector3(0, 0, kv[0]), d, W * 0.5 + 0.05, H, kv[1], _rng)
	QuarryDescent.spare_prop(wood, Vector3(0, 0, -3.8), d, W * 0.5 + 0.05, _rng)


func _collision() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var boxes := [
		[Vector3(-(W * 0.5 + 3.0), 4.0, -1.9), Vector3(6.0, 8.0, 2.6)],   # facade left of the opening
		[Vector3(W * 0.5 + 3.0, 4.0, -1.9), Vector3(6.0, 8.0, 2.6)],      # facade right
		[Vector3(0, H + 2.2, -1.9), Vector3(W + 0.2, 4.4, 2.6)],          # over the opening
		[Vector3(-(W * 0.5 + 0.5), H * 0.5, -DEPTH * 0.5), Vector3(1.0, H, DEPTH)],
		[Vector3(W * 0.5 + 0.5, H * 0.5, -DEPTH * 0.5), Vector3(1.0, H, DEPTH)],
		[Vector3(0, -0.2, -4.3), Vector3(W + 1.0, 0.4, 10.8)],            # the floor (the ground surface is cut away here, see tithelands_land.gd holes)
		[Vector3(0, 14.3, -2.3), Vector3(6.0, 1.0, 4.4)],                # cap over the terrain hole at the cliff top (nothing to fall into)
	]
	for b in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b[1]
		cs.shape = sh
		cs.position = b[0]
		body.add_child(cs)


## A plank way running into the tunnel (boards on sleepers), in place of an iron-railed track.
func _plankway(wood: SurfaceTool) -> void:
	# Boards laid across the way, a little uneven, some pale from recent mending: a barrow path, not a rail.
	var aged := QuarryDescent.aged_col
	var z := 3.2
	while z > -8.6:
		var col: Color = QuarryDescent.fresh_col(_rng) if _rng.randf() < 0.15 else aged.call(_rng) * 0.8
		QuarryDescent.box_c(wood, Vector3(_rng.randf_range(-0.05, 0.05), 0.03, z), Basis.IDENTITY.rotated(Vector3.UP, _rng.randf_range(-0.04, 0.04)), Vector3(_rng.randf_range(1.2, 1.5), 0.06, 0.2), col)
		z -= _rng.randf_range(0.24, 0.3)


## The one light inside the adit: a lantern on an iron arm off the left wall between the first
## and second oak set, so the timber and the walls read at the edge of its pool and the way
## on stays dark.
func _inner_lantern() -> void:
	var fx := SurfaceTool.new()
	fx.begin(Mesh.PRIMITIVE_TRIANGLES)
	fx.set_smooth_group(0xFFFFFFFF)
	var iron := QuarryDescent.IRON
	var wx := -(W * 0.5 + 0.02)
	var z := -3.75
	var y := H - 0.75
	QuarryDescent.beam(fx, Vector3(wx, y, z), Vector3(wx + 0.5, y + 0.02, z), 0.05, 0.05, iron)
	QuarryDescent.beam(fx, Vector3(wx, y - 0.55, z), Vector3(wx + 0.36, y - 0.03, z), 0.04, 0.04, iron)
	QuarryDescent.beam(fx, Vector3(wx + 0.5, y, z), Vector3(wx + 0.5, y - 0.12, z), 0.03, 0.03, iron)
	fx.generate_normals()
	fx.set_material(QuarryDescent.fixture_mat())
	var mi := MeshInstance3D.new()
	mi.mesh = fx.commit()
	add_child(mi)
	var pos := Vector3(wx + 0.5, y - 0.4, z)
	var lantern := load("res://assets/hideout/Lighting_Props/lantern.scn") as PackedScene
	if lantern:
		var l := lantern.instantiate() as Node3D
		l.position = pos
		add_child(l)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.45)
	light.light_energy = 1.0
	light.omni_range = 6.0
	light.shadow_enabled = true
	light.position = pos + Vector3(0.12, 0.2, 0)
	add_child(light)
