extends Node3D

# Local coordinates place the grating at the crossing of the four passages.
var rng := RandomNumberGenerator.new()
var batches := {}
var body := StaticBody3D.new()
var masonry := Color("756a58")
var coping := Color("8a7b67")
var oxide := Color("574132")
var hemp := Color("392b20")
var shroud := Color("483127")
var shader := Shader.new()
var grain: ImageTexture

func _ready() -> void:
	rng.seed = 19493
	add_child(body)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.041
	noise.fractal_octaves = 6
	var im := noise.get_seamless_image(512,512)
	im.generate_mipmaps()
	grain = ImageTexture.create_from_image(im)
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float metal;
uniform bool fabric;
varying vec3 pos;
varying vec3 n;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 a=abs(n);
	vec2 p=a.y>max(a.x,a.z)?pos.xz:(a.x>a.z?pos.zy:pos.xy);
	float coarse=texture(grain,p*.081).r;
	float grit=texture(grain,p*.62).r;
	float fine=texture(grain,p*2.45).r;
	float stain=texture(grain,p*vec2(.19,.025)).r;
	float level=clamp(.82+(coarse-.5)*1.1+(grit-.5)*.57+(fine-.5)*.46,.22,1.5);
	if(fabric && (fine*.28+grit*.62+coarse*.1)<.32){ discard; }
	vec3 base=mix(tint,tint*vec3(.38,.50,.31),smoothstep(.52,.83,stain));
	ALBEDO=base*COLOR.rgb*level;
	METALLIC=metal;
	ROUGHNESS=clamp(.68-metal*.36+grit*.24-coarse*.21,.24,.95);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 r=cross(dy,NORMAL),s=cross(NORMAL,dx);
	float det=dot(dx,r);
	float h=grit*.011+fine*.003;
	NORMAL=normalize(NORMAL-sign(det)*(r*dFdx(h)+s*dFdy(h))/max(abs(det),.000001));
}
"""
	_flooring()
	for side in [-1,1]:
		_wall(Vector3(0,0,18*side),0,14)
		_wall(Vector3(14*side,0,0),PI/2,18)
		for z in [-15,-10,-4,5,12,16]:
			if side==1 and z in [-15,-10,12]: continue
			_pier(side*10.25,z,side==-1 and z==5)
		for x in [-3.5,3.5]:
			_pier(x,16.88*side,false,.61)
	_box(Vector3(0,22.8,0),Vector3(29,.6,37),masonry)
	for z in [-14,-9,-4,5,12]:
		_box(Vector3(0,22.03,z),Vector3(28,1.2,.93),coping)
	# A damaged gallery on corbels and a high series of transverse masonry ribs.
	for side in [-1,1]:
		for i in 36:
			if side==1 and (i<15 or i>21): continue
			var at := Vector3(side*12,9.74,i-17.5)
			if side<0 and i in range(19,26): continue
			_box(at,Vector3(4,.44,.99),coping)
			if i%4==0:
				_box(at+Vector3(.7*side,-.8,0),Vector3(2,1.4,.81),masonry)
				_box(at+Vector3(-1.6*side,.84,0),Vector3(.47,1.4,.48),coping)
			if i<16 or i>26:
				_box(at+Vector3(-1.6*side,1.57,0),Vector3(.47,.29,1.01),coping)
	for z in [-15,-10,-4,5,12,16]:
		for j in 31:
			if z<0 and j<10 and z!=-4: continue
			var arch := Basis(Vector3.BACK,(j-15)*PI/31.)
			var center := Vector3(0,10.05,z)+arch*Vector3.UP*10.23
			_box(center,Vector3(1.08,1.3,1.43),coping,arch)
			if j>1 and j<29:
				_box(center-arch*Vector3.UP*.7,Vector3(.98,.25,1.6),masonry,arch)
	_gate()
	_debris()
	_rigging()
	_light()
	_roots()
	for side in [-1,1]:
		_box(Vector3(14.4*side,6.9,0),Vector3(.65,4.7,6),masonry)
		_box(Vector3(0,6.9,18.4*side),Vector3(6,4.7,.65),masonry)
	_flush()

func _box(p:Vector3,d:Vector3,c:Color,b:=Basis.IDENTITY,kind:=0) -> void:
	var key := Vector2i(c.to_rgba32(),kind)
	if not batches.has(key):
		batches[key] = [c,[]]
	batches[key][1].append(Transform3D(b.scaled_local(d),p))

func _solid(p:Vector3,d:Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size=d
	col.shape=shape
	col.position=p
	body.add_child(col)

func _block_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Narrow bevels catch torchlight along the broken edges.
	for axis in 3:
		for side in [-1,1]:
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			var n := Vector3.ZERO
			u[(axis+1)%3]=1
			v[(axis+2)%3]=side
			n[axis]=side
			var corners := [u+v,u-v,-u-v,v-u]
			for j in [0,1,2,0,2,3]:
				st.set_normal(n)
				st.add_vertex(n*.5+corners[j]*.453)
			for j in 4:
				var f:Vector3=corners[j]
				var g:Vector3=corners[(j+1)%4]
				var ring := [n*.5+f*.453,(n+f)*.476,(n+g)*.476,n*.5+g*.453]
				for k in [0,1,2,0,2,3]:
					st.set_normal((n*2+f+g).normalized())
					st.add_vertex(ring[k])
	st.index()
	return st.commit()

func _material(c:Color) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("tint",Vector3(c.r,c.g,c.b))
	mat.set_shader_parameter("metal",.69 if c==oxide else 0.)
	mat.set_shader_parameter("fabric",c==shroud)
	return mat

func _flush() -> void:
	var cube:=_block_mesh()
	var cyl:=CylinderMesh.new()
	cyl.radial_segments=12
	cyl.height=1
	var ball:=SphereMesh.new()
	ball.radial_segments=12
	ball.rings=6
	var meshes:=[cube,cyl,ball]
	for key in batches:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=meshes[key.y]
		var data:Array=batches[key][1]
		mm.instance_count=data.size()
		for i in data.size():
			mm.set_instance_transform(i,data[i])
			var value:=rng.randf_range(.55,1.15)
			mm.set_instance_color(i,Color(value,value,value))
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=_material(batches[key][0])
		add_child(node)
	batches.clear()

func _flooring() -> void:
	for s in [-1,1]:
		_slab(Vector3(0,0,10*s),28,16)
		_slab(Vector3(10.5*s,0,0),7,4)
	_solid(Vector3(0,-.09,0),Vector3(14,.18,4))
	for i in 3:
		var x:float=(i-1)*14./3.
		for s in [-1,1]:
			_box(Vector3(x+s*2.24,-.09,0),Vector3(.177,.18,4),oxide)
			_box(Vector3(x,-.09,1.9*s),Vector3(4.33,.18,.19),oxide)
			for j in 9:
				_box(Vector3(x+s*2.24,.001,j*.46-1.84),Vector3(.064,.024,.064),oxide,Basis.IDENTITY,1)
		for j in 13:
			_box(Vector3(x+(j-6)*.33,-.083,0),Vector3(.055,.144,3.68),oxide)
		for j in 10:
			_box(Vector3(x,-.105,(j-4.5)*.37),Vector3(4.38,.15,.062),oxide)

func _slab(p:Vector3,w:float,d:float) -> void:
	_solid(p-Vector3.UP*.4,Vector3(w,.8,d))
	_box(p-Vector3.UP*.455,Vector3(w,.8,d),Color("392e24"))
	var z:float=-d/2
	while z<d/2-.001:
		var dz:=minf(rng.randf_range(.38,.85),d/2-z)
		if d/2-z-dz<.32: dz=d/2-z
		var x:float=-w/2
		while x<w/2-.001:
			var dx:=minf(rng.randf_range(.39,1.14),w/2-x)
			if w/2-x-dx<.28: dx=w/2-x
			_box(p+Vector3(x+dx/2,rng.randf_range(-.118,-.091),z+dz/2),Vector3(dx-.009,.212,dz-.009),Color("706351"),Basis(Vector3.UP,rng.randf_range(-.017,.017)))
			x+=dx
		z+=dz
func _wall(p:Vector3,angle:float,width:float) -> void:
	var b:=Basis(Vector3.UP,angle)
	for s in [-1,1]:
		_solid(p+b*Vector3(s*(width+2.5)/2,7.5,0),(b*Vector3(width-2.5,15,.68)).abs())
		for row in 75:
			var y:=.15+row*.3
			var x:=sqrt(maxf(0,9.61-pow(maxf(y-5.12,0),2)))
			while x<width-.001:
				var dx:=minf(rng.randf_range(.61,1.18),width-x)
				if width-x-dx<.36: dx=width-x
				_box(p+b*Vector3(s*(x+dx/2),y,rng.randf_range(-.034,.034)),Vector3(dx-.008,.294,.73),masonry,b)
				x+=dx
		for row in 13:
			_box(p+b*Vector3(s*2.805,.2+row*.4,0),Vector3(.61,.396,1.02),coping,b)
	for j in 25:
		var turn:=b*Basis(Vector3.BACK,(j-12)*PI/25)
		_box(p+Vector3.UP*5.2+turn*Vector3.UP*2.843,Vector3(.36,.69,1.14 if j!=12 else 1.42),coping,turn)
	_solid(p+Vector3.UP*11.35,(b*Vector3(5,7.3,.68)).abs())

func _pier(x:float,z:float,broken:bool,scale_x:=1.) -> void:
	var p:=Vector3(x,0,z)
	var d:=Vector3(2.05*scale_x,15,1.85*scale_x)
	_solid(p+Vector3.UP*7.5,d)
	for j in 75:
		var y:=j*.3+.15
		for s in [-1,1]:
			for t in [-1,1]:
				var damage:bool=broken and s==1 and t==1 and y<rng.randf_range(1.7,4.9)
				var q:=Vector3(s*.51,y,t*.46)
				if damage:
					q+=Vector3(-.4,0,-.4)
				_box(p+q*Vector3(scale_x,1,scale_x),Vector3(scale_x*rng.randf_range(1.,1.1),.298,.94*scale_x),masonry,Basis(Vector3.UP,rng.randf_range(-.025,.025)))
			for rot in [0.,PI/2]:
				var b:=Basis(Vector3.UP,rot)
				if broken and y<rng.randf_range(1.4,4.): continue
				_box(p+b*Vector3(0,y,s*scale_x),Vector3(.85*scale_x,.294,.62*scale_x),masonry,b)
	for y in [.14,.45,.64,8.9,9.17,9.56,14.33,14.74,21.85,22.27]:
		var size:=2.6 if y==.45 or y==9.17 else 2.9
		_box(p+Vector3.UP*y,Vector3(size*scale_x,.31,(size-.14)*scale_x),coping)

func _gate() -> void:
	for j in 11:
		var x:float=(j-5)*.46
		_box(Vector3(x,6.47,-18),Vector3(.153,5.76,.19),oxide)
		_box(Vector3(x,3.58,-18),Vector3(.108,.41,.108),oxide,Basis(Vector3.UP,.785))
	for j in 10:
		_box(Vector3(0,3.96+j*.51,-18),Vector3(5.04,.158,.24),oxide)

func _debris() -> void:
	for i in 710:
		var p:=Vector3(-7.3,0,5.9)
		var size:=rng.randf_range(.21,.6)
		if i<155:
			p+=Vector3(rng.randfn(.36,.78),0,rng.randfn(.22,.74))
			p.y=maxf(0,1.22-p.distance_to(Vector3(-7,0,6))*.92)*rng.randf()
		else:
			p=Vector3(rng.randfn(.68,1.3),0,rng.randf_range(2.1,14))
			if i%3==0: p.x=rng.randf_range(-7,7)
			size*=rng.randf_range(.06,.29)
		var b:=Basis.from_euler(Vector3(rng.randf_range(-.34,.49),rng.randf()*PI,rng.randf()*.69))
		_box(p+Vector3.UP*size*.16,Vector3(size,size*.55,size*.79),coping,b)
	for i in 2:
		var b:=Basis(Vector3.FORWARD,1.44 if i else .06)
		var p:=Vector3(.89+i*.39,.27,6.66+i*.38)
		var clay:=Color("985c36")
		_box(p,Vector3(.48,.56,.48),clay,b,2)
		_box(p+b*Vector3.UP*.22,Vector3(.27,.23,.27),clay,b,1)
		_box(p+b*Vector3.UP*.335,Vector3(.32,.045,.32),clay,b,1)
		_box(p+b*Vector3.UP*.359,Vector3(.24,.005,.24),Color("140e0a"),b,1)

func _line(a:Vector3,b:Vector3,w:float,c:Color) -> void:
	_box((a+b)*.5,Vector3(w,a.distance_to(b)*1.06,w),c,Basis(Quaternion(Vector3.UP,a.direction_to(b))),1)

func _rigging() -> void:
	for i in 200:
		var x:float=.1*i-10.
		var y:=6.95+.064*pow(x-2.5,2)
		var p:=Vector3(x,y,10.5)
		_line(p,Vector3(x+.1,6.95+.064*pow(x-2.4,2),10.5),.072,hemp)
		if (x>2.64 and x<5.22) or (x>1.43 and x<2.6 and rng.randf()<.48):
			var length:=rng.randf_range(.14,.58)
			if x>2.64:
				length+=.68 if x<3.91 else 1.66
			_box(p+Vector3(0,-length/2,.073*sin(x*12)),Vector3(.149,length,.025),shroud,Basis(Vector3.UP,.65*cos(x*12)))
			if i%3==0:
				_line(p,p-Vector3.UP*length*1.24,.036,hemp)
		if i in [125,143]:
			_line(p,p+Vector3.UP*9,.044,hemp)
		if x>-.95 and x<1.1:
			var length:=rng.randf_range(.32,1.61)
			_box(Vector3(x,11-length/2,10.5),Vector3(.113,length,.036),shroud)

func _light() -> void:
	for x in [-3.16,3.16,-6.53]:
		var lamp:=OmniLight3D.new()
		lamp.position=Vector3(x,1.91,-16 if x>-6 else -.94)
		lamp.light_color=Color("ffb770")
		lamp.light_energy=1.87
		lamp.omni_range=5.6
		lamp.light_volumetric_fog_energy=.32
		add_child(lamp)
	for z in [-8,1]:
		var shaft:=SpotLight3D.new()
		shaft.position=Vector3(2.1,14,z)
		shaft.rotation_degrees=Vector3(-86,0,-14)
		shaft.spot_range=26
		shaft.spot_angle=24
		shaft.light_color=Color("94cfc1")
		shaft.light_energy=2.24
		shaft.light_volumetric_fog_energy=10.0
		add_child(shaft)



# Anchor the gallery in the ground. The roots follow mortar lines until they
# reach a crack, fork at the corbels, and hang down through the lost upper bay.
func _roots() -> void:
	var bark := Color("413425")
	for side in [-1,1]:
		for start_z in [-14.4,-9.4,-4.2,5.1,11.8,15.7]:
			if side==1 and start_z in [-14.4,-9.4,11.8]: continue
			var trunk := Vector3(10.25*side,22.6,start_z)
			for i in 32:
				var phase := float(i)/32
				var next := Vector3((9.24-.61*sin(phase*PI)+.19*sin(i*.83))*side,22.4-i*.66,start_z+.45*sin(i*.68+start_z)+.77*cos(i*.17))
				_line(trunk,next,.52*(1-phase)+.04,bark)
				if i%4==2:
					var twig := next
					for j in 9:
						var shoot := twig+Vector3(rng.randf_range(-.11,.11),-.38,rng.randf_range(-.27,.27))
						_line(twig,shoot,.105-.011*j,bark)
						twig = shoot
				trunk = next
			for i in 65:
				var s := rng.randf_range(.05,.48)
				var v := Vector3(side*rng.randf_range(7.33,11.7),0,start_z+rng.randf_range(-1.6,1.6))
				_box(v,Vector3(s*1.1,s*.6,s),masonry,Basis.from_euler(Vector3(.14*i,i,.45)))
	# A collapsed excavation scaffold on the western side.
	for z in [-13.7,-8.4,-5.5]:
		for x in [-7.3,-9.1]:
			_line(Vector3(x,0,z),Vector3(x+.22,5.9,z),.24,hemp)
			_line(Vector3(x,2.6,z),Vector3(x+1,4.7,z),.155,hemp)
			for j in 6:
				_box(Vector3(x+.17,4.3+j*.067,z),Vector3(.36,.048,.36),coping)
		_box(Vector3(-8.05,4.44,z),Vector3(3.6,.28,.28),hemp)
	for i in 10:
		var z := -10+rng.randf_range(-.4,.4)
		_box(Vector3(-9.4+i*.34,4.68,z),Vector3(.32,.15,rng.randf_range(7.9,9.4)),hemp,Basis(Vector3.RIGHT,rng.randf_range(-.06,.06)))
	for side in [-1,1]:
		# Under-light from the holding cells is visible between the iron slats.
		var glow := OmniLight3D.new()
		glow.light_color = Color("ffaf67")
		glow.position = Vector3(side*3.1,-3.8,.3)
		glow.omni_range = 5.6
		glow.light_energy = 2.65
		glow.light_volumetric_fog_energy = .35
		add_child(glow)
		var shaft := SpotLight3D.new()
		add_child(shaft)
		shaft.position = Vector3(6*side,18,-6)
		shaft.look_at(to_global(Vector3(side*10.5,4,-11)))
		shaft.spot_range = 23
		shaft.spot_angle = 23
		shaft.light_energy = 5
		shaft.light_color = Color("90b2a8")
		shaft.light_volumetric_fog_energy = 1.5
