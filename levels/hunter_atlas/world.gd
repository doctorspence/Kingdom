extends Node3D

const N = 505
const CELLS = N*N
const STEP = 360.0/(N-1)
const SITES = [
	["Hunter's Ridge",85,325,40,45],["Ridge Camp",55,280,27,32],
	["Blackthorn Abbey",215,270,24,30],["Cemetery Hill",170,220,17,22],
	["Witch-Hunter Settlement",105,175,9,15],["Blackwood Forest",305,225,18,30],
	["Old Keep Ruins",310,320,30,36],["Drowned Mire",25,190,0,4],
	["Marshwatch Outpost",35,100,5,9],["The Hollow",200,105,0,6],
	["Forgotten Monastery",295,95,16,23],["Southern Exit",180,0,7,12]]
const VIEWS = [[85,309],[55,265],[207,226],[170,210],[105,154],[294,213],
	[298,304],[35,177],[47,90],[194,119],[282,82],[180,2]]
var data = FileAccess.get_file_as_bytes("res://levels/hunter_atlas/survey.f32").to_float32_array()
var rng = RandomNumberGenerator.new()
var body = StaticBody3D.new()
var player = CharacterBody3D.new()
var cam = Camera3D.new()
var label = Label.new()
var mats = {}
var batches = {}
var site = 11
var rain = GPUParticles3D.new()

func ground(x,y):
	var a = clampf(x/STEP,0,503.99999)
	var b = clampf((360-y)/STEP,0,503.99999)
	var k = int(b)*N+int(a)
	return lerpf(lerpf(data[k],data[k+1],a-int(a)),lerpf(data[k+N],data[k+N+1],a-int(a)),b-int(b))

func spot(x,y):
	return Vector3(x,ground(x,y),-y)

func terrain():
	var pts = PackedVector3Array()
	var colors = PackedColorArray()
	var normals = PackedVector3Array()
	var faces = PackedInt32Array()
	for j in N:
		for i in N:
			var k = j*N+i
			pts.append(Vector3(i*STEP,data[k],j*STEP-360))
			colors.append(Color(data[k+CELLS],data[k+2*CELLS],0))
			normals.append(Vector3(data[k-int(i>0)]-data[k+int(i<504)],2*STEP,
				data[k-N*int(j>0)]-data[k+N*int(j<504)]).normalized())
			if i<504 and j<504:
				faces.append_array(PackedInt32Array([k,k+1,k+N,k+N,k+1,k+N+1]))
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=faces
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat = ShaderMaterial.new()
	mat.shader=preload("ground.gdshader")
	for key in ["grass","stone","mud","road"]:
		var folder = {"stone":"cliff","road":"cobble"}.get(key,key)
		mat.set_shader_parameter(key,load("res://assets/textures/"+folder+"/color.jpg"))
	var land = MeshInstance3D.new()
	land.mesh=mesh
	land.material_override=mat
	add_child(land)
	var shape = HeightMapShape3D.new()
	shape.map_width=N
	shape.map_depth=N
	var floor_body = StaticBody3D.new()
	add_child(floor_body)
	floor_body.position=Vector3(180,0,-180)
	floor_body.scale=Vector3.ONE*STEP
	var scaled=data.slice(0,CELLS)
	for i in CELLS:
		scaled[i]/=STEP
	var collider=CollisionShape3D.new()
	collider.shape=shape
	shape.map_data=scaled
	floor_body.add_child(collider)

func material(id,tint,tex="",glow=0.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	if tex:
		m.albedo_texture=load("res://assets/textures/"+tex+"/color.jpg")
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*.38
	if glow:
		m.emission_enabled=true
		m.emission=Color(tint)
		m.emission_energy_multiplier=glow
	mats[id]=m

# All pieces are measured from their base. Batch by material and silhouette.
func part(p,w,h,d,id,kind="box",rot=Vector3.ZERO,solid=false):
	var key=id+":"+kind
	if not batches.has(key):
		batches[key]=[]
	var basis=Basis.from_euler(rot)
	var center=p+Vector3.UP*h*.5
	batches[key].append(Transform3D(basis*Basis.from_scale(Vector3(w,h,d)),center))
	if solid:
		var c=CollisionShape3D.new()
		c.shape=BoxShape3D.new()
		c.shape.size=Vector3(w,h,d)
		c.transform=Transform3D(basis,center)
		body.add_child(c)

func flush():
	for key in batches:
		var kind=key.split(":")[1]
		var mesh
		if kind=="box":
			mesh=BoxMesh.new()
		elif kind=="bough":
			mesh=bough_mesh()
		elif kind=="rock":
			mesh=SphereMesh.new()
			mesh.height=1
			mesh.radial_segments=7
			mesh.rings=4
		else:
			mesh=CylinderMesh.new()
			mesh.radial_segments=4 if kind=="spire" else 12
			mesh.height=1
			mesh.top_radius=.5 if kind=="round" else 0.
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[key][i])
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		inst.material_override=mats[key.split(":")[0]]
		add_child(inst)
	batches.clear()

