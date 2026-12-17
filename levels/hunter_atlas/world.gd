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
	mat.set_shader_parameter("relief",load("res://assets/textures/cobble/normal.jpg"))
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
		m.normal_enabled=true
		m.normal_texture=load("res://assets/textures/"+tex+"/normal.jpg")
		m.normal_scale=.68
		m.roughness=.67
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
		elif kind.begins_with("snag"):
			var variant=int(kind.substr(4))
			mesh=preload("snag.gd").new().build(variant,variant>=6)
		elif kind=="tuft":
			mesh=tuft_mesh()
		elif kind.begins_with("bough"):
			mesh=bough_mesh(int(kind.substr(5)))
		elif kind.begins_with("bole"):
			mesh=preload("snag.gd").new().conifer(int(kind.substr(4)))
		elif kind.begins_with("shale"):
			mesh=outcrop_mesh(int(kind.substr(5)))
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
	part(p-Vector3.UP*3,r*2,h+3,r*2,"wall","round")
	part(p-Vector3.UP*2,r*1.38,h+2,r*1.38,"wall","box",Vector3.ZERO,true)
	for y in [.6,h*.56,h-1.3,h-.35]:
		part(p+Vector3.UP*y,r*2.14,.28,r*2.14,"trim","round")
		part(p+Vector3.UP*(y+.28),r*2.08,.12,r*2.08,"wall","round")
	for i in 12:
		var a=i*PI/6
		var edge=Vector3(sin(a),0,cos(a))*r
		var yaw=Vector3(0,a,0)
		var q=p+edge
		part(q+Vector3.UP*(h-1.26),.38,.98,.59,"trim","box",yaw)
		if ruin and i%3!=1:
			part(q+Vector3.UP*h,.78,1.3,.7,"wall","box",yaw)
			part(q+Vector3.UP*(h+1.3),.92,.18,.84,"trim","box",yaw)
		if i%2==0:
			_lancet(q+Vector3.UP*(h-4.8),a,.89,2.42,not ruin and i%6!=4)
			if h>12:
				_lancet(q+Vector3.UP*(h*.56-3),a,.61,1.85,i%4==0 and not ruin)
		else:
			part(q-Vector3.UP,.33,h-.3,.38,"trim","box",yaw)
			part(q+Vector3.UP*.35,.61,1.25,.7,"wall","box",yaw)
	if ruin:
		return
	var top=p+Vector3.UP*h
	var height=r*3.62
	part(top,r*2.52,height*.52,r*2.52,"roof","cone")
	part(top+Vector3.UP*.4,r*2.02,height,r*2.02,"roof","cone")
	for i in 3:
		var width=r*(2.1-i*.52)
		part(top+Vector3.UP*(.43+height*.26*i),width,.13,width,"trim","round")
	_finial(top+Vector3.UP*(height+.18))
	if h>=20:
		for i in 4:
			var a=(i+.5)*PI*.5
			var q=top+Vector3(sin(a)*r,-2,cos(a)*r)
			part(q,1.25,4,1.25,"wall","round")
			part(q+Vector3.UP*1.3,1.48,.29,1.48,"trim","round")
			part(q+Vector3.UP*3.7,1.58,.31,1.58,"trim","round")
			part(q+Vector3.UP*4,1.85,4.5,1.85,"roof","cone")
			_finial(q+Vector3.UP*8.36)

func _finial(p):
	part(p,.14,1.7,.14,"trim","round")
	part(p+Vector3.UP*.34,.44,.68,.44,"trim","rock")
	part(p+Vector3.UP*1.26,.96,.11,.12,"trim")

# Glazing sits in a deep, hooded recess with a slender dividing bar.
func _lancet(p,a,w,h,lit):
	var front=Vector3(sin(a),0,cos(a))
	var side=Vector3(cos(a),0,-sin(a))
	var yaw=Vector3(0,a,0)
	part(p,w,h,.23,"roof","box",yaw)
	part(p+front*.11+Vector3.UP*.1,w*.65,h-.18,.06,"amber" if lit else "roof","box",yaw)
	part(p+front*.17,w*.09,h,.09,"trim","box",yaw)
	part(p+front*.16+Vector3.UP*(h*.71),w,.1,.12,"trim","box",yaw)
	part(p+front*.12,w*1.43,.15,.43,"trim","box",yaw)
	for s in [-1,1]:
		part(p+front*.11+side*w*.5*s,.12,h,.23,"trim","box",yaw)
		var peak=p+side*w*.27*s+Vector3.UP*(h+w*.26-.08)
		part(peak,w*.89,.16,.38,"trim","box",Vector3(0,a,-s*.81))

func portal(p):
	# Two circular arcs meet at the crown. Fill the spandrels behind the stone ribs.
	var spring=3.6
	var radius=5.0
	for s in [-1,1]:
		part(p+Vector3(3.5*s,-3,0),2,11.35,3,"wall","box",Vector3.ZERO,true)
		for i in 20:
			var x=(i+.5)*.125
			var y=spring+sqrt(radius*radius-pow(x+2.5,2))
			part(p+Vector3(s*x,y,0),.127,8.4-y,3,"wall")
		for face in [-1,1]:
			for layer in 2:
				var z=(1.52+layer*.24)*face
				var offset=.12+layer*.37
				var jamb=p+Vector3(s*(2.5+offset),0,z)
				part(jamb-Vector3.UP,.38,spring+1,.46,"trim","round")
				part(jamb-Vector3.UP,.58,1.79,.6,"wall")
				part(jamb+Vector3.UP*(spring-.23),.65,.29,.58,"wall")
				for i in 12:
					var angle=(i+.5)*PI/36
					var q=p+Vector3(s*((radius+offset)*cos(angle)-2.5),spring+(radius+offset)*sin(angle),z)
					part(q-Vector3.UP*.25,.43,.5,.49,"trim" if layer==0 else "wall","box",Vector3(0,0,s*angle))
		lamp(p+Vector3(3.12*s,0,2.48))
		for x in [1.55,3.15]:
			part(p+Vector3(s*x,8.42,1.59),.38,.91,.5,"trim")
	part(p+Vector3.UP*8.33,9,1.38,3,"wall")
	part(p+Vector3.UP*9.24,9.5,.35,4.23,"trim")
	part(p+Vector3(0,7.65,1.94),.88,1.35,.6,"trim")
	part(p+Vector3(0,8.1,2.25),.4,.4,.1,"amber","box",Vector3(0,0,PI*.25))
	for i in 7:
		var q=p+Vector3((i-3)*1.35,9.71,1.43)
		part(q,.78,1,.83,"wall")
		part(q+Vector3.UP,.96,.17,1.02,"trim")

