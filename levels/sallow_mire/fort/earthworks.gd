extends Node3D
## Decorative layer for the existing cut. Coordinates are local to the fort.
const START := Vector3(0,0,39)
const RISE := Vector3(0,27.7,57)
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var rng := RandomNumberGenerator.new()
var materials := {}
var groups := {}

func _ready() -> void:
	rng.seed = 250708
	_finish("oak","937355")
	_finish("tar","876546")
	_finish("rock","726858")
	_finish("ashlar","c5b89d")
	_finish("iron","776d63")
	_finish("cord","e0bd89")
	_finish("hide","ae5030")
	_finish("basket","d1a565")
	_dress_cut()
	_shoring()
	_gin()
	_stage(-1)
	_stage(1)
	_bake()

func _finish(key:String, tint:String) -> void:
	# Two scales of grain, bent by slow changes in the direction of the cut.
	var grain := FastNoiseLite.new()
	grain.seed = rng.randi_range(1,10000)
	grain.frequency = .071
	grain.fractal_octaves = 4
	grain.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var field := grain.get_image(256,256)
	grain.frequency = .019
	var warp := grain.get_image(256,256)
	var relief := Image.create(256,256,false,Image.FORMAT_L8)
	var wood := key=="oak" or key=="tar"
	for y in 256:
		for x in 256:
			var q := warp.get_pixel(x,y).r
			var g := field.get_pixel(x,y).r
			var value := .15 + .52*g + .33*q
			if wood:
				var fiber := field.get_pixel((x*3+int(33*q))%256,y>>2).r
				value = .19+.26*g+.21*q+.38*fiber
				if fiber<.27:
					value *= .57
			elif key=="basket" or key=="hide":
				value += .085*sin(.785*x)+.096*sin(1.57*y+PI*(x>>3))
			elif key=="cord":
				value += .143*sin(.785*x+.39*y)
			elif key=="rock" or key=="ashlar":
				value -= .21*maxf(0,1-absf(g-.312)*22)
			relief.set_pixel(x,y,Color(value,value,value))
	var m := StandardMaterial3D.new()
	relief.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(relief)
	m.albedo_color = Color(tint)
	m.roughness = .64 if key=="iron" else .89
	var bump := relief.duplicate() as Image
	bump.bump_map_to_normal_map(1.35 if wood else 2.35)
	bump.generate_mipmaps()
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(bump)
	materials[key] = m

func _item(key:String, at:Vector3, size:Vector3, basis3:=Basis.IDENTITY, shape:="box") -> void:
	var id := key+"/"+shape
	if not groups.has(id):
		groups[id] = []
	var shade := rng.randf_range(.69,1)
	groups[id].append([Transform3D(basis3.scaled_local(size),at),Color(shade,shade,shade)])

func _rod(a:Vector3,b:Vector3,d:float,key:="oak",round_bar:=false) -> void:
	var v := (b-a).normalized()
	var w := v.cross(Z if absf(v.z)<.97 else X).normalized()
	_item(key,(a+b)*.5,Vector3(d,a.distance_to(b),d),Basis(w,v,w.cross(v)),"round" if round_bar else "box")

func _bake() -> void:
	for id:String in groups:
		var geom:PrimitiveMesh
		match id.get_slice("/",1):
			"round":
				var c := CylinderMesh.new()
				c.height = 1
				c.radial_segments = 10
				c.rings = 0
				geom = c
			"chip":
				var s := SphereMesh.new()
				s.radial_segments = 6
				s.rings = 3
				s.height = 1
				geom = s
			_:
				geom = BoxMesh.new()
		var mat:StandardMaterial3D = materials[id.get_slice("/",0)].duplicate()
		mat.vertex_color_use_as_albedo = true
		geom.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = geom
		var rows:Array = groups[id]
		mm.instance_count = rows.size()
		for i in rows.size():
			mm.set_instance_transform(i,rows[i][0])
			mm.set_instance_color(i,rows[i][1])
		var obj := MultiMeshInstance3D.new()
		obj.multimesh = mm
		add_child(obj)
	groups.clear()

