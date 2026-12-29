extends Node3D

var rng := RandomNumberGenerator.new()
var solid := StaticBody3D.new()
var groups := {}
var relief := SurfaceTool.new()
var noise := NoiseTexture2D.new()
const ASH := Color("#827e70")
const LIME := Color("#b3ab99")
const SHALE := Color("#4c504b")
const WOOD := Color("#634f39")
const EAGLE := Vector3(3,0,-2)

func _ready() -> void:
	rng.seed = 8562
	var n := FastNoiseLite.new()
	n.frequency = .024
	n.fractal_octaves = 7
	n.fractal_gain = .66
	noise.noise = n
	noise.seamless = true
	noise.width = 512
	noise.height = 512
	add_child(solid)
	relief.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bird()
	_hall()
	_portico()
	_details()
	_light()
	var sculpture := MeshInstance3D.new()
	sculpture.mesh = relief.commit()
	sculpture.material_override = _material()
	add_child(sculpture)
	for key in groups:
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.use_colors = true
		if key == "round":
			var shaft := CylinderMesh.new()
			shaft.top_radius = .47
			shaft.bottom_radius = .5
			shaft.height = 1
			shaft.radial_segments = 12
			shaft.rings = 1
			mesh.mesh = shaft
		else:
			var cube := BoxMesh.new()
			if key == "rock":
				cube.subdivide_width = 6
				cube.subdivide_height = 7
				cube.subdivide_depth = 6
			mesh.mesh = cube
		mesh.instance_count = groups[key].size()
		for i in mesh.instance_count:
			mesh.set_instance_transform(i,groups[key][i][0])
			mesh.set_instance_color(i,groups[key][i][1])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mesh
		inst.material_override = _material()
		add_child(inst)

