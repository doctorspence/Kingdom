extends Node3D
## One fracture running diagonally through the fort. The dressings use room-local
## coordinates relative to the grates, including when streamed into the realm.
const DIR := "res://levels/sallow_mire/fort/geology/"
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var rng := RandomNumberGenerator.new()
var rock := FastNoiseLite.new()
var strata := FastNoiseLite.new()
var scans: Array[Mesh] = []
var shale: ORMMaterial3D
var limestone: ORMMaterial3D
var gravel: ORMMaterial3D
var soil: ORMMaterial3D
var chips: Array[Transform3D] = []

func _ready() -> void:
	rng.seed = 71280
	rock.seed = 551
	rock.frequency = .41
	rock.fractal_octaves = 4
	strata.seed = 1281
	strata.frequency = .132
	strata.fractal_octaves = 3
	shale = _surface("rock_face_04", .175, Color("eef4f4"))
	limestone = _surface("marble_cliff_03", .115, Color("a9b4b9"))
	gravel = _surface("rocks_ground_02", .27, Color("bcbeb5"))
	soil = _surface("rock_ground_02", .38, Color("c6bfaf"))
	for id in ["namaqualand_cliff_01","rock_face_01","rock_face_02","rock_07","rock_09"]:
		var scene := load(DIR+id+".glb") as PackedScene
		var source := scene.instantiate()
		var part := source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		scans.append(part.mesh)
		source.free()
	_crossing()
	_court()
	_side_rooms()
	_scree()

func _surface(id:String, scale_factor:float, tint:Color) -> ORMMaterial3D:
	var m := ORMMaterial3D.new()
	m.albedo_texture = load(DIR+id+("_col" if id=="rocks_ground_02" else "_diff")+"_2k.jpg")
	m.normal_enabled = true
	m.normal_texture = load(DIR+id+"_nor_gl_2k.jpg")
	m.normal_scale = 1.1
	m.orm_texture = load(DIR+id+"_arm_2k.jpg")
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 3.5
	m.uv1_scale = Vector3.ONE*scale_factor
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _place(mesh:Mesh, mat:Material, xf:Transform3D, limit:=55.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	item.transform = xf
	item.visibility_range_end = limit
	item.visibility_range_end_margin = 3
	add_child(item)
	return item

func _scan(idx:int,center:Vector3,span:Vector3,yaw:float,tilt:float,roll:float,mat:Material) -> void:
	var mesh := scans[idx]
	var bounds := mesh.get_aabb()
	var b := Basis.from_euler(Vector3(tilt,yaw,roll)).scaled_local(span/bounds.size)
	var xf := Transform3D(b,center-b*bounds.get_center())
	_place(mesh,mat,xf,66 if idx<3 else 38)
	# Bake the nonuniform scaling into the faces, leaving physics at unit scale.
	if idx<3 and center.y-span.y*.5<2.7:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(xf * mesh.get_faces())
		collider.shape = shape
		body.add_child(collider)
		add_child(body)

# Each exposed face is a continuous mesh with an eroded outline and bedding
# planes. Fade its rim into the existing work rather than leaving a straight cut.
func _face(center:Vector3,u:Vector3,v:Vector3,n:Vector3,depth:float,mat:Material,ground:=false) -> void:
	var width := ceili(u.length()/(.24 if ground else .46))
	var height := ceili(v.length()/(.24 if ground else .46))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var reverse := u.cross(v).dot(n)>0
	for row in height+1:
		for col in width+1:
			var a := float(col)/width-.5
			var b := float(row)/height-.5
			if col>0 and col<width: a+=rng.randf_range(-.31,.31)/width
			if row>0 and row<height: b+=rng.randf_range(-.31,.31)/height
			var p := center+u*a+v*b
			var grain := rock.get_noise_3dv(p)
			var bedding := strata.get_noise_3d(p.x,p.y*2.45+p.z*.29,p.z)
			var edge := 1.-maxf(absf(a),absf(b))*2.
			var amp := smoothstep(.02,.35,edge)
			var h:float
			if ground:
				var border := 1.-Vector2(a*2,b*2).length()+grain*.48+bedding*.53
				h = clampf(.16*border+grain*.063,-.105,.093)
				h = lerpf(-.11,h,smoothstep(.0,.17,edge))
			else:
				var cut := absf(sin(p.y*2.06+p.x*.41+p.z*.64+grain*.83))
				h = depth*lerpf(-.18,.58+grain*.34+bedding*.45+cut*.135,amp)
			if ground and absf(p.y)<.1 and absf(p.z)<2.04 and absf(p.x)<7.04:
				h = -.11
			st.add_vertex(u*a+v*b+n*h)
			if row>0 and col>0:
				var i := row*(width+1)+col
				var indices := [i-width-2,i-width-1,i,i,i-1,i-width-2]
				if reverse: indices.reverse()
				for j in indices: st.add_index(j)
	st.generate_normals()
	var item := _place(st.commit(),mat,Transform3D(Basis.IDENTITY,center),65)
	if not ground and n!=Vector3.DOWN:
		item.create_trimesh_collision()

func _bank(x:float,z:float,w:float,d:float,theta:float,y:=0.,coarse:=false) -> void:
	var basis := Basis(Y,theta)
	_face(Vector3(x,y,z),basis.x*w,basis.z*d,Y,.1,gravel if coarse else soil,true)
	for i in int(w*d*.65):
		var offset := Vector3(rng.randfn(0,.21)*w,0,rng.randfn(0,.22)*d)
		if absf(offset.x)>w*.48 or absf(offset.z)>d*.48: continue
		if absf(y)<.1 and absf(z+(basis*offset).z)<2.1 and absf(x+(basis*offset).x)<7.1: continue
		var size := .025+pow(rng.randf(),4)*(.35 if coarse else .16)
		var spin := Basis.from_euler(Vector3(.24,rng.randf()*TAU,rng.randf_range(-.55,.55)))
		chips.append(Transform3D(spin.scaled_local(Vector3(1.3,.74,1)*size),Vector3(x,y+.035,z)+basis*offset))

func _scree() -> void:
	# Cluster rubble by room, rather than drawing the entire fort's floor at once.
	var buckets := {}
	for pose in chips:
		var key := Vector3i(floori(pose.origin.x/24),roundi(pose.origin.y/8),floori(pose.origin.z/24))
		if not buckets.has(key): buckets[key] = []
		buckets[key].append(pose)
	var fragment := SphereMesh.new()
	fragment.radial_segments = 5
	fragment.rings = 3
	fragment.radius = .5
	fragment.height = 1
	for key in buckets:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = fragment
		mm.instance_count = buckets[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,buckets[key][i])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = shale
		inst.visibility_range_end = 28
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)
	chips.clear()


