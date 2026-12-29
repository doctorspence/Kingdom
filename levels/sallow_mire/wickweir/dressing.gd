extends Node3D

const BROWN := Color("74503a")
const DARK := Color("3e322a")
const BRASS := Color("d8a268")
const RUSH := Color("a59652")
const LEAF := Color("64713b")
const GOLD := Color("ff9a3d")
const COLD := Color("a4cfdb")
const MAGIC := Color("a6fb63")
var batch: Array[Transform3D] = []
var hues: Array[Color] = []
var stage: Node3D
const Bell = preload("bell.gd")
const Thorn = preload("thorn.gd")
var rng := RandomNumberGenerator.new()
var embers: Array[Transform3D] = []
var colors: Array[Color] = []
var grain := ShaderMaterial.new()
var spark := SphereMesh.new()

func _ready():
	grain.shader = preload("sapwood.gdshader")
	grain.set_shader_parameter("deck_y", global_position.y)
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.radial_segments = 6
	spark.rings = 3
	spark.material = glow
	room("Tower",Vector3(0,0,-38))
	bell()
	flush()
	room("HerbYard",Vector3(-27,0,-26),PI*.5)
	yard()
	flush()
	room("Chapel",Vector3(26,0,-52))
	chapel()
	flush()
	room("Rite",Vector3(0,0,-65))
	mother()
	flush()
	_process(0.)

func room(label:String, center:Vector3, yaw:=0.):
	rng.seed = 43
	stage = Node3D.new()
	stage.name = label
	stage.position = center
	stage.rotation.y = yaw
	add_child(stage)

# Hide distant room lights and meshes together. Physics stays enabled.

func _process(_delta:float):
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	for space in get_children():
		var radius := 34.0 if space.visible else 32.0
		space.visible = eye.global_position.distance_squared_to(space.global_position) < radius*radius

func r(a:float,b:float):
	return rng.randf_range(a,b)

func block(p:Vector3,d:Vector3,c:Color,b:=Basis.IDENTITY):
	batch.append(Transform3D(b*Basis.from_scale(d),p))
	hues.append((c*r(.68,1.21)).srgb_to_linear())

func beam(a:Vector3,b:Vector3,d:float,c:Color,h:=0.0):
	var axis:=b-a
	var up:=Vector3.FORWARD if absf(axis.normalized().y)>.97 else Vector3.UP
	block((a+b)*.5,Vector3(d,d if h==0 else h,axis.length()+d*.21),c,Basis.looking_at(axis,up))

func flush():
	var facade:=BoxMesh.new()
	facade.material=grain
	instances(facade,batch,hues)
	instances(spark,embers,colors)

func instances(mesh:Mesh, poses:Array[Transform3D], tints:Array[Color]):
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for j in poses.size():
		mm.set_instance_transform(j,poses[j])
		mm.set_instance_color(j,tints[j])
	var mi:=MultiMeshInstance3D.new()
	mi.multimesh=mm
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(mi)
	poses.clear()
	tints.clear()

func sphere(p:Vector3,d:Vector3,c:Color,energy:float):
	embers.append(Transform3D(Basis.from_scale(d),p))
	var tint := c.srgb_to_linear()*energy
	tint.a=1.
	colors.append(tint)

func light(p:Vector3,c:Color,e:float,d:float,shadow:=false):
	var l:=OmniLight3D.new()
	l.light_energy=e
	l.position=p
	l.omni_range=d
	l.omni_attenuation=1.3
	l.light_color=c
	l.shadow_enabled=shadow
	l.distance_fade_enabled=true
	l.distance_fade_begin=18 if d<3 else 24
	l.distance_fade_length=6
	l.distance_fade_shadow=14
	l.shadow_blur=2
	l.light_size=.17
	l.light_volumetric_fog_energy=.42
	stage.add_child(l)
	return l

func candles(p:Vector3,count:int):
	for i in count:
		var a:=p+Vector3(r(-.46,.46),0,r(-.34,.34))
		var h:float=r(.09,.46)
		var w:float=r(.069,.13)
		block(a+Vector3.UP*h*.5,Vector3(w,h,w),Color("dfbb84"),Basis(Vector3.UP,r(0,3)))
		sphere(a+Vector3.UP*(h+.067),Vector3(.04,.118,.04),Color("ffad43"),6.2)
	light(p+Vector3.UP*.53,GOLD,1.52,2.43)