func lamp(p):
	part(p,.13,2.5,.13,"wood")
	part(p+Vector3.UP*2.4,.38,.62,.38,"amber")
	for a in [-.19,.19]:
		for b in [-.19,.19]:
			part(p+Vector3(a,2.36,b),.05,.67,.05,"wood")
	part(p+Vector3.UP*2.32,.52,.09,.52,"wood")
	part(p+Vector3.UP*3,.8,.46,.8,"roof","spire")
	var light=OmniLight3D.new()
	light.position=p+Vector3.UP*2.65
	light.light_color=Color("ffab56")
	light.light_energy=2.1
	light.omni_range=8
	light.distance_fade_enabled=true
	light.distance_fade_begin=38
	add_child(light)

func tower(p,r,h,ruin=false):
	part(p-Vector3.UP*2,r*2,h+2,r*2,"wall","round")
	part(p,r*1.65,h,r*1.65,"wall","box",Vector3.ZERO,true)
	for z in [0,h*.57,h-.7]:
		part(p+Vector3.UP*z,r*2.22,.55,r*2.22,"trim","round")
	for i in 12:
		var a=i*PI/6
		var edge=Vector3(sin(a),0,cos(a))*r
		if ruin and i%3!=1:
			part(p+edge*.93+Vector3.UP*h,.78,1.3,.7,"wall","box",Vector3(0,a,0))
		if i%2==0:
			part(p+edge+Vector3.UP*(h-4),.44,1.85,.14,"amber" if not ruin else "roof","box",Vector3(0,a,0))
	if not ruin:
		part(p+Vector3.UP*h,r*2.55,r*3.8,r*2.55,"roof","cone")
		part(p+Vector3.UP*(h+r*3.7),.17,1.9,.17,"trim")
		part(p+Vector3.UP*(h+r*3.7+1),1.2,.16,.17,"trim")

func portal(p):
	for s in [-1,1]:
		part(p+Vector3(3.5*s,-2,0),2,10,3,"wall","box",Vector3.ZERO,true)
		part(p+Vector3(s*1.4,5.4,0),4,.7,3,"trim","box",Vector3(0,0,-s*.73))
		lamp(p+Vector3(3*s,0,2))
	part(p+Vector3.UP*7.6,9,2,3,"wall")
	for i in 6:
		part(p+Vector3(i*1.6-4,9.6,0),.9,1,.95,"trim")

func abbey():
	var p=spot(215,270)
	portal(p+Vector3(0,0,15))
	for s in [-1,1]:
		tower(p+Vector3(s*6,0,15),2.6,13)
		tower(p+Vector3(s*9,0,-9),3.3,20 if s==1 else 24)
		part(p+Vector3(8*s,-2,0),1,15,22,"wall","box",Vector3.ZERO,true)
		for i in 5:
			var q=p+Vector3(8.7*s,0,9-i*4.5)
			part(q,1.1,14,1.3,"trim")
			part(q+Vector3.UP*14,2,4,2,"roof","cone")
		for i in 3:
			part(p+Vector3(s*(1.6+i*1.6),8,11),.76,4,.25,"amber")
		part(p+Vector3(4*s,15.6,0),10,.65,23,"roof","box",Vector3(0,0,-s*.68))
	part(p+Vector3(0,-1,-11),16,15,1,"wall","box",Vector3.ZERO,true)
	tower(p+Vector3(0,0,-14),4.1,25)
	for i in 7:
		for s in [-1,1]:
			part(p+Vector3(4*s,0,8-i*2.7),4,1,.6,"wood")
	for a in [[203,224],[211,237],[215,248]]:
		for side in [-1,1]:
			lamp(spot(a[0]+4*side,a[1]))