func _crossing() -> void:
	# Eastern collapse cuts across the arcade, continuing over the north gate.
	_face(Vector3(13.9,10,-10.8),Z*16,Y*25,-X,6.6,shale)
	_face(Vector3(14,15,2),Z*35,Y*16,-X,4.1,limestone)
	_face(Vector3(9.3,10,-18),X*13,Y*25,Z,5.8,shale)
	_face(Vector3(-9,11,-18),X*12,Y*26,Z,3.1,limestone)
	_face(Vector3(-14,10,9.6),Z*14,Y*27,X,5.,shale)
	_face(Vector3(14,8.6,10.5),Z*15,Y*21,-X,5.25,shale)
	_face(Vector3(1,22,-5),X*31,Z*29,-Y,5.6,shale)
	_face(Vector3(-6,22,11),X*19,Z*16,-Y,4.3,limestone)
	_face(Vector3(0,16.3,-18),X*31,Y*17,Z,5.3,limestone)
	_scan(0,Vector3(9,6,-14.8),Vector3(11,16,7),-.52,.09,.12,limestone)
	_scan(2,Vector3(11.8,8,-8.9),Vector3(10,18,7),-1.49,.06,-.09,shale)
	_scan(1,Vector3(7.6,16,-13.3),Vector3(16,12,9),-.51,1.3,.14,shale)
	_scan(0,Vector3(-11,6,9.3),Vector3(10,13,6.5),1.43,.04,.03,shale)
	_scan(2,Vector3(-9.7,9.8,-16.5),Vector3(11,22,6.2),.08,.03,-.06,limestone)
	_scan(1,Vector3(11,5.4,10.5),Vector3(11,12,6.8),-1.69,.05,.05,limestone)
	_scan(0,Vector3(-4,19,-12),Vector3(19,18,9),.35,1.35,.22,shale)
	_scan(0,Vector3(10.7,4.5,11.8),Vector3(8,11,5.2),-1.59,.15,-.04,shale)
	_bank(-6.5,9.2,14,12,.15,0,true)
	_bank(7.8,10.2,11.5,14,-.46)
	_bank(4.8,10.2,5.1,9,.2,0,true)
	_bank(2.4,6.4,6.6,4.2,.34)
	_bank(7.65,-9.8,14.8,14.3,.13,0,true)
	_bank(-8,-11,12,12,-.4)
	_bank(1.2,-6.2,6.7,4.3,.15)
	_bank(-10,.2,5,9,.0)
	_bank(10,.4,5.4,10,.0)
	for site in [Vector3(-9,0,7.3),Vector3(9.1,0,-8),Vector3(7,0,-14.3),Vector3(11,0,10.7),Vector3(-10,0,-14)]:
		_fall(site,3.0)
	_light(Vector3(-1,12,-3),Vector3(8,4,-12),Color("acc6c9"),17.0)
	_light(Vector3(-1,11,3),Vector3(-11,1,9),Color("a9b7b6"),7.3)
	_light(Vector3(2,11,4),Vector3(9,1,10),Color("b0c6bf"),8.0)
	_light(Vector3(-4,6,-6),Vector3(4,19,-10),Color("8aa6a8"),16.2)
	_light(Vector3(-5,9,0),Vector3(-8,6,-13),Color("91aead"),6.1)
	_light(Vector3(-2,7,-33),Vector3(10,1,-44),Color("9aadba"),6.2)
	_light(Vector3(4,4,-42),Vector3(-13,8,-46),Color("88999e"),5.0)