func _rose_window(p,r):
	# Discs face the approach. Raised stone spokes divide the glass into petals.
	for layer in [["trim",2.16],["roof",1.96],["amber",1.76],["trim",.63],["amber",.38]]:
		part(p-Vector3.UP*.09,r*layer[1],.18,r*layer[1],layer[0],"round",Vector3(PI*.5,0,0))
		p+=Vector3.BACK*.07
	for i in 12:
		var a=i*PI/6
		var q=p+Vector3(cos(a),sin(a),0)*r*.59
		part(q-Vector3.UP*.07,r*.68,.14,.29,"trim","box",Vector3(0,0,a))
		for s in [-1,1]:
			var tip=q+Vector3(cos(a+s*.15),sin(a+s*.15),0)*r*.21
			part(tip-Vector3.UP*.05,r*.35,.1,.27,"trim","box",Vector3(0,0,a+s*.82))

func abbey():
	var p=spot(215,270)
	portal(p+Vector3(0,0,15))
	# High nave and closed gables above the open entrance.
	part(p+Vector3(0,8.4,13),16,7.6,1.8,"wall")
	part(p+Vector3(0,-2,-11),16,18,1,"wall","box",Vector3.ZERO,true)
	for i in 24:
		part(p+Vector3(0,16+i*.29,.95),16-i*.655,.3,24.9,"wall")
	_rose_window(p+Vector3(0,14.95,14),2.72)
	tower(p+Vector3(0,0,-14),4.1,26)
	for s in [-1,1]:
		tower(p+Vector3(s*6,0,15),2.6,17)
		tower(p+Vector3(s*10,0,-12),3.3,21 if s==1 else 24)
		part(p+Vector3(4*s,19.18,1),11.64,.64,26.7,"roof","box",Vector3(0,0,-s*.713))
		part(p+Vector3(8*s,15.6,1),1.65,.47,26,"trim")
		part(p+Vector3(8*s,6,1),1,10,24,"wall")
		# Leave the two forks through the transept open to the road.
		for z in [-9.25,6.75]:
			part(p+Vector3(s*8,-2,z),1,8,3.5 if z<0 else 12.5,"wall","box",Vector3.ZERO,true)
		for i in 5:
			var q=p+Vector3(s*9,0,11-i*5)
			part(q,1.38,14.9,1.39,"trim")
			part(q+Vector3.UP*14.9,1.85,.43,1.88,"wall")
			part(q+Vector3.UP*15.33,2.1,4.78,2.1,"roof","spire",Vector3(0,PI*.25,0))
			if i<4:
				_lancet(q+Vector3(-.5*s,8.55,-2.5),s*PI*.5,1.62,4.65,true)
		for i in 6:
			var q=p+Vector3(4*s,0,10-i*1.79)
			part(q,3.8,.49,.56,"wood")
			part(q+Vector3(0,.46,.26),3.8,.59,.13,"wood")
		_lancet(p+Vector3(s*1.35,3,-10.48),0,1.79,7,true)
		lamp(p+Vector3(3*s,0,-8))
		_abbey_parapet(s)
	part(p+Vector3(0,0,-8),4.1,1.28,1.53,"wall","box",Vector3.ZERO,true)
	part(p+Vector3(0,1.28,-8),4.56,.23,1.84,"trim")
	part(p+Vector3(0,22.94,1),.61,.46,26.88,"trim")
	_finial(p+Vector3(0,23.4,13.9))

func _abbey_parapet(s):
	var route=[Vector2(207,230),Vector2(211,234),Vector2(214,240),Vector2(215,245),Vector2(215,250),Vector2(215,254)]
	for i in route.size()-1:
		var start=route[i]+Vector2(4*s,0)
		var end=route[i+1]+Vector2(4*s,0)
		var yaw=Vector3(0,-atan2(end.x-start.x,end.y-start.y),0)
		var q=spot(start.x,start.y)
		part(q-Vector3.UP*1.5,1.2,2.98,1.2,"wall")
		part(q+Vector3.UP*1.48,1.45,.24,1.45,"trim")
		if i%2==0:
			lamp(q+Vector3.UP*.47)
		var steps=ceili(start.distance_to(end))
		for j in steps:
			var v=start.lerp(end,(j+.5)/steps)
			q=spot(v.x,v.y)
			part(q-Vector3.UP*2,.78,3,.99,"wall","box",yaw)
			part(q+Vector3.UP,.98,.22,1.07,"trim","box",yaw)


