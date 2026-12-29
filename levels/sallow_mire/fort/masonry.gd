extends Node3D
## Static, room-local construction. Keep one instanced draw per material/shape pair.

static var _materials := {}
var _batches := {}
var _body := StaticBody3D.new()
var _rng := RandomNumberGenerator.new()
var _frame := Transform3D.IDENTITY

static func _surface(kind: String) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.89
	if kind in ["wall", "flag", "wood", "rock"]:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.055
		noise.fractal_octaves = 5
		var grit := noise.get_seamless_image(256, 256)
		var diffuse := Image.create(256, 256, false, Image.FORMAT_RGB8)
		var relief := Image.create(256, 256, false, Image.FORMAT_L8)
		var rows := 8 if kind == "wall" else 4
		var pitch := 256.0 / rows
		for y in 256:
			for x in 256:
				var n := grit.get_pixel(x, y).r - 0.5
				var fleck := grit.get_pixel(x * 7 % 256, y * 7 % 256).r - 0.5
				var tone := 0.79 + n * 0.5 + fleck * 0.43
				var height := 0.55 + n * 0.14 + fleck * 0.08
				if kind == "wood":
					var grain := sin(y * TAU / 4.0 + n * 4.0)
					tone += 0.13 * grain
					height += grain * 0.03
				elif kind != "rock":
					var v := y + n * 2.4
					var course := floori(v / pitch)
					var u := x + course * 32 + fleck * 2.4
					var joint := minf(absf(fposmod(u + 32, 64) - 32), absf(fposmod(v + pitch / 2, pitch) - pitch / 2))
					var edge := smoothstep(0.45, 3.2, joint + n * 1.7)
					tone += 0.11 * sin(course * 43.9 + floorf(u / 64) * 7.3)
					tone *= lerpf(0.32, 1.0, edge)
					height += (edge - 1.0) * 0.33
				diffuse.set_pixel(x, y, Color(tone, tone, tone))
				relief.set_pixel(x, y, Color(height, height, height))
		relief.bump_map_to_normal_map(2.7)
		diffuse.generate_mipmaps()
		relief.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(diffuse)
		mat.normal_enabled = true
		mat.normal_texture = ImageTexture.create_from_image(relief)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE * (0.48 if kind == "wall" else 0.38)
		mat.roughness = 0.62 if kind == "flag" else 0.88
	elif kind == "iron":
		mat.metallic = 0.67
		mat.roughness = 0.5
	elif kind == "fire":
		mat.emission_enabled = true
		mat.emission = Color("ff842b")
		mat.emission_energy_multiplier = 4.2
	elif kind == "water":
		mat.roughness = 0.1
		mat.metallic = 0.44
	_materials[kind] = mat
	return mat

const STONE := Color("807765")
const WOOD := Color("60432f")
const IRON := Color("39342e")
const BONE := Color("baaa85")

func _piece(p: Vector3, size: Vector3, kind: String, tint: Color, shape := "box", rot := Vector3.ZERO) -> void:
	var key := kind + "/" + shape
	if not _batches.has(key):
		_batches[key] = []
	var xf := Transform3D(Basis.from_euler(rot).scaled_local(size), p)
	_batches[key].append([_frame * xf, tint])