func _dress_cut() -> void:
	for child in get_parent().get_children():
		if not child is MeshInstance3D or not child.mesh is BoxMesh:
			continue
		var p:Vector3 = child.position
		if absf(p.x)>6 or p.z<38:
			continue
		var box:BoxMesh = child.mesh
		var tone:String = box.material.albedo_color.to_html(false)
		var kind := "ashlar"
		match tone:
			"ffe7b4","302a22":
				continue
			"edb673":
				var glass:StandardMaterial3D = box.material
				glass.emission_enabled = true
				glass.emission = Color("ffad4b")
				glass.emission_energy_multiplier = 3.0
				continue
			"5d5843":
				child.visible = false
				_item("rock",p-U*.26,box.size*Vector3(1.6,2.8,1.2),child.basis,"chip")
				continue
			"65594a","554f43","514d42","392a1f":
				child.visible = false
				_item("tar" if tone=="392a1f" else "oak",p,Vector3(box.size.z,box.size.x,box.size.y),child.basis*Basis(Z,X,U))
				continue
			"493728","372a20":
				kind = "tar"
			"473f36","564c3d","3a322c":
				kind = "rock"
		var m:StandardMaterial3D = materials[kind].duplicate()
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE*(.25 if kind=="tar" else .48)
		child.material_override = m

func _lantern(p:Vector3,side:float) -> void:
	_rod(p+U*.4-X*side*.1,p+U*.4+X*side*.49,.081,"iron")
	_rod(p+U*.19,p+U*.42,.045,"iron",true)
	for h in [-.218,.218]:
		_item("iron",p+U*h,Vector3(.32,.061,.32),Basis.IDENTITY,"round")
	for a in [-.106,.106]:
		for b in [-.106,.106]:
			_item("iron",p+Vector3(a,0,b),Vector3(.022,.42,.022))

func _shoring() -> void:
	var count := ceili(RISE.length()/.45)
	var step := RISE/count
	var axis := Basis.looking_at(RISE.normalized(),U)
	for i in range(0,count,9):
		var p := START+step*(i+.5)
		_lantern(p+U*2.3-X*2,-1)
		for side:float in [-1.,1.]:
			var post := p+X*side*2.38
			_rod(post+U*3.12,post+U*4.47-X*side*1.26,.196,"oak")
			for h in [.36,3.18,4.16]:
				_item("iron",post+U*h,Vector3(.27,.123,.356))
				_rod(post+U*h,post+U*h+Z*.21,.067,"iron",true)
			for j in 4:
				_item("cord",post+U*(3.34+j*.057),Vector3(.423,.055,.46),Basis.IDENTITY,"round")
			if i+9<count:
				_rod(post+U*.94-X*side*.14,post+U*.94-X*side*.14+step*9,.105,"tar")
				for row in 6:
					var a := post+U*(.36+row*.69)+X*side*.09
					var end := a+step*9
					_rod(a,end,.16,"tar" if row%2 else "oak")
				for j in 15:
					var scale1 := rng.randf_range(.08,.49)
					var q := post+step*rng.randf_range(.2,8.8)-X*side*rng.randf_range(.16,.76)
					_item("rock",q,Vector3(scale1,.82*scale1,scale1*1.44),Basis(U,rng.randf()*PI),"chip")
		if i%27==0:
			for j in 12:
				var a := p+Vector3(-1.74+j*.31,4.35,0)
				_rod(a,a+Vector3(.04,-rng.randf_range(.13,.62),.04),rng.randf_range(.024,.068),"cord",true)
	for j in count:
		var p := START+step*(j+.5)
		for side in [-1,1]:
			_item("iron",p+X*side*1.63+axis.y*.04,Vector3(.065,.019,.065),axis,"round")
		if j%3==1:
			_item("tar",p+axis.y*.056,Vector3(3.32,.053,.088),axis)

