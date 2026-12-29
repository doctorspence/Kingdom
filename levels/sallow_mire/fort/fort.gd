extends Node3D
## One scene, with both levels physically stacked. Coordinates relative to the grates.
const Kit = preload("masonry.gd")
const Hall = preload("hall.gd")
const Court = preload("court.gd")
const Quest = preload("rescue.gd")
const BASE := Vector3(48,-25,-12)
var _air: Environment
var _cam: Camera3D
var _old: Environment
var _torch: OmniLight3D
var _roof: Array
var _mats := {}
var _return_gate: Node3D

static func air() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("071011")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("849c9f")
	e.ambient_light_energy = .135
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = .022
	e.volumetric_fog_albedo = Color("8ba6a0")
	e.volumetric_fog_ambient_inject = .14
	e.volumetric_fog_length = 59
	e.fog_enabled = true
	e.fog_density = .026
	e.fog_light_color = Color("426263")
	e.fog_light_energy = .36
	e.fog_sky_affect = 0
	e.ssao_enabled = true
	return e

func _ready() -> void:
	position = BASE
	_air = air()
	_roof = [AABB(global_position+Vector3(-85,-12,-90),Vector3(170,30,168)),1.0]
	DayNight.indoor_boxes.append(_roof)
	_surface()
	add_child(preload("earthworks.gd").new())
	var hall := Hall.new()
	hall.name = "Hall"
	add_child(hall)
	var court := Court.new()
	court.name = "Court"
	court.position.z = -36
	add_child(court)
	_upper()
	_lower()
	add_child(preload("bedrock.gd").new())
	add_child(preload("relics.gd").new())
	add_child(preload("traces.gd").new())
	_torch = OmniLight3D.new()
	_torch.light_color = Color("ffbf79")
	_torch.light_energy = 2.25
	_torch.omni_range = 10
	_torch.light_volumetric_fog_energy = .135
	add_child(_torch)
	_torch.hide()
	var quest := Quest.new()
	quest.name = "Rescue"
	add_child(quest)
	var guards = preload("coven.gd").new()
	guards.name = "Coven"
	add_child(guards)

func _room(title:String,x:float,y:float,z:float,w:float,d:float,doors:String,h:=5.0) -> void:
	var part := Kit.new()
	part.position = Vector3(x,y,z)
	part.name = title.replace(" ","")
	add_child(part,true)
	part.room(title,w,d,doors,9.0 if y==0 and title not in ["Passage","Dig camp"] else h)

func _z(x:float,y:float,a:float,b:float) -> void:
	_room("Passage",x,y,(a+b)/2,5,absf(a-b),"NS")

func _x(a:float,b:float,y:float,z:float) -> void:
	_room("Passage",(a+b)/2,y,z,absf(a-b),5,"EW")

func _upper() -> void:
	_z(0,0,18,25)
	_z(0,0,-22,-18)
	_room("Dig camp",0,0,32,16,14,"NESW")
	block(Vector3(0,5.3,32),Vector3(17,.6,15))
	# Cap the half-storey between the shaft walls and camp.
	for sign_x in [-1,1]:
		block(Vector3(8*sign_x,-1.5,32),Vector3(.5,3,14))
		block(Vector3(0,-1.5,32+sign_x*7),Vector3(16,3,.5))
	_room("Barracks",-35,0,0,18,20,"NES")
	_room("Bathhouse",-35,0,-36,18,20,"ESW")
	_room("Watch room",35,0,-36,18,20,"SW")
	_room("Grain store",35,0,0,18,20,"NESW")
	for side in [-1,1]:
		_x(14*side,26*side,0,0)
		_x(15*side,26*side,0,-36)
		_z(35*side,0,-26,-10)
		_z(35*side,0,10,29.5)
		_room("Passage",35*side,0,32,5,5,"NE" if side<0 else "NW")
		if side < 0:
			_x(-8,-32.5,0,32)
		else:
			_x(8,21,0,32)
			_room("Passage",23.5,0,32,5,5,"ESW")
			_x(26,32.5,0,32)
	_ramp(Vector3(-44,0,-36),Vector3(-62,-8,-36))
	_ramp(Vector3(44,0,0),Vector3(62,-8,0))
	_ramp(Vector3(0,0,-50),Vector3(0,-8,-68))
	_room("Passage",0,-8,-70.5,5,5,"SE")
	_x(2.5,9.5,-8,-70.5)
	_room("Passage",12,-8,-70.5,5,5,"WS")
	_z(12,-8,-68,-53.5)
	_room("Passage",12,-8,-51,5,5,"NW")
	_x(2.5,9.5,-8,-51)
	_room("Passage",0,-8,-51,5,5,"ES")
	_z(0,-8,-48.5,-46)