func _material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 pos;
varying vec3 norm;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	norm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (length(MODEL_MATRIX[1].xyz) > 1.1) {
		float erosion = textureLod(grain,pos.xy*.21 + pos.z*.163,0.).r-.5;
		VERTEX *= 1.0+erosion*.119;
	}
}
float rock(vec3 p, vec3 w){
	return dot(w,vec3(texture(grain,p.yz).r,texture(grain,p.xz).r,texture(grain,p.xy).r));
}
void fragment(){
	vec3 w = pow(abs(normalize(norm)),vec3(5.));
	w /= dot(w,vec3(1.));
	float bed = rock(pos*.147,w);
	float mottling = rock(pos*.79,w);
	float grit = rock(pos*3.6,w);
	float h = (mottling-.5)*.028 + (grit-.5)*.011 + bed*.06;
	vec3 a = dFdx(VERTEX), b = dFdy(VERTEX);
	vec3 s = cross(b,NORMAL), t = cross(NORMAL,a);
	float det = dot(a,s);
	NORMAL = normalize(abs(det)*NORMAL - sign(det)*(dFdx(h)*s+dFdy(h)*t));
	float moss = smoothstep(.51,.77,bed+.28*(mottling-.5))*max(norm.y,0.);
	ALBEDO = COLOR.rgb*mix(vec3(1.),vec3(.42,.55,.17),moss)*clamp(1.+1.5*(bed-.5)+1.2*(mottling-.5)+.7*(grit-.5),.19,1.7);
	ROUGHNESS = .46 + mottling*.62;
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("grain",noise)
	return m

func _hit(p: Vector3,d: Vector3,b := Basis.IDENTITY) -> void:
	var body := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = d
	body.shape = box
	body.transform = Transform3D(b,p)
	solid.add_child(body)

func _block(p: Vector3,d: Vector3,c: Color,rot := Vector3.ZERO,hit := false,kind := "box") -> void:
	var b := Basis.from_euler(rot)
	if d.length_squared() > 3.8 and kind == "box":
		kind = "rock"
	if hit:
		_hit(p,d,b)
	if not groups.has(kind):
		groups[kind] = []
	groups[kind].append([Transform3D(b.scaled_local(d),p),c.srgb_to_linear()])

# Sweep a sequence of elliptical cross sections along a local vertical axis.
func _carve(o: Vector3,b: Basis,rings: Array,c: Color,sides := 13) -> void:
	var prev := PackedVector3Array()
	for row in rings:
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU*i/sides
			var wear := rng.randf_range(.966,1.034)
			ring.append(EAGLE+o+b*Vector3(cos(a)*row[1]*wear,row[0],sin(a)*row[2]*wear+row[3]))
		if not prev.is_empty():
			for i in sides:
				var j := (i+1)%sides
				_face(prev[i],prev[j],ring[j],c)
				_face(prev[i],ring[j],ring[i],c)
		prev = ring

func _face(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	var n := (c-a).cross(b-a)
	if n.length_squared() < 1e-13:
		return
	relief.set_normal(n.normalized())
	relief.set_color(col.srgb_to_linear())
	relief.add_vertex(a)
	relief.add_vertex(b)
	relief.add_vertex(c)

func _quill(top: Vector3,tip: Vector3,w: float,normal: Vector3,c: Color) -> void:
	var y := (top-tip).normalized()
	var x := y.cross(normal).normalized()
	var l := top.distance_to(tip)
	_carve(tip,Basis(x,y,x.cross(y)),[[0,0,0,0],[l*.12,w*.68,w*.31,w*.08],[l*.45,w,w*.59,w*.1],[l*.85,w*.89,w*.43,0],[l,0,0,-w*.3]],c,8)

func _bird() -> void:
	for k in 3:
		_block(EAGLE+Vector3.UP*(.125+.25*k),Vector3(3.8-k*.42,.25,3.8-k*.42),ASH)
	for k in 4:
		_block(EAGLE+Vector3.UP*(1.15+.81*k),Vector3(2.42,.8,2.42),ASH.darkened(.07*k))
	_hit(EAGLE+Vector3.UP*2,Vector3(2.5,4,2.5))
	_carve(Vector3.ZERO,Basis.IDENTITY,[[3.6,1,1,0],[4.7,1.19,1.1,0],[6,1.37,1.26,0],[7.2,1.34,1.26,.1],[7.8,1.11,.91,.14],[8.64,.49,.55,.23],[8.9,0,0,.32]],ASH,24)
	# Staggered coverts overlapping the longer flight feathers.
	for row in 8:
		var count := 24-row
		for i in count:
			var a := TAU*(i+.5*(row%2))/count
			var r := Vector3(sin(a),0,cos(a))
			var side := Vector3(cos(a),0,-sin(a))
			var h := 5.7+row*.41
			var rad := minf(1.31,1.33-maxf(0,h-7.48)*.73)
			var span := 2.18 if row < 2 else 1.19-row*.057
			if row < 2:
				rad *= .96 + .08*absf(sin(a))
			var tip := r*(rad+.14+row*.049)+Vector3(0,h-span+rng.randf_range(-.18,.18),.15)-side*(.63 if row < 3 else .28)*sin(a)
			var top := r*(rad-.15)+Vector3(0,h,.14)
			_quill(top,tip,rad*3.51/count,r,LIME.darkened(rng.randf_range(.06,.23)))
	# Head turned across the nave, pronounced orbital ridge and hooked upper bill.
	var head := Vector3(0,8.22,.22)
	var b := Basis(Vector3.UP,-.7)
	_carve(head,b,[[0,.52,.58,0],[.56,.53,.65,.05],[.97,.54,.64,.15],[1.21,.44,.51,.24],[1.35,.32,.39,.24],[1.4,0,0,.21]],LIME,20)
	_carve(head,b,[[.65,0,0,1.32],[.87,.13,.12,1.2],[.97,.26,.41,.85],[1.1,.19,.25,.81],[1.16,0,0,.71]],LIME.darkened(.13))
	_quill(head+b*Vector3(0,.72,.46),head+b*Vector3(0,.77,1.06),.145,b.x,ASH)
	for s in [-1,1]:
		var eye := head+b*Vector3(.443*s,.99,.47)
		_carve(eye,b,[[ -.103,0,0,0],[0,.09,.125,0],[.1,0,0,0]],SHALE.darkened(.58))
		_quill(head+b*Vector3(.44*s,1.2,-.09),head+b*Vector3(.37*s,1.03,.85),.139,b.x*s,LIME)
		for k in 5:
			_quill(head+b*Vector3(.46*s,.89,.4-.16*k),head+b*Vector3(.61*s,.14-.066*k,.18-.18*k),.155,b.x*s,LIME)
		# Mantle over the shoulders.
		for j in 5:
			for k in 6:
				var a := .45+j*.23
				var r := Vector3(sin(a)*s,0,cos(a))
				var t := Vector3(cos(a)*s,0,-sin(a))
				var y := 8.68-.37*k-.16*j
				var top := r*minf(1.47,.53+(8.7-y)*.8)+Vector3(0,y,.15)
				var tip := r*minf(1.79,1.14+(8.7-y)*.69)+Vector3(0,y-.72-.06*j,.24)+t*.23
				_quill(top,tip,.207,r,LIME.darkened(.045*k))
		var ankle := Vector3(.52*s,6.22,1.96)
		_quill(Vector3(1.48*s,6.83,1.24),ankle,.39,Vector3.BACK,LIME)
		for k in 3:
			var toe := ankle+Vector3((k-1)*.19,-.085,.26)
			_quill(ankle+Vector3(0,.22,-.12),toe,.145,Vector3.UP,LIME)
			_quill(toe+Vector3.UP*.107,toe+Vector3.DOWN*.32,.089,Vector3.BACK,ASH)

func _galleries() -> void:
	for s in [-1,1]:
		# Recesses wrap the two passage mouths. The low dividing walls seal the backs.
		for t in [-1,1]:
			_block(Vector3(s*17.95,3,t*3.1),Vector3(7.2,6,1),SHALE,Vector3.ZERO,true)
			_block(Vector3(s*17.2,6.17,t*3.1),Vector3(8.8,.34,1.34),ASH)
		_block(Vector3(s*20,13.5,0),Vector3(1.5,17,7),SHALE)
		for y in [7.1,14.2]:
			_block(Vector3(16.37*s,y+3.5,0),Vector3(6.25,7,26),SHALE.darkened(.48))
			_block(Vector3(14*s,y+.1,0),Vector3(5.4,.42,26),ASH.darkened(.3))
			for z in range(-12,13,2):
				_block(Vector3(11.09*s,y+.36,z),Vector3(1.35,.27,1.98),ASH)
				_block(Vector3(11.88*s,y-.34,z),Vector3(.66,.79,.6),ASH.darkened(.2),Vector3.BACK*(-.31*s))
		for z in [-12,-6,0,6,12]:
			# Leave the centre of the passage clear.
			if z != 0:
				_hit(Vector3(12*s,3.5,z),Vector3(1.5,7,1.5))
			for k in range(7 if z==0 else 0,21):
				var w := 1.42 if k%7 else 1.74
				_block(Vector3(12*s,k+.5,z),Vector3(w,.99,w),ASH.darkened(rng.randf_range(.16,.37)),Vector3.UP*rng.randf_range(-.04,.04))
				if k%7 == 5:
					_block(Vector3(12*s,k+.2,z),Vector3(1.83,.23,1.83),ASH)
		for z in [-9,-3,3,9]:
			for h in [4.42,11.47,18.55]:
				if abs(z)==3 and h<7:
					continue
				for i in 19:
					var a := PI*(i+.5)/19
					var rad := rng.randf_range(2.57,2.63)
					var p := Vector3(12*s,h+sin(a)*rad,z+cos(a)*rad)
					_block(p,Vector3(1.45,.42,.72),ASH.darkened(rng.randf_range(.07,.33)),Vector3.LEFT*a)
		for z in [-8,8]:
			var lamp := SpotLight3D.new()
			add_child(lamp)
			lamp.look_at_from_position(to_global(Vector3(8*s,15,z-1)),to_global(Vector3(13*s,0,z)))
			lamp.light_color = Color("#bbd7e2")
			lamp.spot_range = 22
			lamp.spot_attenuation = 1.24
			lamp.spot_angle = 15
			lamp.light_energy = 3
			lamp.light_volumetric_fog_energy = 3
	# The roof has split along a seam. Scattered calcite hangs from the edges.
	for i in 104:
		var x := rng.randf_range(-10,10)
		var z := rng.randf_range(-11,11)
		if absf(x-5)<4 and absf(z)<6:
			continue
		var l := rng.randf_range(.46,3.9)
		var w := rng.randf_range(.12,.63)
		_carve(Vector3(x,22,z)-EAGLE,Basis.IDENTITY,[[-l,0,0,0],[-l*.47,w*.48,w*.51,.02],[-.2,w,w,0],[.4,w*1.5,w*1.6,0]],SHALE,7)

func _hall() -> void:
	_hit(Vector3(0,-.27,0),Vector3(30,.5,28))
	_block(Vector3(0,-.21,0),Vector3(30,.3,28),SHALE)
	for x in range(-21,21):
		for z in range(-14,14):
			if (x >= 15 or x < -15) and z >= -3 and z < 3:
				continue
			_block(Vector3(x+.5,-.086,z+.5),Vector3(.986,rng.randf_range(.12,.175),.988),ASH.darkened(rng.randf_range(.21,.33)),Vector3(0,rng.randf_range(-.018,.018),0))
	for side in [-1,1]:
		for end in [-1,1]:
			_block(Vector3(18*side,-.28,8.5*end),Vector3(6,.5,11),SHALE,Vector3.ZERO,true)
	for wall in 4:
		var b := Basis(Vector3.UP,wall*PI/2)
		var depth := 14+wall%2
		var half := 21 if wall%2==0 else 14
		var back := 35-half
		for s in [-1,1]:
			_hit(b*Vector3(s*(half+2.5)/2,11,-back+1),Vector3(half-2.5,22,2),b)
			for j in 9:
				for i in ceili((half-3.0)/1.88):
					var p := Vector3(s*(4.45+i*1.88),j*2.7+.8,-back+.38)
					var d := Vector3(2.64,4.4,rng.randf_range(1.4,3.6))
					_block(b*p,d,SHALE.darkened(rng.randf_range(.12,.48)),Vector3(rng.randf_range(-.31,.31),wall*PI/2+rng.randf_range(-.45,.45),rng.randf_range(-.42,.42)),false,"rock")
			_block(b*Vector3(2.97*s,2.65,-depth+1.76),Vector3(.94,5.3,1.15),ASH,Vector3.UP*wall*PI/2,true)
		_block(b*Vector3(0,5.6,-depth+1.76),Vector3(7,.67,1.55),ASH,Vector3.UP*wall*PI/2,true)
		_block(b*Vector3(0,13.95,-depth+.8),Vector3(9,16,2),SHALE,Vector3.UP*wall*PI/2)
	_block(Vector3(0,22.4,0),Vector3(42,.8,28),SHALE)
	_galleries()
	for i in 1960:
		var x := rng.randf_range(-19,19)
		var z := rng.randf_range(-12,12)
		if absf(x)>13 and absf(z)<3:
			continue
		var d := .035+pow(rng.randf(),4)*(.81 if abs(x)>8 else .29)
		_block(Vector3(x,-.06*d,z),Vector3(d,d*.51,d*.83),ASH.darkened(rng.randf_range(.08,.55)),Vector3(rng.randf(),i,rng.randf()))

func _portico() -> void:
	for s in [-1,1]:
		for j in 4:
			if s > 0 and j == 2:
				continue
			var p := Vector3(3.15*s,0,-9+j*4.1)
			if s > 0 and j == 3:
				p.x = 1.09
			var h := 4.95 if j<3 or s>0 else 1.2
			_block(p+Vector3.UP*.13,Vector3(.98,.26,.98),ASH)
			_block(p+Vector3.UP*(h/2),Vector3(.57,h,.57),LIME,Vector3.ZERO,false,"round")
			_hit(p+Vector3.UP*(h/2),Vector3(.58,h,.58))
			for y in [.29,.39,h-.38,h-.21,h-.09]:
				_block(p+Vector3.UP*y,Vector3(.7,.117,.7),ASH,Vector3.ZERO,false,"round")
			_block(p+Vector3.UP*h,Vector3(.91,.21,.91),LIME)
	# Pediment above the north gate.
	for i in 16:
		var a := PI*(i+.5)/16
		_block(Vector3(1.9*cos(a),6+1.9*sin(a),-11.94),Vector3(.38,.36,.65),LIME,Vector3.BACK*a)
	for s in [-1,1]:
		_block(Vector3(1.81*s,8.34,-12),Vector3(4,.33,1.1),ASH,Vector3.BACK*(-.31*s))
	_block(Vector3(0,6.15,-12),Vector3(8,.28,1.21),ASH)
	for z in [-8,-3,3,8]:
		_block(Vector3(-7,2.75,z),Vector3(.58,5.5,.58),WOOD,Vector3.ZERO,true)
		for y in [4.28,4.47,5.26]:
			_block(Vector3(-7,y,z),Vector3(.65,.087,.65),ASH)
		_block(Vector3(-7,3.65,z+1),Vector3(.26,3.1,.27),WOOD,Vector3.RIGHT*.76)
	for y in [4.71,5.08]:
		_block(Vector3(-7,y,0),Vector3(.53,.34,18),WOOD)
	for i in 9:
		_block(Vector3(-9.31,5.35,i*.53+3.61),Vector3(5.53,.21,.49),WOOD.darkened(rng.randf()*.36))
	_block(Vector3(-1.4,.32,7),Vector3(.62,3.3,.62),LIME,Vector3(0,.27,PI/2),true,"round")
	_block(Vector3(-3.42,.43,7.7),Vector3(.91,1,.91),ASH,Vector3(0,.42,PI/2),true,"round")

func _light() -> void:
	var beam := SpotLight3D.new()
	add_child(beam)
	beam.position = Vector3(7.53,16.4,-1.43)
	beam.look_at_from_position(beam.global_position,to_global(Vector3(-2.11,0,.1)))
	beam.light_color = Color("#e6f2ff")
	beam.light_energy = 21
	beam.spot_attenuation = 1.12
	beam.spot_range = 23
	beam.spot_angle = 12
	beam.shadow_enabled = true
	beam.light_volumetric_fog_energy = 8.0
	var spill := SpotLight3D.new()
	add_child(spill)
	spill.look_at_from_position(to_global(Vector3(3,15,2)),to_global(Vector3(-3,0,3)))
	spill.light_color = beam.light_color
	spill.light_energy = 11
	spill.spot_attenuation = .82
	spill.spot_range = 22
	spill.spot_angle = 22
	spill.shadow_enabled = true
	spill.light_volumetric_fog_energy = 1.15
	var fire := OmniLight3D.new()
	add_child(fire)
	fire.position = Vector3(-1.83,1.6,-10.7)
	fire.light_color = Color("#ff9b51")
	fire.light_energy = 2.5
	fire.omni_range = 5

func _details() -> void:
	# Rubble and old cutting waste around the footings.
	for anchor in [Vector3(-8,0,5),Vector3(-5,0,-7),Vector3(-9,0,-9),Vector3(8,0,-6),Vector3(7,0,7),Vector3(-4,0,7),Vector3(4,0,8)]:
		for i in 44:
			var a := rng.randf_range(0,TAU)
			var rad := rng.randf_range(.12,2.17)
			var w := rng.randf_range(.13,.49)*(1.0-rad*.31)
			var pos: Vector3 = anchor+Vector3(cos(a)*rad,0,sin(a)*rad)
			_carve(pos-EAGLE,Basis(Vector3.UP,a),[[-w*.3,w*.84,w*.81,0],[w*.22,w,w*.71,0],[w*.77,w*.62,w*.47,.03],[w,0,0,.04]],ASH.darkened(rng.randf_range(.06,.48)),6)
	for i in 6:
		var p := Vector3(-8.5+i%2*1.3,floori(i*.5)*.67+.34,5)
		_block(p,Vector3(1.25,.65,1.22),WOOD.darkened(.31),Vector3.ZERO,true)
		for s in [-1,1]:
			_block(p+Vector3(.55*s,0,.62),Vector3(.11,.65,.12),WOOD)
			_block(p+Vector3(0,.23*s,.62),Vector3(1.1,.12,.1),WOOD)
			_block(p+Vector3(.63,0,.51*s),Vector3(.09,.66,.15),WOOD)
		for k in 9:
			_block(p+Vector3(0,k*.07-.29,.621),Vector3(1.22,.05,.015),WOOD.darkened(rng.randf_range(.1,.54)))
	# Worn mouldings frame the gate and plinth.
	for side in [-1,1]:
		for k in 9:
			_block(Vector3(3*side,k*.57+.3,-11.59),Vector3(1,.558,.42),ASH.darkened(rng.randf_range(.1,.43)))
		for y in [.31,4.84,5.1]:
			_block(Vector3(3*side,y,-12.15),Vector3(1.27,.21,1.67),ASH)
		for y in [1.04,1.22,3.05,3.16]:
			_block(EAGLE+Vector3.UP*y,Vector3(2.56,.083,2.56),ASH)
	for i in 11:
		_block(Vector3((i-5)*.7,5.57,-11.43),Vector3(.691,.39,.21),ASH.darkened(rng.randf_range(.08,.34)))
	# Iron bracket and votive flame.
	_block(Vector3(-2.34,1.59,-11.29),Vector3(.14,.77,.18),WOOD,Vector3.RIGHT*.48)
	var ember := MeshInstance3D.new()
	var flame := SphereMesh.new()
	flame.height = .23
	flame.radius = .056
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Color("#ffb55c")
	glow.emission_energy_multiplier = 5.0
	ember.mesh = flame
	ember.material_override = glow
	ember.position = Vector3(-2.34,2.01,-11.1)
	add_child(ember)
