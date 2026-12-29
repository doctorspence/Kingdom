extends Node3D
## Local +Z faces out of a cell, or across a passage from the wall.
const OAK := Color("66422b")
const SCALE := Color("514841")
const RUST := Color("805138")
const RUSH := Color("b68a45")
const WAX := Color("ffe5a4")
var rng := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY
var batches := {}
var shapes := {}
var body := StaticBody3D.new()

func _ready() -> void:
	rng.seed = 38245
	add_child(body)
	_materials()
	for side: int in [-1,1]:
		for half: int in [-1,1]:
			frame = Transform3D(Basis(Vector3.UP,-side*PI*.5),Vector3(side*10,-8,half*10.25))
			_bank()
			_flush()
	for run: Vector3 in [Vector3(-60,-10,0),Vector3(10,33.5,0),Vector3(-33.5,-12,-36),
			Vector3(12,62,-36),Vector3(-68.5,-38.5,-21),Vector3(38.5,68.5,15),
			Vector3(-68.5,-8,32),Vector3(17.5,68.5,32)]:
		_passage(run.x,run.y,Vector3(0,-8,run.z),Basis.IDENTITY)
	for run: Vector3 in [Vector3(-68,-53.5,12),Vector3(-26,-10,71),
			Vector3(10,29.5,-71),Vector3(17.5,29.5,71)]:
		_passage(run.x,run.y,Vector3(run.z,-8,0),Basis(Vector3.UP,-PI*.5))

func _materials() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = .088
	noise.fractal_octaves = 4
	var grain := noise.get_seamless_image(128,128)
	grain.generate_mipmaps()
	var texture := ImageTexture.create_from_image(grain)
	var wood := StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo = true
	wood.albedo_texture = texture
	wood.albedo_color = Color(1.35,1.35,1.35)
	wood.roughness = .86
	wood.uv1_scale = Vector3(1,4,1)
	var metal := wood.duplicate() as StandardMaterial3D
	metal.roughness = .48
	metal.metallic = .42
	metal.uv1_scale = Vector3.ONE
	var flame := StandardMaterial3D.new()
	flame.emission_enabled = true
	flame.emission = Color("ff9e38")
	flame.emission_energy_multiplier = 6
	var link := TorusMesh.new()
	link.inner_radius = .31
	link.outer_radius = .5
	link.rings = 10
	link.ring_segments = 5
	var wick := SphereMesh.new()
	wick.radial_segments = 8
	wick.rings = 4
	var tin := CylinderMesh.new()
	tin.height = 1
	tin.rings = 0
	tin.radial_segments = 12
	tin.bottom_radius = .39
	shapes = {"wood":BoxMesh.new(),"iron":BoxMesh.new(),"loop":link,"pot":tin,"fire":wick}
	for key: String in shapes:
		var shape: PrimitiveMesh = shapes[key]
		shape.material = flame if key=="fire" else (wood if key=="wood" else metal)

func _put(p:Vector3, size:Vector3, c:Color, kind:="wood",rot:=Vector3.ZERO) -> void:
	if not batches.has(kind):
		batches[kind] = []
	var xf := Transform3D(Basis.from_euler(rot).scaled_local(size),p)
	batches[kind].append([frame*xf,c.darkened(rng.randf()*.22)])

func _flush() -> void:
	for kind: String in batches:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shapes[kind]
		var parts: Array = batches[kind]
		mm.instance_count = parts.size()
		for i in parts.size():
			mm.set_instance_transform(i,parts[i][0])
			mm.set_instance_color(i,parts[i][1])
		var group := MultiMeshInstance3D.new()
		group.multimesh = mm
		group.visibility_range_end = 45
		group.visibility_range_end_margin = 3
		add_child(group)
	batches.clear()