func _lower() -> void:
	_room("Holding cells",0,-8,0,20,36,"NESW",7.9)
	_room("Shrine of ashes",0,-8,-36,24,20,"NESW",6.3)
	_z(0,-8,-26,-18)
	_room("Furnaces",-71,-8,-36,18,20,"ES")
	_room("Bone pit",-71,-8,0,18,20,"NES")
	_room("Winch room",71,-8,-36,18,20,"SW")
	_room("Tool vault",71,-8,0,18,20,"NSW")
	_room("Haulage shaft",0,-8,32,16,14,"NEW")
	_z(0,-8,18,25)
	for side in [-1,1]:
		if side < 0:
			_z(-71,-8,-26,-23.5)
			_room("Passage",-71,-8,-21,5,5,"NES")
			_z(-71,-8,-18.5,-10)
		else:
			_z(71,-8,-26,-10)
		if side < 0:
			_z(-71,-8,10,29.5)
		else:
			_z(71,-8,10,12.5)
			_room("Passage",71,-8,15,5,5,"NSW")
			_z(71,-8,17.5,29.5)
		_room("Passage",71*side,-8,32,5,5,"NE" if side<0 else "NW")
		if side < 0:
			_x(-8,-68.5,-8,32)
		else:
			_x(8,12.5,-8,32)
			_room("Passage",15,-8,32,5,5,"ESW")
			_x(17.5,68.5,-8,32)
	# Lower cross passages detour around the sloping stair feet.
	_x(12,62,-8,-36)
	_x(-62,-10,-8,0)
	for side in [-1,1]:
		var z := -36 if side < 0 else 0
		var inside := 12 if side < 0 else 10
		_x(side*inside,side*33.5,-8,z)
		_room("Passage",36*side,-8,z,5,5,"ES" if side<0 else "WS")
		_z(side*36,-8,z+2.5,z+12.5)
		_room("Passage",36*side,-8,z+15,5,5,"NW" if side<0 else "NE")
		_x(side*38.5,side*68.5,-8,z+15)
	_ramp(Vector3(15,-8,34.5),Vector3(15,0,52.5))
	_room("Passage",15,0,55,5,5,"NE")
	_x(17.5,21,0,55)
	_room("Passage",23.5,0,55,5,5,"NW")
	_z(23.5,0,34.5,52.5)
	_return_gate = block(Vector3(15,-5.6,34.5),Vector3(5,4.8,.2),"453325")
	for i in 9:
		var band := block(Vector3(13+i*.5,-5.6,34.36),Vector3(.05,4.7,.15),"292924",false)
		band.reparent(_return_gate)



func block(at:Vector3,size:Vector3,color:="564c3d",solid:=true,axis:=Basis.IDENTITY) -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	if not _mats.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = .93
		_mats[color] = mat
	mesh.material = _mats[color]
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.transform = Transform3D(axis,at)
	add_child(obj)
	if solid:
		var body := StaticBody3D.new()
		obj.add_child(body)
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		shape.shape = b
		body.add_child(shape)
	return obj

func _ramp(a:Vector3,b:Vector3,surface:=false) -> void:
	var dir := (b-a).normalized()
	var axis := Basis.looking_at(dir,Vector3.UP)
	var mid := (a+b)*.5
	var length := a.distance_to(b)
	block(mid-axis.y*.2,Vector3(5.1,.4,length+.12),"50473c",not surface,axis)
	var count := ceili(length/.45)
	for i in count:
		var pos := a.lerp(b,(i+.5)/count)
		block(pos,Vector3(5,.07,length/count-.014),["65594a","554f43","514d42"][i%3],false,axis)
		if i%9 == 0:
			for side in [-1,1]:
				block(pos+axis.x*2.38*side+Vector3.UP*2.3,Vector3(.23,5,.32),"372a20")
			block(pos+Vector3.UP*4.5,Vector3(5.3,.35,.36),"392a1f")
			var lamp := OmniLight3D.new()
			lamp.position = pos+Vector3.UP*2.3+axis.x*2
			lamp.omni_range = 5.4
			lamp.light_energy = .67 if surface else 1.25
			lamp.light_color = Color("ffac62")
			lamp.light_volumetric_fog_energy = .12
			add_child(lamp)
			block(lamp.position,Vector3(.16,.36,.16),"edb673",false)
	for side in [-1,1]:
		block(mid+axis.x*side*2.8+Vector3.UP*2.4,Vector3(.6,5.6,length+.15),"473f36",true,axis)
	block(mid+Vector3.UP*5.1-dir*(6.5 if surface else 0.0),Vector3(6,.45,length+.25-(13 if surface else 0)),"3a322c",true,axis)


