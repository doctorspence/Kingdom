extends Node3D

# A single shared mesh for the whole grove.
static var oak: ArrayMesh
var skin := SurfaceTool.new()
var dice := RandomNumberGenerator.new()
var index := 0
const WOOD := Color("635044")
const HEART := Color("342627")
const LICHEN := Color("79804e")
const CORD := Color("ab3924")
const BONE := Color("ddc292")

func _ready():
	if oak == null:
		dice.seed = 350211
		skin.begin(Mesh.PRIMITIVE_TRIANGLES)
		grow()
		skin.generate_normals()
		oak = skin.commit()
		skin.clear()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = .88
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		oak.surface_set_material(0,mat)
	var sculpture := MeshInstance3D.new()
	sculpture.mesh = oak
	add_child(sculpture)

func randf2(low:float,high:float)->float:
	return dice.randf_range(low,high)

func stem(points:Array, radii:Array, sides:int=6, tint:Color=WOOD, steps:int=2, grain:float=.08):
	var tangent := (Vector3(points[1])-Vector3(points[0])).normalized()
	var u := tangent.cross(Vector3.BACK if abs(tangent.z)<.9 else Vector3.RIGHT).normalized()
	var offset := randf2(0,TAU)
	var count := (points.size()-1)*steps
	var ridges := []
	for j in sides:
		ridges.append(randf2(-1,1))
	for i in range(count+1):
		var k := mini(floori(float(i)/steps),points.size()-2)
		var f := float(i-k*steps)/steps
		var a:Vector3 = points[k]
		var b:Vector3 = points[k+1]
		var pre:Vector3 = points[maxi(0,k-1)]
		var post:Vector3 = points[mini(k+2,points.size()-1)]
		var p := a.cubic_interpolate(b,pre,post,f)
		tangent = (a.cubic_interpolate(b,pre,post,f+.005)-a.cubic_interpolate(b,pre,post,f-.005)).normalized()
		u = u.slide(tangent).normalized()
		var v := tangent.cross(u)
		var r := lerpf(radii[k],radii[k+1],f)
		for j in sides:
			var phi := TAU*j/sides + offset + .21*(k+f)
			var ridge:float = ridges[j]*.62 + sin(phi*5.0-.33*(k+f))*.44 + randf2(-.19,.19)
			var n := u*cos(phi)+v*sin(phi)
			var color := tint
			if sides>=10 and grain>.06:
				color = tint.lerp(LICHEN,clampf(.46*n.y+.15*sin(p.x*3+p.y*4),0,.54))
			color *= clampf(.92+ridge*grain*2.1+randf2(-.06,.06),.52,1.39)
			color.a = 1
			skin.set_color(color)
			skin.add_vertex(p+n*r*(1+ridge*grain))
			if i>0:
				var h := index + (j+1)%sides-j
				for idx in [index-sides,index,h,h,h-sides,index-sides]:
					skin.add_index(idx)
			index += 1

func twig(p:Vector3, direction:Vector3, thick:float, depth:int):
	var d := direction.normalized()
	var path := [p]
	var radii := [thick]
	for i in 5:
		d = (d+Vector3(randf2(-.47,.47),randf2(-.32,.54),randf2(-.54,.54))).normalized()
		p += d*direction.length()*randf2(.14,.26)
		path.append(p)
		radii.append(lerpf(thick,.003,(i+1)*.2))
		if depth>0 and (i==1 or i==3):
			var lateral := Vector3(randf2(-1,1),randf2(-.53,1),randf2(-1,1)).normalized()
			twig(p,(d*.5+lateral).normalized()*direction.length()*.55,thick*.45,depth-1)
	stem(path,radii,5 if depth else 3,WOOD,1)

func beard(p:Vector3, length:float):
	for i in 14:
		var q := p+Vector3(randf2(-.16,.16),0,randf2(-.08,.08))
		var path := [q]
		var size := length*randf2(.22,1.1)
		for j in 6:
			q += Vector3(randf2(-.043,.056),-size/6,randf2(-.044,.044))
			path.append(q)
		stem(path,[.032,.022,.024,.012,.016,.009,.001],3,LICHEN.lerp(HEART,randf2(.05,.64)),1)

func fetish(p:Vector3, drop:float):
	var q := p+Vector3.DOWN*drop
	stem([p,q],[.009,.008],4,CORD)
	var x := Vector3(.155,.034,randf2(-.075,.075))
	var y := Vector3(-.04,.24,.014)
	stem([q+y,q,q-y*1.3],[.01,.021,.012],5,BONE)
	stem([q-x,q,q+x],[.009,.019,.013],5,BONE)
	stem([q+y,q-x,q-y,q+x,q+y],[.009,.009,.009,.009,.009],4,CORD,1)
	stem([q-y*.28,q,q+y*.27],[.028,.043,.025],7,CORD)
	for i in [-1,1]:
		var a:Vector3 = q+x*i
		stem([a,a+Vector3.DOWN*.15,a+Vector3.DOWN*.22],[.004,.016,.002],4,BONE)

func limb(coords:Array, radii:Array, sides:int):
	var path := []
	for a in coords:
		path.append(Vector3(a[0],a[1],a[2]))
	stem(path,radii,sides,WOOD,4,.19)
	for i in range(2,path.size()):
		var d:Vector3 = path[i]-path[i-1]
		var axis := Vector3(randf2(-1,1),randf2(.1,1),randf2(-1,1))
		twig(path[i],(axis+d*.42).normalized()*randf2(.63,1.34),minf(.082,radii[i]*.76),2 if i%2 else 1)
	twig(path.back(),(path.back()-path[-2]).normalized()*.85,.032,2)