func house(p,h):
	part(p-Vector3.UP*2,7,h+2,7,"plaster","box",Vector3.ZERO,true)
	for j in [0,3.2,h-.35]:
		part(p+Vector3.UP*j,7.4,.32,7.4,"wood")
	for s in [-1,1]:
		part(p+Vector3(s*1.95,h+1.7,0),5.9,.42,8.4,"roof","box",Vector3(0,0,-s*.78))
		for i in [-3.48,-1.18,1.18,3.48]:
			part(p+Vector3(i,0,s*3.55),.21,h,.22,"wood")
			part(p+Vector3(s*3.55,0,i),.22,h,.21,"wood")
		for i in [-2.3,2.3]:
			for z in [1.25,4.55]:
				part(p+Vector3(i,z+.51,s*3.56),1.35,.1,.17,"wood")
				part(p+Vector3(s*3.56,z+.51,i),.17,.1,1.35,"wood")
				for k in [-.29,.29]:
					part(p+Vector3(i+k,z,s*3.54),.36,1.12,.1,"amber" if s*i>0 or z<2 else "roof")
					part(p+Vector3(s*3.54,z,i+k),.1,1.12,.36,"amber" if s*i<0 or z>2 else "roof")
		part(p+Vector3(0,3.15,s*4.2),5,.26,1.5,"wood")
		for j in 11:
			part(p+Vector3(j*.48-2.4,3.4,s*4.87),.09,.92,.09,"wood")
		part(p+Vector3(0,4.28,s*4.87),5,.12,.14,"wood")
		part(p+Vector3(0,0,s*3.56),1.65,2.65,.2,"wood")
	for i in 12:
		part(p+Vector3(0,h+i*.3,0),7-i*.58,.32,7,"plaster")
	part(p+Vector3(2,h,1),.88,4.7,.85,"wall")

func landmarks():
	abbey()
	portal(spot(180,5))
	tower(spot(89,327),3.2,13)
	for i in 3:
		var q=spot(48+i*6,285)
		part(q,7,4,7,"canvas","spire",Vector3(0,.785,0))
	lamp(spot(58,281))
	for pair in [[86,162],[96,162],[115,161],[125,166],[88,183],[97,186],[113,186],[123,181],[131,175]]:
		house(spot(pair[0],pair[1]),rng.randf_range(6,8))
	tower(spot(105,192),3.3,16)
	for y in [155,167,178,188]:
		lamp(spot(101,y))
		lamp(spot(109,y))
	for x in [84,94,117,128]:
		lamp(spot(x,171))
	# Broken enclosure with a stepped line of graves on either side of the trail.
	for s in [-1,1]:
		for i in 7:
			part(spot(170+s*12,211+i*3)-Vector3.UP,.8,2.4,.8,"trim")
			for j in 5:
				part(spot(170+s*12,211+i*3+j*.55),.09,1.7,.09,"wood")
		for i in 4:
			for j in 5:
				var p=spot(170+s*(2.5+i*2.45),212+j*3.7+rng.randf())
				var angle=Vector3(0,rng.randf_range(-.3,.3),rng.randf_range(-.22,.22))
				part(p,.95,.24,.65,"trim")
				part(p,.63,1.5,.32,"wall","box",angle)
				if (i+j)%3==0:
					part(p+Vector3.UP*1.4,.16,.86,.17,"trim")
					part(p+Vector3.UP*1.91,.7,.15,.18,"trim")
		lamp(spot(170+2*s,211))
		lamp(spot(170+2*s,226))
		bare(spot(170+s*8,217),1.18)
		bare(spot(170+s*11,228),1.5)
	for s in [-1,1]:
		tower(spot(310+s*8,325),3.1,12+s*4,true)
		for i in 5:
			part(spot(310+s*9,312+i*2.5)-Vector3.UP,1.2,rng.randf_range(3,8),2.55,"wall","box",Vector3.ZERO,true)
		for i in 5:
			var p=spot(295+s*5,88+i*3.5)
			part(p,1.3,6,1.3,"wall","round")
			if i<4:
				for side in [-1,1]:
					part(p+Vector3(0,6.15,-1.75+side*.87),1,.7,2.5,"trim","box",Vector3(side*.72,0,0))
	tower(spot(300,103),2.1,10,true)
	portal(spot(310,312))
	tower(spot(31,104),2.6,9)
	house(spot(40,106),6)
	lamp(spot(35,97))
	# A timber footbridge over the lower reach of the Hollow.
	for i in 54:
		part(Vector3(153+i*.8,1.63,-105),.82,.35,3.8,"wood","box",Vector3.ZERO,true)
		if i%5==0:
			for s in [-1,1]:
				part(Vector3(153+i*.8,-.2,-105+s*1.84),.32,3.1,.32,"wood")
	part(Vector3(180,1.18,-180),360,.07,360,"water")