func house(p,h,style=0):
	# A stone ground storey carries the overhanging timber frame.
	var rise=[4.1,5.4,3.7,4.8][style%4]
	var finish=["limewash","plaster","ochre"][style%3]
	var slate="slate" if style%3 else "roof"
	var side=1 if style%2 else -1
	part(p-Vector3.UP*2,6.6,5.24,6.6,"wall","box",Vector3.ZERO,true)
	part(p+Vector3.UP*3.2,7,h-3.2,7,finish,"box",Vector3.ZERO,true)
	for j in [.05,3.15,h-.25]:
		var width=6.92 if j<1 else 7.42
		part(p+Vector3.UP*j,width,.28,width,"trim" if j<1 else "wood")
	for i in 24:
		part(p+Vector3.UP*(h+i*rise/24.),7*(1-i/24.),rise/24.,7,finish)
	var pitch=atan2(rise,3.5)
	var length=4.24/cos(pitch)
	for s in [-1,1]:
		var tilt=Vector3(0,0,-s*pitch)
		var roof=p+Vector3(s*2.12,h+rise*(1-2.12/3.5),0)
		part(roof,length+.18,.32,8.5,slate,"box",tilt)
		for z in [-4.24,4.24]:
			part(roof+Vector3(0,-.12,z),length+.34,.4,.2,"wood","box",tilt)
		for j in 8:
			var x=(j+.85)*.53
			part(p+Vector3(x*s,h+rise*(1-x/3.5)+.36,0),.18,.09,8.38,slate,"box",tilt)
		part(p+Vector3(0,h,s*3.54),.23,rise,.22,"wood")
		for x in [-1.37,1.37]:
			part(p+Vector3(x,h,s*3.54),.15,rise*.62,.15,"wood")
		var crest=p+Vector3(0,h+rise,s*4.17)
		part(crest,.18,1.04,.18,"iron")
		part(crest+Vector3.UP*.9,.35,.69,.35,"iron","spire")
		casement(p+Vector3(0,h+.33,s*3.56),0,"honey" if s==side else "iron")
	part(p+Vector3.UP*(h+rise),.46,.44,8.7,"wood")
	var chimney=p+Vector3(2*side,h,-1.45)
	part(chimney,.88,rise+.85,.95,"wall")
	for y in [.26,.76]:
		part(chimney+Vector3.UP*(rise+y),1.08,.22,1.15,"trim")
	for i in [-.21,.21]:
		part(chimney+Vector3(i,rise+.95,0),.32,.5,.32,"trim","round")
	for face in 4:
		var a=PI*.5*face
		var out=Vector3(sin(a),0,cos(a))
		var along=Vector3(cos(a),0,-sin(a))
		var rot=Vector3(0,a,0)
		var lower=p+out*3.33
		var upper=p+out*3.54
		for x in [-3.45,-1.05,1.05,3.45]:
			part(upper+along*x+Vector3.UP*3.22,.21,h-3.22,.21,"wood","box",rot)
			part(lower+along*x*.94,.22,3.23,.22,"wood","box",rot)
		for s in [-1,1]:
			var bay=upper+along*s*2.23
			part(bay+Vector3.UP*3.42,2.48,.14,.13,"wood","box",Vector3(0,a,s*.36))
			part(bay+Vector3.UP*4,2.35,.16,.21,"wood","box",rot)
			var lit=(face+s+style+3)%3
			casement(bay+Vector3.UP*4.16,a,["iron","honey","amber"][lit])
			casement(lower+along*s*2.1+Vector3.UP*1.08,a,"amber" if lit!=2 else "iron")
			part(lower+along*s*2.93+Vector3.UP*1.1,.43,1.33,.14,"planks","box",rot)
		if face%2==0:
			part(lower,1.69,2.78,.19,"iron")
			part(lower+out*.09,1.35,2.54,.13,"planks")
			for y in [.48,2.13]:
				part(lower+out*.17+Vector3.UP*y,1.34,.09,.05,"iron")
			part(lower+out*.2+Vector3(.46,1.17,0),.12,.12,.13,"honey","rock")
			part(lower+out*.46,2,.17,1.1,"trim")
		if face==style%2 or (face==3 and style%3==1):
			var deck=upper+out*.63+Vector3.UP*3.24
			part(deck,5.6,.24,1.73,"planks","box",rot)
			part(deck+out*.82+Vector3.UP*1.16,5.66,.14,.16,"wood","box",rot)
			for n in 15:
				part(deck+out*.82+along*(n-7)*.39+Vector3.UP*.24,.1,.97,.1,"wood")
			for s in [-1,1]:
				var end=deck+along*2.72*s
				part(end+Vector3.UP*1.16,.15,.14,1.73,"wood","box",rot)
				limb(end+out*.8,end-out*.96-Vector3.UP*1.16,.23)
			part(upper+Vector3.UP*3.48,1.62,2.36,.16,"planks","box",rot)
	# A hanging iron lantern by the door, clear of the balcony.
	var hook=p+Vector3(-1,2.96,3.85)
	part(hook,.1,.1,1.26,"iron")
	var lantern=hook+Vector3(0,-.91,.48)
	part(lantern,.32,.52,.32,"honey")
	for y in [-.05,.51]:
		part(lantern+Vector3.UP*y,.48,.08,.48,"iron")
	for x in [-.17,.17]:
		for z in [-.17,.17]:
			part(lantern+Vector3(x,0,z),.04,.53,.04,"iron")
	part(lantern+Vector3.UP*.59,.73,.37,.73,"iron","spire",Vector3(0,.785,0))
	if style%3!=1:
		cask(p+Vector3(2.83,0,3.94))
		cask(p+Vector3(2.06,0,4.33))