func _solid(p: Vector3, size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.transform = _frame * Transform3D(Basis.IDENTITY, p)
	_body.add_child(col)

func _finish() -> void:
	for key: String in _batches:
		var mesh: PrimitiveMesh
		match key.get_slice("/", 1):
			"round":
				var drum := CylinderMesh.new()
				drum.radial_segments = 12
				drum.rings = 0
				mesh = drum
			"ball":
				var ball := SphereMesh.new()
				ball.radial_segments = 8
				ball.rings = 4
				mesh = ball
			_:
				mesh = BoxMesh.new()
		# CylinderMesh defaults to two metres high.
		if mesh is CylinderMesh:
			mesh.height = 1.0
		mesh.material = _surface(key.get_slice("/", 0))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		var entries: Array = _batches[key]
		mm.instance_count = entries.size()
		for i in entries.size():
			mm.set_instance_transform(i, entries[i][0])
			mm.set_instance_color(i, entries[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		add_child(node)
	_batches.clear()

func room(title: String, w: float, d: float, doors: String, h: float = 5.0) -> void:
	_rng.seed = hash([title, w, d, doors])
	add_child(_body)
	var floor_size := Vector3(w, 0.32, d)
	if title == "Dig camp":
		for side in [-1,1]:
			_piece(Vector3(0,-.16,4.125*side), Vector3(16,.32,5.75),"flag",Color("716958"))
		_piece(Vector3(-6.125,-.16,0),Vector3(3.75,.32,2.5),"flag",Color("716958"))
		_piece(Vector3(3.125,-.16,0),Vector3(9.75,.32,2.5),"flag",Color("716958"))
		for i in 13:
			_piece(Vector3(-4.2+i*.2,-.025,0),Vector3(.045,.05,2.5),"iron",Color("605542"))
	else:
		_piece(Vector3.DOWN * 0.16, floor_size, "flag", Color("716958"))
	_solid(Vector3.DOWN * 0.16, floor_size)
	var passage := title == "Passage"
	for i in 4:
		var length := w if i % 2 == 0 else d
		var depth := d if i % 2 == 0 else w
		var axis := Basis(Vector3.UP, -i * PI / 2)
		_frame = Transform3D(axis, axis * Vector3.FORWARD * depth * 0.5)
		var open := doors.contains("NESW"[i])
		var span := (length - 5.0) / 2 if open else length
		if open and h>5.0:
			_piece(Vector3(0,5.0+(h-5.0)/2,-.2),Vector3(5.1,h-5.0,.52),"wall",STONE)
			_piece(Vector3(0,4.88,-.15),Vector3(5.35,.32,.75),"flag",STONE)
		if span < 0.01:
			continue
		for side in [-1.0, 1.0] if open else [0.0]:
			var x: float = side * (length - span) * 0.5
			var wall := Vector3(x, h / 2, -0.2)
			var size := Vector3(span, h, 0.4)
			_piece(wall, size, "wall", STONE)
			_solid(wall, size)
			_piece(Vector3(x, 0.16, 0.04), Vector3(span, 0.32, 0.12), "flag", STONE)
			if not passage:
				var count := maxi(1, roundi(span / 4.5))
				for j in count + 1:
					var post := x + lerpf(-span / 2 + 0.36, span / 2 - 0.36, float(j) / count)
					_pier(post, h)
		if not passage:
			if i % 2 == 0:
				_sconce(-3.6 if i == 0 else 3.6)
			_furnish(title, i, length)
			for j in 38:
				var s := _rng.randf_range(0.035, 0.25)
				var p := Vector3(_rng.randf_range(-length / 2, length / 2), 0.014, _rng.randf_range(0.1, 1.7))
				_piece(p, Vector3(s, s * 0.53, s * 0.8), "rock", STONE.darkened(_rng.randf() * 0.5), "ball", Vector3(0.23, j, 0.4))
	if title not in ["Holding cells", "Dig camp", "Haulage shaft"]:
		_frame = Transform3D.IDENTITY
		if d < w:
			_frame.basis = Basis(Vector3.UP, PI / 2)
		_vault(minf(w, d), maxf(w, d), h)
	if title == "Shrine of ashes":
		_ashes()
	_finish()

func _pier(x: float, h: float) -> void:
	_piece(Vector3(x, h / 2, 0.08), Vector3(0.54, h, 0.42), "wall", STONE)
	for y: float in [0.23, 0.51, h - 1.14, h - 0.92]:
		_piece(Vector3(x, y, 0.14), Vector3(0.72, 0.19, 0.55), "flag", STONE)

func _vault(w: float, d: float, h: float) -> void:
	var rise := minf(h * 0.23, w * 0.25)
	var bays := maxi(1, roundi(d / 5.0))
	for i in 16:
		var a := PI * i / 16.0
		var b := PI * (i + 1) / 16.0
		var start := Vector3(cos(a) * w / 2, h - rise + sin(a) * rise, 0)
		var end := Vector3(cos(b) * w / 2, h - rise + sin(b) * rise, 0)
		var mid := (start + end) / 2
		var rot := Vector3(0, 0, atan2(start.y - end.y, start.x - end.x))
		var span := start.distance_to(end)
		_piece(mid, Vector3(span + 0.11, 0.22, d), "wall", STONE.darkened(0.22), "box", rot)
		for j in bays:
			var center := mid + Vector3(0, -0.13, d * ((j + 0.5) / bays - 0.5))
			_piece(center, Vector3(span + 0.025, 0.32, 0.46), "rock", STONE, "box", rot)

func _light(p: Vector3, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = _frame * p
	light.light_color = Color("ffae60")
	light.light_energy = energy
	light.omni_range = radius
	light.distance_fade_enabled = true
	light.distance_fade_begin = 20
	light.distance_fade_length = 6
	add_child(light)

func _sconce(x: float) -> void:
	_piece(Vector3(x, 1.85, 0.26), Vector3(0.105, 0.12, 0.61), "iron", IRON)
	_piece(Vector3(x, 2, 0.52), Vector3(0.095, 0.76, 0.095), "wood", WOOD, "round", Vector3(0.27, 0, 0))
	_piece(Vector3(x, 2.32, 0.61), Vector3(0.19, 0.22, 0.19), "iron", IRON, "round")
	for j in 4:
		_piece(Vector3(x + 0.036 * j - 0.05, 2.46, 0.62), Vector3(0.084, 0.22 + j * 0.04, 0.1), "fire", Color.ORANGE, "ball", Vector3(0, 0, sin(j * 4) * 0.25))
	_light(Vector3(x, 2.55, 0.83), 2.25, 6.4)

# All furniture uses inward-facing coordinates. Anchor on the left of each wall
# so adjacent sets never compete for the same corner.
func _furnish(title: String, i: int, length: float) -> void:
	var wall := _frame
	_frame = wall.translated_local(Vector3(-length / 2 + 1.36, 0, 1.04))
	match title:
		"Bathhouse":
			_piece(Vector3(0, 0.39, 0), Vector3(1.8, 0.78, 1.14), "flag", STONE)
			_piece(Vector3(0, 0.79, 0), Vector3(1.72, 0.025, 1.09), "water", Color("214339"))
			for k: float in [-1, 1]:
				_piece(Vector3(0.84 * k, 0.82, 0), Vector3(0.14, 0.18, 1.14), "rock", STONE)
				_piece(Vector3(0, 0.82, 0.5 * k), Vector3(1.55, 0.18, 0.14), "rock", STONE)
			_piece(Vector3(0, 1.42, -0.56), Vector3(0.17, 1.08, 0.17), "iron", IRON, "round", Vector3(PI / 2, 0, 0))
			_block(0.91)
		"Barracks", "Watch room", "Tool vault", "Dig camp":
			var bunk := title == "Barracks"
			var top := 0.43 if bunk else 0.86
			for x: float in [-0.82, 0.82]:
				for z: float in [-0.4, 0.4]:
					_piece(Vector3(x, top / 2, z), Vector3(0.11, top, 0.11), "wood", WOOD)
			for j in 5:
				_piece(Vector3(0, top, (j - 2) * 0.22), Vector3(1.91, 0.11, 0.213), "wood", WOOD)
			if bunk:
				_piece(Vector3(0, 0.58, 0), Vector3(1.82, 0.21, 0.95), "rock", Color("86704e"))
				_piece(Vector3(-0.64, 0.72, 0), Vector3(0.39, 0.26, 0.86), "rock", BONE, "ball")
				_piece(Vector3(0.52, 0.694, 0), Vector3(0.63, 0.04, 0.99), "rock", Color("5c3025"))
			elif title == "Watch room":
				_piece(Vector3(0, 0.924, 0), Vector3(0.8, 0.01, 0.55), "rock", BONE, "box", Vector3(0, 0.23, 0))
				_piece(Vector3(0.57, 1.05, 0), Vector3(0.18, 0.26, 0.18), "iron", IRON, "round")
			else:
				for j in 3:
					var x := j * 0.58 - 0.58
					_piece(Vector3(x, 1.47, -0.41), Vector3(0.07, 1.12, 0.07), "wood", WOOD, "round")
					_piece(Vector3(x, 1.93, -0.41), Vector3(0.5, 0.14, 0.15), "iron", IRON)
			_block(top + 0.2)
		"Grain store":
			for j in 6:
				var p := Vector3((j % 3 - 1) * 0.62, 0.4, floorf(j / 3.0) * 0.6 - 0.3)
				_piece(p, Vector3(0.69, 0.91, 0.68), "rock", Color("aa895a"), "ball")
				_piece(p + Vector3.UP * 0.46, Vector3(0.2, 0.17, 0.2), "wood", WOOD, "round")
			_block(0.89)
		"Furnaces":
			_piece(Vector3(0, 1.12, 0), Vector3(1.9, 2.24, 1.24), "wall", Color("594237"))
			_piece(Vector3(0, 0.83, 0.63), Vector3(1.26, 0.91, 0.04), "fire", Color.ORANGE_RED)
			for j in 8:
				_piece(Vector3(j * 0.17 - 0.59, 0.83, 0.69), Vector3(0.075, 1.02, 0.09), "iron", IRON)
			_piece(Vector3(0, 2.77, 0), Vector3(0.88, 1.08, 0.88), "iron", IRON, "round")
			_light(Vector3(0, 0.9, 0.97), 1.5, 3.6)
			_block(2.24)
		"Bone pit", "Shrine of ashes":
			var y := 0.0
			if title == "Shrine of ashes":
				y = 1.0
				_piece(Vector3(0, 0.5, 0), Vector3(1.68, 1, 1), "wall", STONE)
				_piece(Vector3(0, 0.95, 0), Vector3(1.89, 0.12, 1.14), "flag", BONE)
				for x: float in [-0.76, 0.76]:
					_piece(Vector3(x, 1.18, 0), Vector3(0.09, 0.34, 0.09), "rock", BONE, "round")
					_piece(Vector3(x, 1.38, 0), Vector3(0.045, 0.11, 0.045), "fire", BONE, "ball")
				_block(y)
			for j in 20:
				var p := Vector3(_rng.randf_range(-0.56, 0.56), y + 0.053, _rng.randf_range(-0.35, 0.35))
				var axis := Vector3(cos(j), 0, sin(j))
				_piece(p, Vector3(0.043, 0.36, 0.043), "rock", BONE, "round", Vector3(0, -j, PI / 2))
				for k: float in [-1, 1]:
					_piece(p + axis * k * 0.17, Vector3(0.065, 0.083, 0.083), "rock", BONE, "ball")
		"Winch room", "Haulage shaft":
			for k: float in [-1, 1]:
				_piece(Vector3(k * 0.72, 0.74, 0), Vector3(0.21, 1.48, 0.34), "wood", WOOD)
				_piece(Vector3(0.51 * k, 1.04, 0), Vector3(1.15, 0.12, 1.15), "iron", IRON, "round", Vector3(0, 0, PI / 2))
			_piece(Vector3(0, 1.04, 0), Vector3(0.21, 1.87, 0.21), "iron", IRON, "round", Vector3(0, 0, PI / 2))
			for j in 11:
				_piece(Vector3((j - 5) * 0.08, 1.04, 0), Vector3(0.74, 0.077, 0.74), "wood", Color("967248"), "round", Vector3(0, 0, PI / 2))
			_block(1.55)
		"Holding cells":
			for j in 11:
				_piece(Vector3((j - 5) * 0.18, 1.46, 0.55), Vector3(0.064, 2.92, 0.064), "iron", IRON, "round")
			for y: float in [0.18, 1.27, 2.87]:
				_piece(Vector3(0, y, 0.55), Vector3(1.92, 0.12, 0.12), "iron", IRON)
			_solid(Vector3(0, 1.46, 0.55), Vector3(1.92, 2.92, 0.12))
	_frame = wall

func _block(height: float) -> void:
	_solid(Vector3.UP * height / 2, Vector3(1.87, height, 1.13))


# A second occupation. The women have stripped the old shrine for building stone
# and tied the diggers' scraps of cloth to the remaining roof supports.
func _ashes() -> void:
	_frame = Transform3D.IDENTITY
	for a in [-1,1]:
		for b in [-1,1]:
			var anchor := Vector3(5.3*a,0,4.4*b)
			for i in 9:
				var wide := 1.37 if i in [0,1,7,8] else 1.02
				_piece(anchor+Vector3.UP*(i*.64+.32),Vector3(wide,.634,wide),"flag",STONE.darkened(.19),"round")
			_solid(anchor+Vector3.UP*2.8,Vector3(1.05,5.6,1.05))
			for i in 29:
				var angle := _rng.randf()*TAU
				var q := anchor+Vector3(sin(angle),0,cos(angle))*_rng.randf_range(.71,1.36)
				var h := _rng.randf_range(.08,.35)
				_piece(q+Vector3.UP*h*.5,Vector3(.073,h,.073),"rock",BONE,"round")
				_piece(q+Vector3.UP*(h+.055),Vector3(.036,.11,.036),"fire",Color("ffdb84"),"ball")
			_light(anchor+Vector3(-.7*a,.76,-.7*b),2.25,4.8)
			for i in 26:
				var q := anchor+Vector3(b*.04,4.7-i*.077,0)
				_piece(q,Vector3(1.06,.045,1.06),"wood",WOOD,"round",Vector3(0,0,.06*sin(i*.64)))
		for i in 52:
			var u := float(i)/51
			var pt := Vector3(a*5.3,4.3-1.18*sin(u*PI),lerpf(-4.4,4.4,u))
			_piece(pt,Vector3(.057,.057,.216),"wood",WOOD,"round",Vector3(PI*.5+.42*cos(u*PI),0,0))
			if i%3==1 or i in [14,15,23,24,36]:
				var drop := _rng.randf_range(.28,1.6)
				_piece(pt-Vector3.UP*drop*.5,Vector3(.043,drop,.165),"wood",Color("803c2b") if i%4 else BONE,"box",Vector3(.09*sin(i),.12*i,.1*sin(i)))
		# Smashed ceramic tiles where the mosaic has been prised up.
		for i in 440:
			var q := Vector3(_rng.randf_range(2.4,6.9)*a,.007,_rng.randf_range(-7,7))
			var size := _rng.randf_range(.05,.24)
			_piece(q,Vector3(size,.05,size*.66),"rock",Color("865640") if i%3 else BONE,"box",Vector3(.08,i,.17))
	for i in 16:
		for j in 16:
			var radius := Vector2(i-7.5,j-7.5).length()
			if radius>7.9 or _rng.randf()<.12: continue
			_piece(Vector3((i-7.5)*.38,.001,(j-7.5)*.38),Vector3(.364,.03,.364),"flag",[Color("804838"),Color("a79977"),Color("3e4847")][floori(radius)%3])