func wilds():
	for i in 5300:
		var x=rng.randf_range(1,359)
		var y=rng.randf_range(1,359)
		var k=roundi((360-y)/STEP)*N+roundi(x/STEP)
		var p=spot(x,y)
		if data[k+3*CELLS]<4.2:
			continue
		var clear=false
		for j in SITES.size():
			var a=SITES[j]
			if Vector2(x-a[1],y-a[2]).length() < [10,12,26,16,30,3,15,3,12,4,13,8][j]:
				clear=true
				break
		if (151<x and x<198 and abs(y-105)<3) or clear or Vector2(x-215,y-228).length()<7 or Vector2(x-194,y-119).length()<4:
			continue
		var r=rng.randf_range(.42,1.35)
		if i%3==0 or abs(data[k+1]-data[k-1])>.95:
			part(p-Vector3.UP*r,3*r,2.4*r,2.8*r,"stone","rock",Vector3(r,.7*r,r))
		elif p.y<4:
			if i%4==0:
				bare(p,r)
		elif x>250 and y>160 or i%2==0:
			part(p-Vector3.UP,.4*r,9*r,.4*r,"bark","round")
			for j in 7:
				var w=(4.6-.47*j)*r
				part(p+Vector3.UP*(1.3+j*1.18)*r,w,(4.6-j*.23)*r,w,"pine" if j%2 else "fir","bough",Vector3(.05,j*2+r,.06))
		else:
			for j in 6:
				part(p+Vector3(rng.randf_range(-1,1),-.2,rng.randf_range(-1,1)),.55,r,.55,"fir","cone")
	# Silhouettes beyond the surveyed square.
	for i in 120:
		var a=i*TAU/120
		var d=rng.randf_range(315,450)
		part(Vector3(180+sin(a)*d,-25,-180+cos(a)*d),170,rng.randf_range(75,165),140,"stone","spire",Vector3(.13,a,.23))

func atmosphere():
	var env=Environment.new()
	var sky=Sky.new()
	var shader=ShaderMaterial.new()
	shader.shader=preload("sky.gdshader")
	sky.sky_material=shader
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("7289c6")
	env.ambient_light_energy=.48
	env.fog_enabled=true
	env.fog_light_color=Color("35446a")
	env.fog_density=.0048
	env.fog_sky_affect=.12
	env.fog_height=4
	env.fog_height_density=.08
	env.glow_enabled=true
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	cam.environment=env
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-39,-32,0)
	light.light_color=Color("accbff")
	light.light_energy=.61
	light.shadow_enabled=true
	light.directional_shadow_max_distance=105
	add_child(light)
	var pm=ParticleProcessMaterial.new()
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents=Vector3(14,0,14)
	pm.direction=Vector3(.08,-1,0)
	pm.spread=1
	pm.initial_velocity_min=19
	pm.initial_velocity_max=21
	rain.process_material=pm
	rain.amount=2700
	rain.lifetime=1.15
	rain.visibility_aabb=AABB(Vector3(-15,-32,-15),Vector3(30,35,30))
	var drop=BoxMesh.new()
	drop.size=Vector3(.009,.42,.009)
	drop.material=mats.rain
	rain.draw_pass_1=drop
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func _ready():
	rng.seed=2085
	add_child(body)
	material("wall","878799","stonewall")
	material("stone","9396a2","cliff")
	material("trim","686375","stonewall")
	material("wood","614335","wood")
	material("plaster","83766b","plaster")
	material("roof","393451","thatch")
	material("canvas","98543c","plaster")
	material("reed","345235")
	material("pine","09241f")
	material("fir","11382c")
	material("bark","634a44","bark")
	material("amber","ff923b","",1.25)
	material("water","164052")
	mats.water.roughness=.13
	material("rain","c2d8ff")
	mats.rain.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mats.rain.albedo_color.a=.27
	terrain()
	landmarks()
	wilds()
	undergrowth()
	flush()
	add_child(player)
	var shape=CollisionShape3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.36
	shape.shape.height=1.8
	player.add_child(shape)
	player.floor_snap_length=.5
	player.add_child(cam)
	cam.position.y=.76
	cam.far=700
	cam.current=true
	atmosphere()
	var ui=CanvasLayer.new()
	add_child(ui)
	ui.add_child(label)
	ui.add_child(chart)
	chart.hide()
	chart.draw.connect(draw_chart)
	label.position=Vector2(28,26)
	label.add_theme_color_override("font_color",Color("ffdfa0"))
	label.add_theme_constant_override("outline_size",5)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	visit(11)
	if "--survey" in OS.get_cmdline_user_args():
		check()

