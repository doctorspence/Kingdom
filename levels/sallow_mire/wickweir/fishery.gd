extends Node3D
## A rack of smokehouses over the water, built from wet laths, pitch and split willow.
## Batch the timbers by bay. Only the continuous walking surfaces and walls collide.
const Plan := preload("layout.gd")
const WOOD := preload("res://levels/sallow_mire/wickweir/sapwood.gdshader")
const OAK := Color("684738")
const SILT := Color("493835")
const REED := Color("b18a55")
const TAR := Color("303633")
const BONE := Color("d9c09a")
const AMBER := Color("ff923e")
const WISP := Color("a9e97a")
var rng := RandomNumberGenerator.new()
var boards: Array[Transform3D] = []
var colors: Array[Color] = []
var timber := BoxMesh.new()
var frame := StaticBody3D.new()
var bulbs: Dictionary = {}

func _ready() -> void:
	rng.seed = 6382
	var wood := ShaderMaterial.new()
	wood.shader = WOOD
	wood.set_shader_parameter(&"deck_y", global_position.y)
	timber.material = wood
	frame.name = "Foundations"
	add_child(frame)
	_walk()
	_outline()
	# The roof lines and the bell can be seen over the swamp on approach.
	for i in Plan.ROOMS.size():
		if Plan.ROOMS[i] != Plan.YARD:
			_roof(Plan.ROOMS[i],Plan.HEIGHTS[i])
	_details()
	_flush()

# Lay out axis-aligned walks as one union. Only an exposed edge gets a wall.
# A change in ceiling height gets a lintel above the opening instead.
func _outline() -> void:
	var tiles := {}
	for b: Rect2 in Plan.PATHS:
		_fill(tiles,b,5)
	for i in Plan.ROOMS.size():
		_fill(tiles,Plan.ROOMS[i],Plan.HEIGHTS[i])
	var edges := {}
	for cell: Vector2i in tiles:
		var h: int = tiles[cell]
		for dir: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			var outside: int = tiles.get(cell+dir,0)
			if outside >= h:
				continue
			if cell.y == -1 and dir == Vector2i.DOWN and cell.x in range(-3,3):
				outside = 5
			var horizontal := dir.y != 0
			var at := cell.y + maxi(0,dir.y) if horizontal else cell.x + maxi(0,dir.x)
			var key := Vector4i(at,1 if horizontal else 0,h,outside)
			if not edges.has(key):
				edges[key] = []
			edges[key].append(cell.x if horizontal else cell.y)
	for key: Vector4i in edges:
		var cuts: Array = edges[key]
		cuts.sort()
		var start: int = cuts[0]
		for i in cuts.size():
			if i+1 < cuts.size() and cuts[i+1] == cuts[i]+1:
				continue
			var size: int = cuts[i]+1-start
			var mid := start+size*.5
			var p := Vector3(mid,0,key.x) if key.y else Vector3(key.x,0,mid)
			var along := Vector3.RIGHT if key.y else Vector3.BACK
			if key.w == 0:
				_wall(p,along,size,key.z)
			else:
				var basis := Basis(along,Vector3.UP,along.cross(Vector3.UP))
				var d := Vector3(size,key.z-key.w+.1,.38)
				var center := p+Vector3.UP*(key.w+key.z)*.5
				_plank(center,d,SILT,basis)
				_solid(center,d,basis)
				_plank(p+Vector3.UP*key.w,Vector3(size,.31,.59),REED,basis)
			if i+1 < cuts.size():
				start = cuts[i+1]
	_flush()
	# Coalesce adjacent floor cells. Each square belongs to just one slab.
	for z in range(-77,0):
		for x in range(-48,50):
			var start := Vector2i(x,z)
			if not tiles.has(start):
				continue
			var h: int = tiles[start]
			var w := 1
			while tiles.get(start+Vector2i(w,0),0) == h:
				w += 1
			var depth := 1
			while _same_row(tiles,start+Vector2i(0,depth),w,h):
				depth += 1
			for dz in depth:
				for dx in w:
					tiles.erase(start+Vector2i(dx,dz))
			var ox := x+w*.5
			var oz := z+depth*.5
			_deck(ox,oz,w,depth)
			if h == 5:
				var p := Vector3(ox,5.1,oz)
				var d := Vector3(w+.06,.34,depth+.06)
				_plank(p,d,TAR)
				_solid(p,d)
				for k in range(0,maxi(w,depth),2):
					var top := Vector3(x+k+.5,4.8,oz) if w>depth else Vector3(ox,4.8,z+k+.5)
					_plank(top,Vector3(.25,.28,depth) if w>depth else Vector3(w,.28,.25),OAK)
			if boards.size()>600:
				_flush()
	_flush()