func loop(at:Vector3,radius:float,d:float,c:Color,n:=56):
	for i in n:
		var pos:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/n)*radius
		beam(at+pos,at+pos.rotated(Vector3.UP,TAU/n),d,c,d*.27)

func foot(p:Vector3):
	var q:Vector3=p+Vector3.UP*r(2.55,3.5)
	beam(p,q,.27,DARK)
	for i in 5:
		block(q-Vector3.UP*(.55+i*.069),Vector3(.32,.041,.32),BRASS)

func herb(p:Vector3):
	for i in 17:
		var a:Vector3=p+Vector3(r(-.17,.17),r(-.065,.065),r(-.14,.14))
		var b:Vector3=p+Vector3(r(-.4,.4),r(-.94,-.45),r(-.4,.4))
		beam(a,b,.014,RUSH)
		for j in 4:
			var q:=a.lerp(b,.53+.12*j)
			beam(q,q+Vector3(r(-.11,.11),-.19,r(-.09,.09)),.073,LEAF.lerp(RUSH,r(0,.6)),.013)

func rope(a:Vector3,b:Vector3,h:float,plants:=false):
	var last:=a
	for i in range(1,25):
		var t:=i/24.
		var p:=a.lerp(b,t)-Vector3.UP*4*t*(1-t)*h
		beam(last,p,.037,BRASS)
		if i%4==2:
			if plants:
				herb(p)
			else:
				var q:Vector3=p-Vector3.UP*r(.35,1.53)
				beam(p,q,.018,RUSH)
				for j in 3:
					var direction:=Vector3.UP.rotated(Vector3.BACK,j*PI/3)
					beam(q-direction*.19,q+direction*.19,.031,BRASS)
				sphere(q,Vector3(.05,.105,.055),GOLD,2.3)
		last=p

func tree(p:Vector3,yaw:float,size:float):
	var thorn := Thorn.new()
	thorn.position=p
	thorn.rotation.y=yaw
	thorn.scale*=size
	stage.add_child(thorn)

func altar(center:Vector3,radius:float,rite:bool):
	for a in [1.,.92,.69]:
		loop(center,radius*a,.082,BRASS)
	for i in 24:
		var v:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24)
		beam(center+v*radius*.73,center+v.rotated(Vector3.UP,.072)*radius*.89,.062,BRASS,.012)
		if rite and i%2==0:
			candles(center+v*radius*1.15,6)

func particles(radius:float,shade:Color):
	for j in 165:
		var p:=Vector3(r(-radius,radius),r(.055,5.3),r(-7,3))
		sphere(p,Vector3.ONE*r(.008,.029),shade,r(.8,3.6))

func bell():
	stage.add_child(Bell.new())
	altar(Vector3.UP*.035,3.25,false)
	for s in [-1,1]:
		for j in [-6.6,-3.55,3.55,6.6]:
			var p:=Vector3(s*(4.8 if j*s > 0 else 5.7),0,j)
			beam(p,p+Vector3.UP*8.6,.41,DARK)
			candles(p-Vector3(s*.42,0,0),6)
			beam(p+Vector3.UP*3,p+Vector3.UP*5.6+Vector3(s*1.96,0,0),.31,BROWN)
		block(Vector3(s*7.8,5.,0),Vector3(4.7,.38,18),BROWN)
		rope(Vector3(s*5.7,5.5,5.6),Vector3(s*3.1,6.1,-4),1.2,true)
		rope(Vector3(s*5.,6.2,-5),Vector3(0,8.,-5),1.55)
		light(Vector3(s*6,2,-5),GOLD,4.5,9)
		light(Vector3(s*10,1.7,0),COLD,7,6)
		light(Vector3(s*1.6,1.4,-8),MAGIC,2.4,4.)
	light(Vector3(-3.3,5,3),Color("ffd898"),9,10,true)
	light(Vector3(4,6.,2),Color("9fc8d3"),6,11)
	light(Vector3(0,6,-4),COLD,12,12)
	particles(7,GOLD)