func casement(p,a,glass):
	var rot=Vector3(0,a,0)
	var out=Vector3(sin(a),0,cos(a))
	var along=Vector3(cos(a),0,-sin(a))
	part(p,1.32,1.54,.13,"wood","box",rot)
	part(p+out*.078+Vector3.UP*.12,1.07,1.28,.07,glass,"box",rot)
	for x in [-.19,.19]:
		part(p+out*.13+along*x+Vector3.UP*.1,.055,1.32,.065,"iron","box",rot)
	part(p+out*.13+Vector3.UP*.93,1.13,.08,.07,"iron","box",rot)
	part(p,1.53,.12,.42,"wood","box",rot)

func cask(p):
	part(p,.79,1.01,.79,"planks","round")
	for y in [.05,.74,.95]:
		part(p+Vector3.UP*y,.84,.064,.84,"iron","round")

func village_materials():
	material("honey","ffbf69","",.85)
	material("iron","292330")
	material("slate","535465","thatch")
	material("planks","a97d58","planks")
	material("limewash","dbbd98","plaster")
	material("ochre","ac7957","plaster")

func village():
	# The taller hall backs onto the square. Leave gaps for both diagonal roads.
	for row in [[86,162,6.2,2],[95,162,7.35,1],[115,161,6.25,0],[125,163,7,3],
			[86,182,6.1,4],[97,192,6.42,5],[113,195,7.8,7],[123,181,6.5,2],[132,177,7,6]]:
		house(spot(row[0],row[1]),row[2],row[3])
	tower(spot(105,192),3.3,16)
	for y in [157,167,178,188]:
		lamp(spot(101,y))
		lamp(spot(109,y))
	for x in [84,94,117,128]:
		lamp(spot(x,171))
	# Market canopies and trestles facing the approach.
	for s in [-1,1]:
		var p=spot(105+s*7.45,168-s)
		for x in [-2,2]:
			part(p+Vector3(x,0,0),.14,3.28,.14,"wood")
			part(p+Vector3(x,0,1.92),.14,2.64,.14,"wood")
			part(p+Vector3(x,2.87,.95),.17,.17,2.65,"wood","box",Vector3(.32,0,0))
		for i in 9:
			var fabric="canvas" if i%2 else "ochre"
			var q=p+Vector3((i-4)*.52,0,.95)
			part(q+Vector3.UP*3,.52,.11,2.85,fabric,"box",Vector3(.32,0,0))
			part(q+Vector3(0,2.27,1.34),.52,.34,.08,fabric)
		part(p+Vector3(0,0,1.54),3.95,.89,.8,"wood")
		part(p+Vector3(0,.89,1.54),4.35,.13,1,"planks")
		for n in 13:
			var jar=p+Vector3(n*.23-1.35,1.02,1.57+.12*sin(n))
			part(jar,.21,.27,.21,"canvas" if n%3 else "trim","rock")
			part(jar+Vector3.UP*.19,.09,.17,.09,"trim","round")
		cask(p+Vector3(2.6*s,0,1.25))
		cask(p+Vector3(2.75*s,0,.3))

func candle(p,h):
	part(p,.09,h,.09,"limewash","round")
	part(p+Vector3.UP*h,.067,.17,.067,"honey","cone")

func grave(p,style):
	var yaw=rng.randf_range(-.29,.29)
	var rot=Vector3(0,yaw,rng.randf_range(-.2,.2))
	var basis=Basis.from_euler(rot)
	var up=basis.y
	var face=basis.z
	var h=rng.randf_range(.89,1.53)
	part(p+Vector3(0,-.04,.85),1.12,.22,2.12,"earth","rock",Vector3(0,yaw,0))
	part(p-Vector3.UP*.14,1.19,.38,.83,"trim","box",Vector3(0,yaw,0))
	var foot=p+Vector3.UP*.22
	if style==0:
		part(foot,1.04,.35,.71,"wall")
		part(foot+Vector3.UP*.33,.84,.13,.61,"trim")
		part(foot+up*(h*.5+.34)-Vector3.UP*h*.5,.27,h,.31,"wall","box",rot)
		part(foot+up*(h+.02),.99,.24,.33,"wall","box",rot)
	else:
		part(foot+up*h*.5-Vector3.UP*h*.5,.84,h,.32,"wall","box",rot)
		if style==1:
			part(foot+up*h-Vector3.UP*.38,.84,.75,.31,"wall","rock",rot)
		else:
			part(foot+up*h,.96,.15,.42,"trim","box",rot)
			part(foot+up*(h+.12),1.1,.48,.61,"wall","spire",Vector3(0,yaw+.785,rot.z))
		var seal=foot+up*(h-.31)+face*.168
		part(seal-Vector3.UP*.23,.07,.46,.05,"iron","box",rot)
		part(seal+up*.066,.32,.064,.055,"iron","box",rot)
		for i in 3:
			part(seal-up*(.36+.093*i),.43-.07*i,.032,.03,"trim","box",rot)
	if style==2:
		candle(foot+Vector3(.43,0,.27),.22)
		candle(foot+Vector3(.29,0,.31),.13)