func _fill(tiles: Dictionary, box: Rect2, h: int) -> void:
	for z in range(int(box.position.y),int(box.end.y)):
		for x in range(int(box.position.x),int(box.end.x)):
			tiles[Vector2i(x,z)] = h

func _same_row(tiles: Dictionary, p: Vector2i, w: int, h: int) -> bool:
	for i in w:
		if tiles.get(p+Vector2i(i,0),0) != h:
			return false
	return true

func _wall(p: Vector3, along: Vector3, span: int, height: int) -> void:
	var b := Basis(along,Vector3.UP,along.cross(Vector3.UP))
	var center := p+Vector3.UP*height*.5
	_solid(center,Vector3(span,height,.44),b)
	_plank(center,Vector3(span,height,.42),SILT,b)
	for j in span*3:
		var pos := center + along*((j+.5)/3.0-span*.5)
		_plank(pos,Vector3(.306,height,rng.randf_range(.47,.56)),OAK.lerp(TAR,rng.randf()),b)
	for y in [.36,2.75,height-.32]:
		_plank(Vector3(p.x,y,p.z),Vector3(span,.19,.68),SILT,b)
	for j in range(0,span,3):
		var foot := p+along*(j+.22-span*.5)
		_plank(foot+Vector3.UP*height*.5,Vector3(.31,height,.77),SILT,b)
		for y in [.67,.78,2.4,2.5,4.25]:
			_plank(foot+Vector3.UP*y,Vector3(.35,.062,.82),REED,b)

func _roof(box: Rect2, h: float) -> void:
	var x := box.get_center().x
	var z := box.get_center().y
	var w := box.size.x
	var length := box.size.y
	var rise := w*.265
	var slope := Vector2(w*.5,rise)
	var ridge := Vector3(x,h+rise,z)
	# Closed gables, overlapping shingles, fishbone roof frames.
	for sign_z in [-1,1]:
		_solid(Vector3(x,h+rise*.5,z+sign_z*length*.5),Vector3(w,rise,.32))
		for n in 14:
			_plank(Vector3(x,h+(n+.45)*rise/14,z+sign_z*length*.5),Vector3(w*(1.-n/14.0),rise/14+.03,.42),SILT)
	for side in [-1,1]:
		var turn := Basis(Vector3.BACK,-side*slope.angle())
		var c := ridge + Vector3(side*w*.25,-rise*.5,0)
		_solid(c,Vector3(slope.length()+.55,.4,length+.45),turn)
		_plank(c,Vector3(slope.length()+.85,.45,length+.55),TAR,turn)
		for j in range(int(length*2)):
			_plank(c+Vector3(0,.25,-length*.5+.25+j*.5),Vector3(slope.length()+rng.randf_range(.9,1.55),.19,.49),SILT.lerp(TAR,rng.randf()),turn)
		for j in 6:
			var p := ridge + Vector3(side*w*j/12,-rise*j/6-.31,0)
			_plank(p,Vector3(.21,.21,length),OAK)
		for j in range(1,int(length/2)):
			var base := Vector3(x+side*(w*.5-.52),h-.6,z-length*.5+2*j)
			var top := Vector3(x,h+rise-.62,base.z)
			_beam(base,top,.29,REED if j%3==0 else OAK,.42)
			_beam(base-Vector3.UP*2.5,base.lerp(top,.35),.19,OAK)
			var edge := base-Vector3.UP*2.5
			if j%2 == 0:
				_beam(edge,edge+Vector3.UP*2.7,.29,SILT)
	_flush()

func _plank(at: Vector3, size: Vector3, tint: Color, turn := Basis.IDENTITY) -> void:
	boards.append(Transform3D(turn * Basis.from_scale(size), at))
	colors.append((tint * rng.randf_range(.74, 1.14)).srgb_to_linear())