func visit(index):
	site=wrapi(index,0,12)
	var v=VIEWS[site]
	player.position=spot(v[0],v[1])+Vector3.UP*1.06
	player.velocity=Vector3.ZERO
	var a=SITES[site]
	player.rotation.y=atan2(v[0]-a[1],a[2]-v[1]) if site!=11 else 0.
	cam.rotation.x=.31 if site in [0,2,6,8,10] else .07
	label.text="WITCH-HUNTER    /    "+a[0]+"    ·    Page Up / Down to travel    ·    M map    ·    F8 rain    ·    Esc mouse"

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x*.002)
		cam.rotation.x=clampf(cam.rotation.x-event.relative.y*.002,-1.48,1.48)
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_M: toggle_chart()
			KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			KEY_PAGEUP: visit(site-1)
			KEY_PAGEDOWN: visit(site+1)
			KEY_F8: rain.emitting=not rain.emitting
	if event is InputEventMouseButton:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _physics_process(dt):
	if chart.visible:
		chart.queue_redraw()
	var dir=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var speed=player.basis*dir.normalized()*(9 if Input.is_key_pressed(KEY_SHIFT) else 5)
	player.velocity.x=speed.x
	player.velocity.z=speed.z
	player.velocity.y=5 if player.is_on_floor() and Input.is_key_pressed(KEY_SPACE) else player.velocity.y-16*dt
	player.move_and_slide()
	player.position.x=clampf(player.position.x,1,359)
	player.position.z=clampf(player.position.z,-359,-1)
	rain.position=player.position+Vector3.UP*13

func check():
	var bad=0
	label.hide()
	for i in 12:
		visit(i)
		for frame in 24:
			await get_tree().physics_frame
		var a=SITES[i]
		var h=ground(a[1],a[2])
		var gap=player.position.y-.9-ground(player.position.x,-player.position.z)
		print(a[0]," elevation ",h," landing error ",gap)
		if not player.is_on_floor() or abs(gap)>.35 or h<a[3] or h>a[4]:
			bad+=1
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].path_join("survey%d.png"%i))
	if DisplayServer.get_name()!="headless":
		toggle_chart()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].path_join("elevations.png"))
	print("Survey failures ",bad)
	get_tree().quit(bad)


# Uneven lower skirts and alternating tips break up the conifer silhouettes.
func bough_mesh():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var a=i*TAU/32
		var b=(i+1)*TAU/32
		var r=.38+.12*cos(i*PI)+.053*sin(7*a)
		var t=.38-.12*cos(i*PI)+.053*sin(7*b)
		var p=Vector3(r*sin(a),-.41+.09*sin(5*a),r*cos(a))
		var q=Vector3(t*sin(b),-.41+.09*sin(5*b),t*cos(b))
		for v in [p,Vector3(.03,.5,0),q,q,Vector3(0,-.18,0),p]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func limb(p,q,r):
	var axis=(q-p).normalized()
	var cross=axis.cross(Vector3.FORWARD).normalized()
	var basis=Basis(cross,axis,cross.cross(axis))
	var key="wood:round"
	if not batches.has(key):
		batches[key]=[]
	batches[key].append(Transform3D(basis*Basis.from_scale(Vector3(r,p.distance_to(q),r)),(p+q)/2))