func cemetery():
	material("earth","59483a","dirt_dark")
	for s in [-1,1]:
		# Each rail ends before the footpath through the enclosure.
		for i in 7:
			var pillar=spot(170+s*12,211+i*3)
			part(pillar-Vector3.UP,.77,3.1,.77,"wall")
			for h in [.12,1.79,2.1]:
				part(pillar+Vector3.UP*h,.92,.18,.92,"trim")
			part(pillar+Vector3.UP*2.27,1.24,.82,1.24,"wall","spire",Vector3(0,.785,0))
			if i==6 or (s==-1 and i in [1,2]) or (s==1 and i in [3,4]):
				continue
			var rail=pillar+Vector3(0,0,-1.5)
			part(rail-Vector3.UP*.62,.47,1.12,3,"wall")
			for y in [.51,1.52]:
				part(rail+Vector3.UP*y,.13,.1,3,"iron")
			for j in 7:
				var post=rail+Vector3(0,.41,j*.34-1.02)
				var height=1.3+abs(j-3)*.085
				part(post,.07,height,.07,"iron")
				part(post+Vector3.UP*height,.23,.39,.23,"iron","spire")
		for i in 4:
			for j in 5:
				var x=170+s*(2.87+i*2.35)+rng.randf_range(-.28,.28)
				var y=213.65+j*3.71+rng.randf_range(-.42,.42)
				var k=roundi((360-y)/STEP)*N+roundi(x/STEP)
				if data[k+3*CELLS]>1.48:
					grave(spot(x,y),(i+2*j+int(s>0))%4)
		lamp(spot(170+2.3*s,213))
		lamp(spot(170+2.3*s,226))
		bare(spot(170+s*8,217),1.18)
		bare(spot(170+s*11,228),1.5)
		# Leaning gateposts frame the view from the south.
		var gate=spot(170+s*3.32,215)
		var lean=Vector3(0,0,s*.06)
		part(gate-Vector3.UP*.4,1.12,4.57,1.12,"wall","box",lean)
		for y in [0,.54,3.61,4.11]:
			part(gate+Vector3(-.06*s*(y-1.85),y,0),1.37,.24,1.37,"trim","box",lean)
		var cap=gate+Vector3(-s*.15,4.29,0)
		part(cap,1.96,1.32,1.96,"slate","spire",Vector3(0,.785,0))
		part(cap+Vector3.UP*1.2,.14,1.16,.14,"iron")
		part(cap+Vector3.UP*1.9,.73,.11,.12,"iron")
		for i in 4:
			candle(gate+Vector3(s*(i*.18-.2),.75,.61),.11+.05*i)
	# Set worn stones into the path through the gate.
	for i in 27:
		for j in 3:
			var x=169+j+.09*sin(i*3+j)
			var y=211+i*.64+.045*cos(j*5+i)
			part(spot(x,y)-Vector3.UP*.127,.95,.15,.61,"trim" if (i+j)%5 else "wall","box",Vector3(0,.052*sin(i+j),0))
	# A crooked iron arch with a central diamond and a hanging light.
	var arch=spot(170,215)
	for s in [-1,1]:
		part(arch+Vector3(s*1.5,4.18,0),3.45,.17,.21,"iron","box",Vector3(0,0,-s*.39))
		for i in 7:
			var x=.5+i*.34
			part(arch+Vector3(s*x,4.85-.41*x,0),.09,.66,.1,"iron")
			part(arch+Vector3(s*x,5.48-.41*x,0),.21,.32,.21,"iron","spire")
	part(arch+Vector3.UP*4.85,.73,.73,.17,"trim","box",Vector3(0,0,.785))
	part(arch+Vector3.UP*4.05,.05,.83,.05,"iron")
	part(arch+Vector3.UP*3.46,.34,.55,.34,"amber")
	part(arch+Vector3.UP*3.99,.85,.41,.85,"iron","spire",Vector3(0,.785,0))
	part(arch+Vector3.UP*3.4,.48,.09,.48,"iron")
	for x in [-.17,.17]:
		for z in [-.17,.17]:
			part(arch+Vector3(x,3.46,z),.042,.55,.042,"iron")

func _shelter(p,cloth):
	var fabric=SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	var weave=mats[cloth].duplicate()
	weave.cull_mode=BaseMaterial3D.CULL_DISABLED
	fabric.set_material(weave)
	for s in [-1,1]:
		# Each panel dips between the ridge and the pegged hem.
		for j in 12:
			var edges=[]
			for k in [j,j+1]:
				var z=-2.1+.35*k
				var sag=sin(PI*k/12.0)
				edges.append([Vector3(0,2.62-.09*sag,z),
					Vector3(s*(.91+.045*cos(k*PI)),1.22-.16*sag,z),
					Vector3(s*2.1,-.12,z)])
			for row in 2:
				for v in [edges[0][row],edges[1][row],edges[1][row+1],
						edges[1][row+1],edges[0][row+1],edges[0][row]]:
					fabric.add_vertex(v)
		for v in [Vector3(0,2.62,-2.1),Vector3(2.1*s,-.12,-2.1),Vector3(0,-.12,-2.1),
				Vector3(0,2.62,2.1),Vector3(2.1*s,-.12,2.1),Vector3(1.12*s,.13,2.22)]:
			fabric.add_vertex(v)
		part(p+Vector3(0,-.2,s*2.09),.12,2.88,.12,"wood","round")
		for z in [-2,0,2]:
			part(p+Vector3(s*2.08,-.18,z),.085,.54,.085,"wood","round",Vector3(0,0,-s*.24))
	fabric.generate_normals()
	var skin=MeshInstance3D.new()
	skin.mesh=fabric.commit()
	skin.position=p
	add_child(skin)
	part(p+Vector3.UP*2.46,.13,.13,4.78,"wood")
	part(p+Vector3(.45,.04,0),.92,.13,2,"roof")
	part(p+Vector3(.45,-.14,-.9),.32,.94,.32,"ochre","round",Vector3(0,0,PI/2))