func _fall(center:Vector3,height:float) -> void:
	for j in 12:
		var a := rng.randf()*TAU
		var size := height*pow(1.-j/14.,2.)
		var pos := center+Vector3(cos(a),0,sin(a))*rng.randf_range(0,1.5)
		var span := Vector3(1.5,.84,1.25)*size
		pos.y += size*.19
		_scan(3+j%2,pos,span,a,rng.randf_range(-.3,.3),rng.randf_range(-.57,.57),limestone if j%3==0 else shale)
		if size>1.0:
			var body := StaticBody3D.new()
			body.position = pos
			body.rotation.y = a
			add_child(body)
			var col := CollisionShape3D.new()
			var hull := BoxShape3D.new()
			hull.size = span*Vector3(.71,.82,.68)
			col.shape = hull
			body.add_child(col)

func _light(origin:Vector3,target:Vector3,tint:Color,power:float) -> void:
	var light := SpotLight3D.new()
	add_child(light)
	light.position = origin
	light.look_at(to_global(target))
	light.spot_range = origin.distance_to(target)+11
	light.spot_angle = 40
	light.spot_attenuation = .65
	light.light_volumetric_fog_energy = .27
	light.light_energy = power
	light.light_color = tint
	light.spot_angle_attenuation = 1.45
	light.distance_fade_enabled = true
	light.distance_fade_begin = 33
	light.distance_fade_length = 11

func _court() -> void:
	_face(Vector3(0,22,-36),X*45,Z*30,-Y,5.8,limestone)
	_face(Vector3(12,11,-49),X*20,Y*25,Z,4.,shale)
	_face(Vector3(-20.8,10,-36),Z*30,Y*26,X,4.5,shale)
	_face(Vector3(-11.4,12,-23),X*18,Y*26,-Z,3.4,limestone)
	_scan(1,Vector3(13,8,-46.7),Vector3(15,20,6),-.24,.12,-.09,shale)
	_scan(0,Vector3(-11,9,-46.8),Vector3(15,21,6),.33,.06,-.07,limestone)
	_scan(2,Vector3(17,10,-28),Vector3(11,23,7),-1.43,.07,-.07,shale)
	_bank(-4,-38,13,16,.7,-.02,true)
	_bank(8.4,-31,14,13,.3,-.02)
	_bank(-6,-28,10,9,-.4,-.02)
	_fall(Vector3(9,0,-44.2),2.3)
	_fall(Vector3(-10,0,-28),2.7)

func _side_rooms() -> void:
	for p:Vector3 in [Vector3(-35,0,-36),Vector3(35,0,0),Vector3(-71,-8,0),Vector3(71,-8,-36),Vector3(-71,-8,-36),Vector3(35,0,-36),Vector3(-35,0,0)]:
		var h := 9. if p.y==0 else 5.
		var direction := 1 if p.z==-36 else -1
		var mat := limestone if p.x<0 else shale
		_face(p+Vector3(0,h,2*direction),X*20,Z*14,-Y,h*.225,mat)
		_face(p+Vector3(9,h*.5,6*direction),Z*6.2,Y*(h+1),-X,2.8,mat)
		_bank(p.x+3.8,p.z+5*direction,8,8,.5,p.y,true)
		_bank(p.x-3,p.z-1,7,5,.7,p.y)
	_bank(-5,-4,9,7,.6,-8)
	_bank(3,9,7,12,-.43,-8,true)
	_bank(3,32,8,10,.15,-8)
	_bank(-4.2,-39,8,6,.43,-8)
	_face(Vector3(0,-1.8,-36),X*25,Z*20,-Y,1.16,shale)
	_face(Vector3(11.9,-5,-42),Z*8,Y*8,-X,2.5,shale)
	# Narrow sections of the lower passages where the builders left the native stone.
	for a:Vector3 in [Vector3(-32,-8,0),Vector3(38,-8,-36),Vector3(-42,-8,32),Vector3(52,-8,15),Vector3(-53,-8,-21),Vector3(31,-8,32),Vector3(22,0,0)]:
		_face(a+Vector3(0,2.3,-2.5),X*15,Y*6,Z,1.1,shale)
		_face(a+Vector3(0,5,0),X*19,Z*6,-Y,.98,limestone)
		_bank(a.x,a.z-.6,13,3.5,.04,a.y)
	_face(Vector3(20.8,2.3,2.5),X*8.5,Y*6,-Z,1.2,limestone)
	_bank(19.8,2.1,8,3.6,-.2,0,true)