func bare(p,r):
	var bend=p+Vector3(.36,3.3,.16)*r
	limb(p-Vector3.UP,bend,.65*r)
	var fork=bend+Vector3(-.65,2,.1)*r
	limb(bend,fork,.43*r)
	for j in 5:
		var root=bend if j%2 else fork
		var direction=Vector3(sin(j*2.4),.36+rng.randf(),cos(j*2.4))
		var end=root+direction*r*1.85
		limb(root,end,.24*r)
		limb(end,end+Vector3(-.4,1.75,.43)*r,.13*r)
		limb(end,end+direction.rotated(Vector3.UP,.6)*r,.1*r)

func undergrowth():
	for i in 23000:
		var x=rng.randf_range(1,359)
		var y=rng.randf_range(1,359)
		var k=roundi((360-y)/STEP)*N+roundi(x/STEP)
		if data[k+CELLS]>.2 or data[k+2*CELLS]>.2 or data[k]<1.18:
			continue
		if Vector2(x-105,y-175).length()<27 or Vector2(x-215,y-270).length()<21:
			continue
		var r=rng.randf_range(.23,.65)
		for j in 4:
			var q=spot(x+rng.randf()*r,y+rng.randf()*r)
			part(q-Vector3.UP*.08,.12,r,.13,"reed","spire",Vector3(.2,j,(j-2)*.26))


var chart=Control.new()
var relief: ImageTexture

func toggle_chart():
	chart.visible=not chart.visible
	if not chart.visible:
		return
	if relief==null:
		var img=Image.create(N,N,false,Image.FORMAT_RGB8)
		var ramp=Gradient.new()
		ramp.offsets=PackedFloat32Array([0,.088,.177,.355,.511,.666,.888,1])
		ramp.colors=PackedColorArray([Color("043354"),Color("086887"),Color("208272"),
			Color("406925"),Color("93921e"),Color("e69a20"),Color("b44214"),Color("841b19")])
		for j in N:
			for i in N:
				var k=j*N+i
				var col=ramp.sample(data[k]/45.)
				var shade=clampf(.88+(data[k]-data[maxi(0,k-N-1)])*.31,.42,1.22)
				if int(data[k]/2)!=int(data[maxi(0,k-N)]/2):
					shade*=.72
				col=col*shade
				col=col.lerp(Color("ffe1aa"),maxf(data[k+CELLS],.72*data[k+CELLS*2]))
				img.set_pixel(i,j,col)
		relief=ImageTexture.create_from_image(img)
	chart.queue_redraw()

func draw_chart():
	var size=get_viewport().get_visible_rect().size
	var side=minf(size.y*.88,size.x*.6)
	var origin=Vector2(size.x*.36,(size.y-side)*.5)
	var font=ThemeDB.fallback_font
	var fs=maxi(11,int(side*.027))
	chart.draw_rect(Rect2(Vector2.ZERO,size),Color("100e13f9"))
	chart.draw_texture_rect(relief,Rect2(origin,Vector2.ONE*side),false)
	var gold=Color("edc784")
	var left=Vector2(size.x*.036,origin.y+side*.055)
	chart.draw_string(font,left,"WITCH-HUNTER",0,-1,int(fs*1.4),gold)
	chart.draw_string(font,left+Vector2(0,side*.06),"360 × 360 m    /    North ↑    /    0–45 m",0,-1,fs,Color.WHITE)
	for i in SITES.size():
		var a=SITES[i]
		var pt=origin+Vector2(a[1],360-a[2])*side/360.
		chart.draw_circle(pt,fs*.8,Color("161314"))
		chart.draw_string(font,pt+Vector2(-fs,fs*.34),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,fs*2,fs,gold)
		var row=left+Vector2(0,side*(.16+i*.06))
		chart.draw_string(font,row,str(i+1)+"   "+a[0],0,-1,fs,Color.WHITE)
		chart.draw_string(font,row+Vector2(size.x*.237,0),"%.1f m"%ground(a[1],a[2]),0,-1,fs,gold)
	chart.draw_string(font,left+Vector2(0,side*.93),"M   Close     /     White ring   Your position",0,-1,fs,gold)
	chart.draw_arc(origin+Vector2(player.position.x,360+player.position.z)*side/360.,fs,0,TAU,40,Color.WHITE,2,true)