func _cloister(x,side):
	for i in 5:
		var p=Vector3(x,20,-90-3.5*i)
		var broken=side<0 and i==2
		part(p-Vector3.UP*.42,1.58,.75,1.58,"trim","box",Vector3.ZERO,true)
		for j in (3 if broken else 10):
			part(p+Vector3.UP*(.33+j*.49),1.03,.484,1.03,"wall","round")
		if broken:
			part(p+Vector3(-1.24,-.1,.3),1.08,.91,1.08,"wall","round",Vector3(.32,0,.51))
			continue
		part(p+Vector3.UP*5.21,1.27,.28,1.27,"trim","round")
		part(p+Vector3.UP*5.49,1.46,.31,1.46,"wall")
		for s in [-1,1]:
			var neighbor=i-s
			if neighbor<0 or neighbor>4:
				continue
			var count=2 if side<0 and neighbor==2 else 9
			for k in count:
				# Two intersecting circular arcs form the pointed opening.
				var a=(k+.5)*PI/27
				var mid=p+Vector3(0,5.8+3.5*sin(a),s*3.5*(1-cos(a)))
				part(mid-Vector3.UP*.21,.91,.42,.56,"wall" if k%3 else "trim","box",Vector3(s*a,0,0))
				part(mid+Vector3(0,-.21+.24*sin(a),-s*.24*cos(a)),1.06,.42,.11,"trim","box",Vector3(s*a,0,0))
			if s==-1 and count==9:
				part(p+Vector3(0,8.55,-1.75),1.1,.52,.52,"trim")
				part(p+Vector3(0,9.07,-1.75),.69,1.1,.69,"stone","spire")

func landmarks():
	village_materials()
	abbey()
	portal(spot(180,5))
	tower(spot(89,327),3.2,13)
	for i in 3:
		_shelter(spot(48+i*6,284.6),["canvas","limewash","ochre"][i])
	cask(spot(51,282))
	cask(spot(50.48,281.27))
	var fire=spot(52,279)
	part(fire,.95,.07,.95,"iron","round")
	for k in 11:
		var a=TAU*k/11
		part(fire+Vector3(.58*cos(a),-.05,.58*sin(a)),.33,.23+.05*cos(k*4),.31,"stone","rock")
		part(fire+Vector3(.22*cos(a),.12,.22*sin(a)),.18,.42+.19*cos(k*2),.21,"amber","cone",Vector3(.18,a,.19))
	for k in 4:
		part(fire+Vector3.UP*(.05+.055*k),.87,.12,.12,"bark","box",Vector3(0,k*1.31,.18))
	var flames=OmniLight3D.new()
	flames.position=fire+Vector3.UP*.85
	flames.light_color=Color("ff973e")
	flames.omni_range=5
	flames.light_energy=3
	add_child(flames)
	lamp(spot(58,281))
	village()
	cemetery()
	for s in [-1,1]:
		tower(spot(310+s*8,325),3.1,12+s*4,true)
		for i in 5:
			part(spot(310+s*9,312+i*2.5)-Vector3.UP,1.2,rng.randf_range(3,8),2.55,"wall","box",Vector3.ZERO,true)
		_cloister(295+s*5,s)
	tower(spot(300,103),2.1,10,true)
	portal(spot(310,312))
	tower(spot(31,104),2.6,9)
	house(spot(44,99),6)
	lamp(spot(35,97))
	# A timber footbridge over the lower reach of the Hollow.
	for i in 54:
		part(Vector3(153+i*.8,1.63,-105),.78,.35,3.8,"planks","box",Vector3.ZERO,true)
		if i%5==0:
			for s in [-1,1]:
				part(Vector3(153+i*.8,-.2,-105+s*1.84),.32,3.1,.32,"wood")
				if i<50:
					part(Vector3(155+i*.8,2.64,-105+s*1.84),4.1,.17,.15,"planks")
				if i%20==0:
					part(Vector3(153+i*.8,2.9,-105+s*1.84),.23,.4,.23,"honey")
					part(Vector3(153+i*.8,3.3,-105+s*1.84),.5,.32,.5,"iron","spire")
	part(Vector3(180,1.18,-180),360,.07,360,"water")

func wilds():
	var spray=fir_spray()
	for id in ["pine","fir"]:
		var mat=mats[id]
		mat.albedo_texture=spray
		mat.albedo_color=Color("35533d" if id=="pine" else "54704c")
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold=.33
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
			outcrop(p,r,i)
		elif p.y<4:
			if i%4==0:
				bare(p,r)
		elif (x>250 and y>160) or i%2==0:
			var h=r*rng.randf_range(10.2,14.5)
			var w=r*rng.randf_range(4.3,6.3)
			var yaw=rng.randf()*TAU
			var style=i%7
			var key="snag:bole"+str(style)
			if not batches.has(key):
				batches[key]=[]
			var transform=Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3(r,h/12.,r))
			batches[key].append(Transform3D(transform,p))
			part(p+Vector3.UP*h*.10,w,h*.9,w,"pine" if i%5<2 else "fir","bough"+str(style),Vector3(0,yaw,0))
			tree_collision(p,.225*r)
		elif i%5==1:
			bare(p,r*.8)
		else:
			var width=2.3*r
			part(p-Vector3.UP*.16,width,1.6*r,width,"fir","bough7",Vector3(0,rng.randf()*TAU,0))
	ridgeline()