func yard():
	# Two ranks of drying racks with a continuous clear path from east to west.
	for s in [-1,1]:
		tree(Vector3(s*5.,-.26,-1),s*1.3,1.26)
		tree(Vector3(s*5.5,-.18,5.55),s*.59,.83)
		tree(Vector3(s*4.9,-.18,-6.2),s*.74,.95)
		for j in range(5):
			var p:=Vector3(s*3.,0,5-j*2.5)
			foot(p)
			if j>0 and j!=2:
				rope(p+Vector3.UP*2.35,p+Vector3.UP*2.35+Vector3.BACK*2.5,.36,true)
				for k in 10:
					beam(p+Vector3.UP*k*.085,p+Vector3.UP*k*.085+Vector3.BACK*2.53,.07,BROWN)
			candles(p-Vector3(s*.48,0,0),5)
		for i in 104:
			var pos:=Vector3(s*r(3.26,6.23),-.11,r(-7.2,7.2))
			for j in 9:
				var p:Vector3=pos+Vector3(r(-.26,.26),0,r(-.2,.2))
				var a:Vector3=p+Vector3(r(-.23,.23),r(.27,.88),r(-.19,.19))
				beam(p,a,.034,LEAF,.06)
				beam(a,a+(a-p)*.61-Vector3.UP*.22,.021,RUSH)
	rope(Vector3(-4,5,-3.5),Vector3(5,4,-4),1.29)
	light(Vector3(-2,2,2),GOLD,3.4,6,true)
	light(Vector3(1,2,-2),MAGIC,4.,6)
	light(Vector3(-3,7,0),COLD,10.,13)
	particles(4,MAGIC)

func chapel():
	# Lift both arch ends over the cross aisle. Leave the SW entry unobstructed.
	for k in [-5.,-2.6,0.,2.6,5.]:
		for s in [-1,1]:
			var raised:bool = k==0
			for i in 24:
				var a:=Vector3(s*r(4.26,4.88),.01,k+r(-.34,.34))
				var b:=Vector3(s*r(3.76,4.38),r(3.5,4.3),a.z)
				var c:=Vector3(s*r(1.76,2.14),r(5.3,6.),a.z)
				var d:=Vector3(0,r(6.52,7.36),a.z)
				if raised:
					a=a.lerp(b,.91)
				beam(a,b,.113,RUSH)
				beam(b,c,.089,RUSH)
				beam(c,d,.065,RUSH)
			if not raised:
				candles(Vector3(s*3.9,0,k),8)
			else:
				beam(Vector3(s*4,3.6,0),Vector3(s*7.85,4.4,0),.33,BROWN)
			rope(Vector3(0,6.1,k),Vector3(s*4.2,4.6,k),.5)
			if k<5 and absf(k+1.3)>2 and s==1:
				var shelf:=Vector3(s*3.58,.412,k+1.23)
				block(shelf,Vector3(1.9,.14,2.02),DARK)
				for dz in [-.77,.77]:
					block(shelf+Vector3(0,-.24,dz),Vector3(1.61,.35,.14),BROWN)
				candles(shelf+Vector3(-s*.48,.07,0),7)
	tree(Vector3(-5.15,0,-4.2),1.07,.88)
	altar(Vector3(0,.032,-1.3),2.6,true)
	light(Vector3(-3.5,3,-3.7),MAGIC,7,7,true)
	light(Vector3(0,4.7,1.3),Color("ffbe76"),6,9)
	light(Vector3(-2,1.6,.3),GOLD,3.,6)
	particles(4,Color("ffcb66"))

func mother():
	altar(Vector3.UP*.035,3.02,true)
	altar(Vector3.UP*.026,5.45,false)
	tree(Vector3(0,0,-9.2),-.55,1.25)
	for i in 12:
		var a:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
		var b:=a.rotated(Vector3.UP,TAU/12)
		var p:=a*10.15
		if p.z<7 and p.z> -9.8:
			tree(p,r(-2,2),r(.7,.94))
			candles(p*.78,11)
		rope(a*6+Vector3.UP*6,b*6+Vector3.UP*6,.84)
		beam(a*6+Vector3.UP*6,a*6+Vector3.UP*13,.067,BRASS)
		if i==0:
			for j in 3:
				loop(Vector3.UP*(6+.18*j),6-j*.14,.13,BROWN,28)
	light(Vector3(0,3.5,-5.8),Color("d97632"),11,10,true)
	light(Vector3(3,4,1.7),Color("ffb16d"),5.9,8)
	light(Vector3(-3,3,2),Color("c8b5f2"),5.7,9)
	light(Vector3(-2,3.4,-6),Color("bd3f30"),8,9)
	for s in [-1,1]:
		light(Vector3(s*6,3.,-3),Color("9d7ce1"),4.,8.)
	particles(6,Color("f7722a"))