func _beam(a: Vector3, b: Vector3, d: float, color: Color, depth := 0.0) -> void:
	var axis := b - a
	var up := Vector3.FORWARD if absf(axis.normalized().y) > .97 else Vector3.UP
	_plank((a+b)*.5, Vector3(d, depth if depth > 0 else d, axis.length()+d*.22), color, Basis.looking_at(axis, up))

func _solid(at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = Transform3D(turn, at)
	frame.add_child(shape)

func _flush() -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = timber
	batch.instance_count = boards.size()
	for i in boards.size():
		batch.set_instance_transform(i, boards[i])
		batch.set_instance_color(i, colors[i])
	var draw := MultiMeshInstance3D.new()
	draw.multimesh = batch
	draw.visibility_range_end = 175
	add_child(draw)
	boards.clear()
	colors.clear()

func _walk() -> void:
	# A flat threshold and a single slope that runs into the soil under the track.
	var toe := Vector3(0,-3.8,24)
	var start := Vector3(0,0,6)
	var axis := toe-start
	var tilt := Basis(Vector3.RIGHT, atan2(3.8,18))
	_solid(Vector3(0,-.18,3),Vector3(5.7,.36,6))
	_solid((start+toe)*.5 - tilt.y*.18,Vector3(5.7,.36,axis.length()),tilt)
	for i in 72:
		var p := Vector3(0,0,(i+.5)/3.0)
		if i >= 18:
			p.y = -(p.z-6.0)*3.8/18
		var basis := tilt if i >= 18 else Basis.IDENTITY
		_plank(p-basis.y*.11, Vector3(rng.randf_range(5.72,6.1),.22,.33),OAK,basis)
		for side in [-1,1]:
			_plank(p+Vector3(side*2.19,0,0),Vector3(.058,.018,.06),TAR,basis)
	for side in [-1,1]:
		var last := Vector3.ZERO
		for j in 6:
			var p := Vector3(side*2.66, -j*3.8/5, 6+j*3.6)
			var post := p+Vector3.UP*rng.randf_range(1.18,1.66)
			_beam(post, Vector3(p.x,-4.3,p.z),.26,SILT)
			for k in 4:
				_plank(p+Vector3.UP*(.8+k*.067), Vector3(.32,.042,.32),REED)
			if j in [1,4]:
				_lamp(post+Vector3.UP*.3,AMBER,5)
			if j:
				var middle := (p+last)*.5+Vector3.UP*.56
				_beam(last+Vector3.UP*.9,middle,.074,REED)
				_beam(middle,p+Vector3.UP*.9,.074,REED)
			last = p
		_solid(Vector3(side*2.68,.54,3),Vector3(.32,1.1,6))
		_solid((start+toe)*.5+Vector3(side*2.68,.48,0),Vector3(.32,1.12,axis.length()),tilt)
		_beam(Vector3(side*2.8,.82,0),Vector3(side*2.8,.82,6),.23,SILT)
	_flush()

func _deck(x: float, z: float, w: float, length: float) -> void:
	_solid(Vector3(x,-2.25,z),Vector3(w,4.5,length))
	_plank(Vector3(x,-2.36,z),Vector3(w,4.24,length),TAR)
	var lanes := ceili(w/4.0)
	var rows := roundi(length*3.0)
	for j in rows:
		var fz := z-length*.5+(j+.5)*length/rows
		for k in lanes:
			var fx := x-w*.5+(k+.5)*w/lanes
			_plank(Vector3(fx,rng.randf_range(-.124,-.112),fz), Vector3(w/lanes-.014,.23,length/rows-.012), OAK.lerp(TAR,rng.randf_range(.0,.75)))
	for k in range(1,lanes):
		_plank(Vector3(x-w*.5+k*w/lanes,.005,z),Vector3(.095,.03,length),TAR)

func _lamp(p: Vector3, hue: Color, reach: float) -> void:
	if not bulbs.has(hue):
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color.WHITE
		glow.emission_enabled = true
		glow.emission = hue
		glow.emission_energy_multiplier = 4
		var bulb := SphereMesh.new()
		bulb.radius = .12
		bulb.height = .48
		bulb.radial_segments = 8
		bulb.rings = 5
		bulb.material = glow
		bulbs[hue] = bulb
	var wick := MeshInstance3D.new()
	wick.mesh = bulbs[hue]
	wick.position = p
	wick.visibility_range_end = 82
	wick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wick)
	for i in [-1,1]:
		_plank(p+Vector3.UP*i*.27,Vector3(.49,.09,.49),TAR)
		for k in [-1,1]:
			_plank(p+Vector3(i*.18,0,k*.18),Vector3(.035,.53,.035),REED)
	if reach <= 0:
		return
	var light := OmniLight3D.new()
	light.light_color = hue
	light.light_energy = 3.6 if reach<8 else 6
	light.light_volumetric_fog_energy = .42
	light.omni_range = reach
	light.omni_attenuation = 1.22
	light.position = p
	light.distance_fade_enabled = true
	light.distance_fade_begin = 38
	light.distance_fade_length = 14
	add_child(light)