func grow():
	var trunk := [Vector3(0,-.5,0),Vector3.ZERO,Vector3(.14,.85,.04),Vector3(-.14,1.87,.09),Vector3(-.06,2.8,-.02),Vector3(.33,3.57,0),Vector3(.58,4.25,-.2),Vector3(.21,4.97,-.29),Vector3(-.54,5.57,-.12),Vector3(-.82,6.34,.14),Vector3(-.54,7.02,.3),Vector3(-.72,7.75,.16),Vector3(-.24,8.23,.08),Vector3(-.05,8.94,0)]
	var widths := [1.24,1.03,.76,.64,.69,.58,.47,.4,.325,.25,.19,.109,.063,.006]
	stem(trunk,widths,56,WOOD,6,.24)
	for i in 21:
		var theta := TAU*i/21
		var path := []
		var radii := []
		var factor := randf2(.09,.24)
		for k in range(dice.randi_range(6,12)):
			var a := theta+.38*k+.23*sin(k*1.4+theta*3)
			path.append(trunk[k]+Vector3(cos(a),0,sin(a))*widths[k]*.92)
			radii.append(widths[k]*factor*randf2(.64,1.12))
		radii[-1] = .005
		stem(path,radii,9,WOOD.lerp(HEART,randf2(0,.54)),4,.15)
	for i in 15:
		var a := TAU*i/15+randf2(-.1,.1)
		var x := Vector3(cos(a),0,sin(a))
		var z := x.cross(Vector3.UP)
		var d := x*randf2(.72,1.24)
		var path := [x*.36+Vector3.UP*randf2(1.3,2.68),x*.68+Vector3.UP*.94,d*1.24+z*.25+Vector3.UP*.39,d*1.83+z*.16+Vector3.UP*randf2(.07,.56),d*2.33-z*.22+Vector3.UP*.09,d*2.87+z*.13+Vector3.UP*.07,d*3.48+z*.3-Vector3.UP*.23]
		stem(path,[.035,.38,.31,.208,.145,.087,.009],13,WOOD,4,.19)
		for j in [2,3,4]:
			var q:Vector3 = path[j]
			var b := d*.55+z*randf2(-.88,.88)
			stem([q,q+b*.53+Vector3.UP*.15,(q+b)*Vector3(1,.23,1), (q+b*1.4)*Vector3(1,0,1)-Vector3.UP*.12],[.126,.088,.038,.003],7,WOOD,3)
	limb([[.18,3.12,0],[-.69,3.79,.15],[-1.39,4.31,.35],[-2.4,4.19,.42],[-3.21,4.48,.18],[-3.58,5.19,.21],[-3.46,5.93,.42]],[.5,.4,.28,.21,.144,.08,.034],22)
	limb([[-1.35,4.28,.35],[-1.68,4.88,.62],[-1.54,5.48,.9],[-1.97,6.22,.88],[-2.61,6.5,.96],[-2.92,7.24,.75]],[.253,.21,.154,.103,.08,.032],14)
	limb([[-3.17,4.48,.18],[-3.72,4.42,-.15],[-4.2,4.75,-.36],[-4.41,4.69,-.52]],[.11,.078,.053,.027],9)
	limb([[.4,3.6,0],[1.03,4.16,.22],[1.79,4.46,.43],[2.24,5.24,.62],[2.86,5.65,.49],[3.55,5.69,.57],[4.06,6.23,.36]],[.43,.365,.295,.215,.138,.083,.036],21)
	limb([[1.69,4.45,.42],[2.34,4.48,.23],[3.05,4.17,.02],[3.72,4.35,-.14],[4.1,4.89,-.27]],[.199,.164,.099,.069,.031],13)
	limb([[2.24,5.22,.62],[2.25,5.97,.9],[1.99,6.46,1.04],[2.15,7.23,.78],[2.83,7.76,.92]],[.17,.136,.086,.058,.025],13)
	limb([[.3,4.79,-.29],[.57,5.66,-.66],[1.18,6.45,-.81],[1.29,7.01,-.67],[1.08,7.72,-.54],[1.29,8.48,-.77]],[.325,.24,.17,.116,.064,.022],18)
	limb([[-.8,6.32,.14],[-1.44,6.8,-.15],[-1.84,7.52,-.29],[-2.45,7.78,-.67],[-2.68,8.3,-.8]],[.185,.15,.105,.065,.027],15)
	limb([[0,2.94,0],[-.68,3.78,-.87],[-1.64,4.34,-1.63],[-1.92,5.22,-2.24],[-1.68,6.11,-2.81]],[.37,.29,.195,.11,.042],15)
	limb([[.44,4.16,0],[.95,4.69,-1.16],[1.71,4.83,-2.04],[2.06,5.34,-2.79],[2.01,6.17,-3.15]],[.33,.215,.129,.087,.038],15)
	limb([[.18,4.95,-.24],[-.22,5.35,.96],[-.27,5.26,1.88],[.18,5.55,2.54],[.5,6.34,3.07]],[.22,.177,.118,.076,.029],13)
	for a in [[-2.33,4.18,.46,1.35],[-2.62,4.24,.34,.74],[-3.68,4.43,-.13,.88],[-1.26,4.17,.31,.63],[1.37,4.32,.39,1.19],[3.24,4.18,.03,1.6],[3.56,4.28,-.12,.94],[2.86,5.64,.53,.78],[-2.36,6.4,.89,1.19],[-.16,5.29,2.08,.76],[-1.7,4.5,-1.8,1.47]]:
		beard(Vector3(a[0],a[1],a[2]),a[3])
	fetish(Vector3(-1.87,4.24,.49),1.68)
	fetish(Vector3(-3.08,4.43,.27),1.11)
	fetish(Vector3(2.56,4.37,.25),1.96)
	fetish(Vector3(1.86,4.54,.54),1.03)