func _solid(p:Vector3, size:Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.transform = frame * Transform3D(Basis.IDENTITY,p)
	body.add_child(col)

func _bank() -> void:
	var base := frame
	_solid(Vector3(0,1.96,4.9),Vector3(14.9,3.92,.28))
	for i in 4:
		var x := (i-1.5)*4.9
		_solid(Vector3(x,1.96,2.45),Vector3(.25,3.92,4.9))
		_put(Vector3(x,2.58,4.9),Vector3(.31,5.16,.31),OAK)
		for h: float in [.24,1.45,3.52,4.94]:
			_put(Vector3(x,h,4.9),Vector3(.36,.17,.36),SCALE,"iron")
			_put(Vector3(x,h,5.09),Vector3(.072,.072,.04),RUST,"iron")
		for h: float in [.22,1.36,3.46]:
			_put(Vector3(x,h,2.44),Vector3(.17,.16,4.88),OAK)
		for j in 18:
			_put(Vector3(x,1.8,.25+j*.255),Vector3(.069,3.6,.069),SCALE,"iron")
		_put(Vector3(x,4.38,4.05),Vector3(.19,.2,2.35),OAK,"wood",Vector3(-.73,0,0))
		if i==3:
			continue
		frame = base.translated_local(Vector3(x+2.45,0,0))
		_cell(i)
		frame = base
	for h: float in [3.63,5.07]:
		_put(Vector3(0,h,4.9),Vector3(14.95,.28,.32),OAK)

func _cell(index:int) -> void:
	for i in 18:
		var x := (i-8.5)*.254
		_put(Vector3(x,1.78,4.9),Vector3(.07,3.56,.07),RUST if i%7==0 else SCALE,"iron")
		_put(Vector3(x,3.61,5.07),Vector3(.055,.055,.045),SCALE,"iron")
	for h: float in [.18,1.22,2.68]:
		_put(Vector3(0,h,4.9),Vector3(4.64,.13,.13),SCALE,"iron")
		_put(Vector3(0,h,5),Vector3(1.32,.13,.07),RUST,"iron")
		for s: int in [-1,1]:
			_put(Vector3(s*.56,h,5.05),Vector3(.056,.056,.05),SCALE,"iron")
	for s: int in [-1,1]:
		_put(Vector3(s*.635,1.38,4.98),Vector3(.092,2.75,.1),SCALE,"iron")
	_put(Vector3(.6,1.22,5.06),Vector3(.32,.31,.067),SCALE,"iron")
	_put(Vector3(.6,1.14,5.13),Vector3(.15,.15,.16),RUST,"loop",Vector3(1.44,0,0))
	for i in 11:
		_put(Vector3(0,3.78,.24+i*.438),Vector3(4.89,.12,.422),OAK)
	var flank := -1 if rng.randf()<.5 else 1
	_straw(Vector3(flank*1.41,0,rng.randf_range(2.1,3.14)),1)
	_chain(Vector3(-flank*1.68,3.73,3.7),rng.randi_range(11,24))
	_bucket(Vector3(-flank*1.35,0,3.96))
	_put(Vector3(flank*.84,.075,4.29),Vector3(.35,.15,.35),RUST,"pot")
	_put(Vector3(flank*.84,.152,4.29),Vector3(.307,.009,.307),Color("211717"),"pot")
	if index!=1:
		_candles(Vector3(-flank*.85,0,3.62))
	else:
		_candles(Vector3(flank*1.96,0,5.23))
		_straw(Vector3(flank*1.55,0,5.52),.32)

func _bucket(p:Vector3) -> void:
	for j in 14:
		var a := j*TAU/14
		_put(p+Vector3(.219*sin(a),.24,.219*cos(a)),Vector3(.095,.48+rng.randf()*.025,.036),OAK,"wood",Vector3(.09,a,0))
	for h: float in [.08,.38]:
		_put(p+Vector3.UP*h,Vector3(.48+h*.18,.28,.48+h*.18),SCALE,"loop")
	_put(p+Vector3.UP*.34,Vector3(.417,.01,.417),Color("252520"),"pot")

func _straw(p:Vector3, k:float) -> void:
	for i in int(240*k):
		var a := rng.randf()*TAU
		var r := sqrt(rng.randf())*(1.56 if i%6==0 else 1.0)
		var h := maxf(0,1-r*r)*rng.randf_range(.13,.23)
		var offset := Vector3(cos(a)*r*.62,.016+h,sin(a)*r*1.14)
		_put(p+offset*k,Vector3(rng.randf_range(.18,.56)*sqrt(k),.016,.026),RUSH.darkened(rng.randf()*.38),"wood",Vector3(0,a+rng.randf()*2,h*.62))

func _chain(p:Vector3,count:int) -> void:
	for j in count:
		_put(p-Vector3.UP*j*.111,Vector3(.11,.14,.171),SCALE if j%4 else RUST,"loop",Vector3(PI*.5,j*1.62,0))
	var end := p-Vector3.UP*(count*.111+.051)
	_put(end,Vector3(.24,.36,.24),RUST,"loop",Vector3(1.3,.23,0))
	_put(end+Vector3.DOWN*.107,Vector3(.095,.076,.085),SCALE,"iron")

func _candles(p:Vector3) -> void:
	for i in 3:
		var at := p+Vector3(.14*i-.14,0,.1*(i%2))
		var h := rng.randf_range(.13,.34)
		_put(at+Vector3.UP*.018,Vector3(.143,.036,.14),WAX,"pot")
		_put(at+Vector3.UP*h*.5,Vector3(.087,h,.087),WAX,"pot")
		_put(at+Vector3.UP*(h+.045),Vector3(.044,.105,.044),WAX,"fire",Vector3(.13,0,.18))
	var lamp := OmniLight3D.new()
	lamp.position = frame*(p+Vector3(0,.55,.16))
	lamp.omni_range = 4.7
	lamp.light_energy = 1.67
	lamp.light_color = Color("ff993e")
	lamp.light_volumetric_fog_energy = .18
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 19
	lamp.distance_fade_length = 9
	add_child(lamp)

func _passage(a:float,b:float,origin:Vector3,axis:Basis) -> void:
	var count := maxi(1,roundi((b-a)/7.0))
	for i in count:
		var mid := origin+axis.x*lerpf(a,b,(i+.5)/count)
		for s: int in [-1,1]:
			frame = Transform3D(axis*Basis(Vector3.UP,0 if s<0 else PI),mid+axis.z*s*2.5)
			_put(Vector3(0,1.88,.13),Vector3(.26,3.76,.26),OAK)
			_put(Vector3(0,3.23,.68),Vector3(.18,.21,1.62),OAK,"wood",Vector3(-.76,0,0))
			for h: float in [.37,2.81,3.58]:
				_put(Vector3(0,h,.14),Vector3(.293,.142,.29),SCALE,"iron")
				_put(Vector3(0,h,.298),Vector3(.06,.06,.04),RUST,"iron")
			if s<0:
				_put(Vector3(0,3.78,2.5),Vector3(.28,.25,5),OAK)
			if s==(-1 if i%2 else 1):
				_put(Vector3(0,1.52,.31),Vector3(.63,.09,.57),OAK)
				_put(Vector3(0,1.37,.32),Vector3(.077,.078,.53),SCALE,"iron",Vector3(-.62,0,0))
				_candles(Vector3(0,1.57,.43))
			elif i%3==0:
				_chain(Vector3(0,3.69,1.27),rng.randi_range(5,10))
				_bucket(Vector3(.46,0,.43))
				_put(Vector3(-.3,.76,.36),Vector3(.069,1.59,.069),OAK,"wood",Vector3(-.27,0,-.11))
				_put(Vector3(-.38,.16,.52),Vector3(.34,.29,.045),SCALE,"iron",Vector3(-.27,0,-.11))
			else:
				_straw(Vector3(.2,0,.48),.29)
		if i%3==2:
			_flush()
	_flush()