func _surface() -> void:
	_ramp(Vector3(0,0,39),Vector3(0,27.7,96),true)
	# Blend the final stone tread down into the road across different terrain seeds.
	var rng := RandomNumberGenerator.new()
	rng.seed = 512
	var landing := StaticBody3D.new()
	var lip := CollisionShape3D.new()
	var ramp := ConcavePolygonShape3D.new()
	var faces := PackedVector3Array()
	# A continuous mesh avoids a vertical face exactly where the heightfield ends.
	var line := [Vector2(38.95,-.024),Vector2(95.5,27.458),Vector2(96,27.70),
		Vector2(96.6,27.82),Vector2(99,27.24)]
	for i in line.size()-1:
		var a:Vector2 = line[i]
		var b:Vector2 = line[i+1]
		var left := Vector3(-2.55,a.y,a.x)
		var right := Vector3(2.55,b.y,b.x)
		faces.append_array(PackedVector3Array([left,left+Vector3.RIGHT*5.1,right,
			left,right,right-Vector3.RIGHT*5.1]))
	ramp.backface_collision = true
	ramp.set_faces(faces)
	lip.shape = ramp
	landing.add_child(lip)
	add_child(landing)
	for i in 9:
		var z := 96.15+i*.3
		var y := 27.7+(z-96)*.2 if z<96.6 else 27.82-(z-96.6)*.242
		block(Vector3(0,y-.055,z),Vector3(5,.11,.297),"50473c",false,Basis(Vector3.RIGHT,-.2 if z<96.6 else .237))
	for s in [-1,1]:
		block(Vector3(s*3.2,27.55,88),Vector3(.72,1.38,16))
		for i in 16:
			block(Vector3(s*3.2,28.38,80.5+i),Vector3(.83,.35,.97),"766950",false)
		for i in 32:
			var h := rng.randf_range(.2,.68)
			block(Vector3(s*rng.randf_range(3.7,5.4),27.46,rng.randf_range(80,96)),Vector3(h,h*2,h*1.4),"5d5843",false,Basis(Vector3.UP,rng.randf()*PI))
		for z in [83,89,95]:
			block(Vector3(s*2.74,28.47,z),Vector3(.22,2.68,.24),"493728")
			var light := OmniLight3D.new()
			light.position = Vector3(2.35*s,29.51,z)
			light.light_color = Color("ffb66a")
			light.omni_range = 5
			light.light_energy = 2
			add_child(light)
			var glass := block(light.position,Vector3(.17,.38,.17),"ffe7b4",false) as MeshInstance3D
			var glow := glass.mesh.material as StandardMaterial3D
			glow.emission_enabled = true
			glow.emission = Color("ffb451")
			glow.emission_energy_multiplier = 3
			for y in [-.23,.23]:
				block(light.position+Vector3.UP*y,Vector3(.35,.09,.35),"302a22",false)
	block(Vector3(0,26.55,80),Vector3(6.8,3.8,.36))
	block(Vector3(0,28.5,80),Vector3(7,.44,.58),"64543e")
	# Preserve the pool outside the dry excavation. Surface water must not run across the stairs.
	var pools := get_node_or_null("../Pools") as MeshInstance3D
	if pools and pools.mesh is PlaneMesh:
		var half := (pools.mesh as PlaneMesh).size*.5
		var p := Vector2(pools.position.x,pools.position.z)
		var lo := p-half
		var hi := p+half
		var both := SurfaceTool.new()
		both.begin(Mesh.PRIMITIVE_TRIANGLES)
		for rec in [Rect2(lo.x,lo.y,half.x*2,68-lo.y),Rect2(lo.x,84,half.x*2,hi.y-84),Rect2(lo.x,68,45-lo.x,16),Rect2(51,68,hi.x-51,16)]:
			var poly := [rec.position,Vector2(rec.end.x,rec.position.y),rec.end,Vector2(rec.position.x,rec.end.y)]
			for i in [0,1,2,0,2,3]:
				var q:Vector2 = poly[i]-p
				both.set_normal(Vector3.UP)
				both.set_uv((half-q)/(2*half))
				both.add_vertex(Vector3(q.x,0,q.y))
		pools.mesh = both.commit()

func _exit_tree() -> void:
	DayNight.indoor_boxes.erase(_roof)
	_reset_camera()

func _reset_camera() -> void:
	if is_instance_valid(_cam) and _cam.environment == _air:
		_cam.environment = _old
	_cam = null

func _process(_delta:float) -> void:
	if is_instance_valid(_return_gate) and WorldState.get_flag(&"fort_hoisted",false):
		_return_gate.queue_free()
		_return_gate = null
	var cam := get_viewport().get_camera_3d()
	if cam != _cam:
		_reset_camera()
	var player := get_tree().get_first_node_in_group(&"local_player") as Node3D
	if not cam or not player or not _torch:
		return
	var here := to_local(player.global_position)
	var below := absf(here.x)<84 and here.z>-80 and here.z<87 and here.y<22
	_torch.visible = below
	if not below:
		_reset_camera()
		return
	if not DayNight.indoor_boxes.has(_roof):
		DayNight.indoor_boxes.append(_roof)
	if not _cam:
		_old = cam.environment
		_cam = cam
		cam.environment = _air
	_torch.position = here+Vector3(.3,1.75,0)
	_torch.light_energy = 1.5+.085*sin(Time.get_ticks_msec()*.018)