func _details() -> void:
	# Warm lanterns at turns; green foxfire marks both paths back to the tower.
	for v in [Vector2(0,-23),Vector2(-16,-38),Vector2(-16,-26),Vector2(-41,-26),
			Vector2(-41,-13),Vector2(-41,-36),Vector2(-34,-58),Vector2(-34,-66),
			Vector2(18,-38),Vector2(18,-48),Vector2(26,-67),Vector2(42,-52),
			Vector2(42,-43),Vector2(35,-22),Vector2(35,-13),Vector2(-29,-12),Vector2(41,-67)]:
		_hanging(v,AMBER)
	for v in [Vector2(-24,-51),Vector2(-14,-45),Vector2(14,-29),Vector2(14,-13)]:
		_hanging(v,WISP)
	for side in [-1,1]:
		# Strands of rushes and copper wire along the eastern loom.
		var x: float = 42 + side*5.72
		for z in [-35,-31,-27]:
			for k in [-1,1]:
				_beam(Vector3(x,0,z+k*1.76),Vector3(x,4,z+k*1.76),.22,OAK)
			for y in [.42,3.61]:
				_beam(Vector3(x,y,z-1.96),Vector3(x,y,z+1.96),.23,REED)
			for j in 25:
				var q := Vector3(x,3.59,z-1.56+.13*j)
				_beam(q,q-Vector3.UP*rng.randf_range(1.8,3.25),.035,REED if j%3 else Color("913937"))
			for j in 13:
				_beam(Vector3(x,1.96+j*.105,z-1.55),Vector3(x,1.96+j*.105,z+1.55),.078,Color("775143") if j%4 else REED)
		_lamp(Vector3(42+side*4.3,2.45,-31),WISP,9)
		# Twin chains on the eastern return.
		for j in 31:
			var p := Vector3(14+side*2.32,1.26,-34+j*.63)
			_beam(p,p+Vector3.BACK*.66,.084,TAR)
			if j%4==0:
				_beam(p-Vector3.UP*1.3,p+Vector3.UP*.42,.15,REED)
	# The old mill's jammed wheel.
	var center := Vector3(-40,3.21,-53.4)
	for i in 32:
		var a := Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/32)
		var b := a.rotated(Vector3.BACK,TAU/32)
		for radius in [2.35,2.85]:
			_beam(center+a*radius,center+b*radius,.22,REED)
		if i%2==0:
			_beam(center+a*.14,center+a*3.08,.17,OAK)
			_plank(center+a*2.69,Vector3(.5,.17,.75),SILT,Basis(Vector3.BACK,i*TAU/32))
	for box: Rect2 in [Plan.ENTRY,Plan.MILL,Plan.EBB,Plan.FLOOD]:
		var p := box.get_center()
		for side in [-1,1]:
			for end in [-1,1]:
				var at := Vector3(p.x+side*(box.size.x*.5-1.25),2,p.y+end*(box.size.y*.5-1.3))
				_lamp(at,AMBER,8)
				_beam(at+Vector3.UP*.27,at+Vector3.UP*6.,.042,REED)
		_hanging(p,WISP if box!=Plan.ENTRY else AMBER)
		for i in 24:
			var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/24)
			var c := Vector3(p.x,.026,p.y)
			_beam(c+a*3.46,c+a.rotated(Vector3.UP,TAU/24)*3.46,.1,REED,.015)
	_flush()

func _hanging(at: Vector2, hue: Color) -> void:
	var p := Vector3(at.x,4.15,at.y)
	_beam(p, p+Vector3.UP*6.,.04,REED)
	_lamp(p,hue,10)