func _gin() -> void:
	var top := Vector3(0,33.65,91.5)
	_rod(top-X*3.96,top+X*3.96,.43,"oak")
	for s:float in [-1.,1.]:
		var shoulder := top+X*s*3.21
		_rod(shoulder-U*6.6,shoulder+U*.47,.384,"tar")
		_rod(shoulder-U*1.78,shoulder-X*s*1.76,.265)
		for d in [-1,1]:
			_rod(shoulder-U*.77,shoulder-U*5.23+Z*2.54*d,.237)
		for k in 6:
			_item("cord",shoulder-U*(.27+k*.073),Vector3(.568,.071,.568),Basis.IDENTITY,"round")
		for z in [83,89,95]:
			var lamp := Vector3(2.35*s,29.51,z)
			_rod(lamp+U*.29-X*s*.08,lamp+U*.29+X*s*.46,.083,"tar")
			_rod(lamp+U*.25,lamp+U*.32,.04,"iron")
			for a in [-.11,.11]:
				for b in [-.11,.11]:
					_item("iron",lamp+Vector3(a,0,b),Vector3(.023,.412,.023))
		for k in 15:
			var cap := Vector3(s*3.2,28.58,80.55+k)
			_item("ashlar",cap,Vector3(.86,rng.randf_range(.11,.19),.965),Basis(U,rng.randf_range(-.033,.033)))
	# Snatch block and bucket fall to the west side of the cut.
	var pulley := top-X*1.58-U*.51
	_rod(pulley-Z*.15,pulley+Z*.15,.52,"oak",true)
	for s:float in [-1.,1.]:
		var cheek := pulley+Z*.18*s
		_rod(cheek-U*.14,cheek+U*.64,.12,"iron")
	_rod(pulley-Z*.29,pulley+Z*.29,.105,"iron",true)
	_rod(pulley+U*.226,Vector3(-5.4,29.16,91.5),.054,"cord",true)
	var bail := pulley+X*.24-U*2.15
	_rod(pulley+X*.24,bail,.054,"cord",true)
	for s in [-1,1]:
		_rod(bail,bail+Z*.29*s-U*.42,.033,"iron",true)
	_rod(bail-U*.99,bail-U*.41,.595,"basket",true)
	for h in [.43,.88]:
		_rod(bail-U*h,bail-U*(h+.065),.63,"tar",true)

func _stage(s:float) -> void:
	var base := Vector3(s*5.97,28.02,90.4)
	for dx in [-1.68,1.68]:
		for dz in [-2.36,0,2.36]:
			var foot := base+Vector3(dx,0,dz)
			_rod(foot-U*4,foot+U*.16,.26,"tar",true)
		_rod(base+X*dx-Z*2.66-U*.21,base+X*dx+Z*2.66-U*.21,.27)
	for k in 17:
		var center := base+Z*((k-8)*.312)
		_item("oak",center,Vector3(.301,rng.randf_range(3.86,4.18),.164),Basis(Z,X,U))
	if s<0:
		var hub := Vector3(-5.4,29.16,91.5)
		for d in [-1,1]:
			var p:Vector3 = hub+Z*d*.66
			_rod(p-U*1.26,p+U*.23,.224)
			_rod(p,p-U*1.09-X*.94,.153)
			_rod(p-Z*.219*d,p-Z*.158*d,.69,"tar",true)
		_rod(hub-Z*.97,hub+Z*1.02,.318,"oak",true)
		for i in 15:
			var coil := hub+Z*(i*.053-.4)
			_rod(coil,coil+Z*.05,.404,"cord",true)
		for i in 4:
			var v := X.rotated(Z,i*PI/4)
			_rod(hub+Z*.92-v*.71,hub+Z*.92+v*.71,.069,"oak",true)
	# Low pitched canvas over the sorting bench.
	var roof := base-Z*1.29
	for d:float in [-1.,1.]:
		var rail := roof+X*d*1.67
		_rod(rail-U*.13,rail+U*2.67,.14,"tar")
		_rod(rail-Z*1.2+U*1.79,rail+Z*1.2+U*1.79,.106)
		for end in [-1,1]:
			var stake:Vector3 = rail+Z*end*1.2
			_rod(stake,stake+U*1.86,.108)
			_rod(stake+U*1.8,rail+U*2.53,.087)
		_item("hide",roof+U*2.165+Z*.64*d,Vector3(3.72,.038,1.54),Basis(X,.55*d))
	_rod(roof-X*1.88+U*2.55,roof+X*1.88+U*2.55,.102)
	for j in 6:
		var p := roof+Vector3(-1.1+.43*j,.09,.33)
		for k in rng.randi_range(2,5):
			_item("ashlar",p+U*(.106+.214*k),Vector3(.407,.203,.62),Basis(U,rng.randf_range(-.08,.08)))
	if s>0:
		for row in 4:
			for j in (5-row):
				var p := base+Vector3((j-2+row*.5)*.352,.266+row*.302,1.33)
				_rod(p-Z*.98,p+Z*rng.randf_range(.88,1.28),.35,"oak",true)
		for k in 2:
			var a := base+Vector3(-1.37,.083,1.1+k*.65)
			var b := a+U*1.47+X*.84
			_rod(a,b,.074,"oak",true)
			_rod(b-X*.354+U*.197,b+X*.354-U*.197,.094,"iron")