# Two eroded ranges wrap around the map. Sample in world coordinates for a seamless join.
func ridgeline():
	var noise=FastNoiseLite.new()
	noise.seed=177
	noise.frequency=.0045
	noise.fractal_octaves=4
	noise.fractal_gain=.42
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=512
	for layer in 2:
		var last=[]
		for row in 12:
			var line=[]
			var slope=float(row)/11
			for i in count:
				var a=i*TAU/count
				var d=Vector3(sin(a),0,cos(a))
				var ridge=noise.get_noise_2d(d.x*320,layer*800+d.z*320)
				var p=d*(262+layer*124+slope*(135+ridge*30))
				var relief=noise.get_noise_2d(p.x*2.3+457,p.z*2.3)
				var summit=43+layer*38+ridge*(38+layer*18)
				p.y=lerpf(-16,summit,smoothstep(0.0,1.0,slope))+relief*12
				line.append(p+Vector3(180,0,-180))
			if row:
				for i in count:
					var j=(i+1)%count
					for point in [last[i],last[j],line[i],last[j],line[j],line[i]]:
						st.add_vertex(point)
			last=line
	st.generate_normals()
	var peaks=MeshInstance3D.new()
	peaks.mesh=st.commit()
	peaks.material_override=mats.stone
	peaks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(peaks)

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
	env.fog_density=.006
	env.fog_sky_affect=.12
	env.fog_height=6
	env.fog_height_density=.045
	env.glow_enabled=true
	env.glow_intensity=1.1
	env.ssao_enabled=true
	env.ssao_radius=1.6
	env.ssao_intensity=2.1
	env.adjustment_enabled=true
	env.adjustment_contrast=1.06
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	cam.environment=env
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-39,-32,0)
	light.light_color=Color("91d7ff")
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
	rain.amount=3400
	rain.lifetime=1.15
	rain.visibility_aabb=AABB(Vector3(-15,-32,-15),Vector3(30,35,30))
	var drop=BoxMesh.new()
	drop.size=Vector3(.007,.57,.007)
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
	material("snag","c9b49c","bark")
	mats.snag.uv1_triplanar=false
	mats.snag.uv1_scale=Vector3.ONE
	mats.snag.vertex_color_use_as_albedo=true
	mats.snag.normal_scale=1.2
	material("amber","ff923b","",1.25)
	mats.water=ShaderMaterial.new()
	mats.water.shader=preload("water.gdshader")
	var waves=NoiseTexture2D.new()
	waves.seamless=true
	waves.as_normal_map=true
	waves.bump_strength=3.0
	var swell=FastNoiseLite.new()
	swell.frequency=.046
	swell.fractal_octaves=3
	waves.noise=swell
	mats.water.set_shader_parameter("waves",waves)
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
			KEY_F8:
				rain.emitting=not rain.emitting
				cam.environment.sky.sky_material.set_shader_parameter("storm",float(rain.emitting))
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
		if "--trees" in OS.get_cmdline_user_args():
			cam.global_position=spot(170,219)+Vector3.UP*1.65
			cam.look_at(spot(178,217)+Vector3.UP*3.6)
			for frame in 8:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].path_join("cemetery-tree.png"))
		toggle_chart()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].path_join("elevations.png"))
	var args=OS.get_cmdline_user_args()
	if "--routes" in args:
		var paths=JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--routes")+1]))
		var query=PhysicsShapeQueryParameters3D.new()
		query.shape=player.get_child(0).shape
		var last_shape=-1
		var hits=0
		var total=0
		for path in paths:
			for uv in path:
				var pos=spot(uv[0],uv[1])
				query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*1.1)
				var results=get_world_3d().direct_space_state.intersect_shape(query)
				for result in results:
					if result.collider==body:
						if hits<1 or last_shape!=result.shape:
							print("Blocked ",uv," at ",body.get_child(result.shape).position)
						last_shape=result.shape
						hits+=1
						break
				total+=1
		print("Road obstacles ",hits," / ",total)
		bad+=hits
	print("Survey failures ",bad)
	get_tree().quit(bad)


# Uneven lower skirts and alternating tips break up the conifer silhouettes.
func tree_collision(p,r):
	var c=CollisionShape3D.new()
	c.shape=CylinderShape3D.new()
	c.shape.radius=r
	c.shape.height=4.8
	c.position=p+Vector3.UP*1.95
	body.add_child(c)

func bough_mesh(style):
	var random=RandomNumberGenerator.new()
	random.seed=156+style
	var bush=style==7
	var density=45 if bush else 98+style*6
	var skirt=.0 if bush else .04*(style%4)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each batch shares a crown. Stagger individual sprays around a tapering leader.
	for i in density:
		var t=float(i)/density
		var a=i*2.39996+random.randf_range(-.28,.28)
		var outward=Vector3(sin(a),0,cos(a))
		var side=Vector3(cos(a),0,-sin(a))
		var envelope=pow(1.-t,.57+style*.058)*(.75+.25*smoothstep(0.,.22,t))
		var length=(.52*envelope+.019)*random.randf_range(.61,1.12)
		var root=Vector3.UP*lerpf(-.45 if bush else -.34+skirt,.49,t)
		var droop=random.randf_range(.15,.42) if not bush else -.19
		var tip=root+outward*length+Vector3.UP*(.019-length*droop)
		var mid=root.lerp(tip,.57)+Vector3.UP*length*.042
		var width=side*(length*.35+.011)
		var edge=Vector3.DOWN*length*.14
		var points=[root-width*.49+edge,root,root+width*.49+edge,mid-width+edge,mid,mid+width+edge,
			tip-width*.46+edge,tip,tip+width*.46+edge]
		var shade=random.randf_range(.53,1.)*lerpf(.76,1.,t)
		for idx in [0,1,3,1,4,3,1,2,4,2,5,4,3,4,6,4,7,6,4,5,7,5,8,7]:
			var uv=Vector2((idx%3)*.5,floorf(idx/3.)*.5)
			var light=shade*lerpf(.34,1.,uv.y)
			st.set_uv(uv)
			st.set_color(Color(light,light,light))
			st.add_vertex(points[idx])
	st.generate_normals()
	st.index()
	return st.commit()

# Draw one evergreen spray at startup. Mipmaps keep fine needles together at a distance.
func fir_spray():
	var img=Image.create(128,192,false,Image.FORMAT_RGBA8)
	img.fill(Color(.67,.8,.74,0))
	for y in 188:
		img.fill_rect(Rect2i(62,y,4,1),Color("958879"))
	for i in 48:
		var sign_x=1 if i%2 else -1
		var start=Vector2(64,i*3.5)
		var span=rng.randf_range(32,51)*pow(1.-i/50.,.55)
		var delta=Vector2(sign_x*span,minf(177-start.y,rng.randf_range(19,41)))
		for j in 22:
			var base=start+delta*(j/22.)
			var needle=Vector2(sign_x*rng.randf_range(-3,9),rng.randf_range(7,15))
			var lum=rng.randf_range(.46,.87)+j*.006
			var tint=Color(lum*.93,lum,lum*.92)
			for n in 12:
				var point=base+needle*(n/12.)
				img.fill_rect(Rect2i(int(point.x)-1,int(point.y),3,2),tint)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func tuft_mesh():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var a=i*2.4
		var d=Vector3(sin(a),0,cos(a))
		var span=Vector3(cos(a),0,-sin(a))*rng.randf_range(.011,.025)
		var root=d*rng.randf_range(.02,.36)-Vector3.UP*.5
		var mid=root+d*.08+Vector3.UP*rng.randf_range(.22,.46)
		var tip=mid+d*rng.randf_range(.05,.33)+Vector3.UP*rng.randf_range(.14,.52)
		var points=[root-span,root+span,mid-span*.68,mid+span*.68,tip]
		var shade=rng.randf_range(.52,1.)
		for idx in [0,1,2,2,1,3,2,3,4]:
			var light=shade*[.24,.24,.69,.69,1.][idx]
			st.set_color(Color(light,light,light))
			st.set_normal(Vector3.UP)
			st.add_vertex(points[idx])
	st.index()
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
	tree_collision(p,.29*r)
	var close=abs(p.x-170)<13 and abs(p.z+220)<12
	var variant=(6+int(p.x>170)+2*int(p.z< -220)) if close else absi(hash(p))%6
	var key="snag:snag"+str(variant)
	if not batches.has(key):
		batches[key]=[]
	var yaw=fposmod(p.x*3.75+p.z,TAU)
	batches[key].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*r),p))
	# Keep the same random stream for subsequent landmark and forest placements.
	for i in 5:
		rng.randf()

func undergrowth():
	material("sedge","769050")
	mats.reed.albedo_color=Color("43805b")
	for id in ["sedge","reed"]:
		mats[id].vertex_color_use_as_albedo=true
		mats[id].cull_mode=BaseMaterial3D.CULL_DISABLED
	var patches=FastNoiseLite.new()
	patches.frequency=.081
	for i in 49000:
		var x=rng.randf_range(1,359)
		var y=rng.randf_range(1,359)
		var k=roundi((360-y)/STEP)*N+roundi(x/STEP)
		if data[k+CELLS]>.2 or data[k+2*CELLS]>.2 or data[k]<1.18:
			continue
		if abs(x-170)<2 and abs(y-219)<12:
			continue
		if Vector2(x-105,y-175).length()<27 or Vector2(x-215,y-270).length()<21:
			continue
		var cover=patches.get_noise_2d(x,y)
		if cover<-.3 and i%4:
			continue
		var h=rng.randf_range(.18,.6)*(1.+cover*.63)
		if data[k]<2.4:
			h*=1.8
		var w=rng.randf_range(.66,1.46)
		part(spot(x,y)-Vector3.UP*.08,w,h,w,"sedge" if cover>.34 else "reed","tuft",Vector3(0,rng.randf()*TAU,0))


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


# Four uneven cross sections with chipped corners and a sloping fracture plane.
func outcrop_mesh(variant):
	var rand=RandomNumberGenerator.new()
	rand.seed=31509+variant
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline=[Vector2(-.5,-.31),Vector2(-.32,-.5),Vector2(.26,-.48),
		Vector2(.49,-.23),Vector2(.48,.33),Vector2(.24,.5),Vector2(-.36,.43),Vector2(-.5,.18)]
	var sections=[]
	var tilt=rand.randf_range(-.55,.55)
	var shear=rand.randf_range(-.24,.24)
	for layer in [[-.52,.83],[-.08,1.0],[.27,.91],[.43,.62]]:
		var ring=[]
		for point in outline:
			var q=point*layer[1]*rand.randf_range(.82,1.16)
			ring.append(Vector3(q.x+layer[0]*shear,layer[0]+q.x*tilt+rand.randf_range(-.07,.07),q.y))
		sections.append(ring)
	for j in 8:
		var k=(j+1)%8
		for i in 3:
			var a=sections[i]
			var b=sections[i+1]
			for v in [a[j],a[k],b[j],b[j],a[k],b[k]]:
				mesh.add_vertex(v)
		for v in [sections[3][j],sections[3][k],Vector3(.43*shear,.46,0),
				sections[0][k],sections[0][j],Vector3(0,-.54,0)]:
			mesh.add_vertex(v)
	mesh.generate_normals()
	return mesh.commit()

func outcrop(p,r,seed_id):
	var rand=RandomNumberGenerator.new()
	rand.seed=9475+seed_id
	var angle=rand.randf_range(-PI,PI)
	var strike=Vector3(cos(angle),0,-sin(angle))
	var height=r*rand.randf_range(1.25,3.3)
	for j in rand.randi_range(2,5):
		var scale_factor=1.0 if j==0 else rand.randf_range(.18,.63)
		var q=p if j==0 else p+strike*(1 if j%2 else -1)*r*rand.randf_range(1.05,1.92)
		q.z+=rand.randf_range(-.55,.55)*r
		q.y=ground(q.x,-q.z)-height*scale_factor*.4
		part(q,rand.randf_range(2.4,3.9)*r*scale_factor,height*scale_factor,
			r*rand.randf_range(1.22,2.38)*scale_factor,"stone","shale"+str(rand.randi_range(0,11)),
			Vector3(rand.randf_range(-.22,.22),angle+rand.randf_range(-.22,.22),.17))
