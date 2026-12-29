extends Node3D

var batches = {}
var rng = RandomNumberGenerator.new()
var brass = alloy("d59343",.58)
var gold = alloy("ffd077",.53)
var black = alloy("201717",.39)
var iron = alloy("513b31",.56)
var cord = alloy("90603b")
var red = alloy("862622")
var leaf = alloy("82804a")
var wax = alloy("edc699")
var flame = alloy("ffe294",0,7)
var wood:ShaderMaterial
var bronze:ShaderMaterial

func alloy(hexcode,metal=0.0,glow=0.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(hexcode)
	m.metallic=metal
	m.roughness=.43 if metal else .85
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if glow:
		m.emission_enabled=true
		m.emission=Color(hexcode)
		m.emission_energy_multiplier=glow
	return m

func weather(timber):
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
float hash(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float n(vec3 p){
	vec3 i=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	vec3 x=vec3(1.,0.,0.);
	vec3 y=x.zxy;
	vec3 z=x.yzx;
	return mix(mix(mix(hash(i),hash(i+x),f.x),mix(hash(i+y),hash(i+x+y),f.x),f.y),
	mix(mix(hash(i+z),hash(i+x+z),f.x),mix(hash(i+y+z),hash(i+x+y+z),f.x),f.y),f.z);
}
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 p=pos;
	float grit=n(p*145.);
""" + ("""
	p*=vec3(24.,1.8,24.);
	p.xz+=n(p*.23)*1.5;
	float g=n(p)*.45+n(p*3.)*.31+grit*.24;
	ALBEDO=mix(vec3(.018,.007,.005),vec3(.24,.094,.038),smoothstep(.28,.85,g));
	ROUGHNESS=.89;
""" if timber else """
	float v=n(p*3.1)*.38+n(p*10.)*.21+n(p*34.)*.18+n(p*vec3(48.,2.,48.))*.13+grit*.1;
	float rust=smoothstep(.51,.65,v);
	ALBEDO=mix(mix(vec3(.37,.159,.051),vec3(.072,.03,.012),smoothstep(.22,.52,v)),vec3(.042,.216,.166),rust)*(.66+.68*grit);
	METALLIC=.68-.47*rust;
	ROUGHNESS=.31+.28*rust+.18*grit;
""") + "}"
	var m=ShaderMaterial.new()
	m.shader=shader
	return m

func put(mesh,m,p=Vector3.ZERO):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	obj.material_override=m
	add_child(obj)
	obj.position=p
	return obj

var fittings := {}
func fit(m:Material, xf:Transform3D, round_shape:bool):
	var key := [m,round_shape]
	if not fittings.has(key):
		fittings[key]=[]
	fittings[key].append(xf)

func beam(a,b,w,d,m):
	var u=(b-a).normalized()
	var x=u.cross(Vector3.BACK if abs(u.z)<.95 else Vector3.RIGHT).normalized()
	fit(m,Transform3D(Basis(x*w,u*a.distance_to(b),x.cross(u)*d),(a+b)*.5),false)

func bead(p,r,m,stretch=1.0):
	fit(m,Transform3D(Basis.from_scale(Vector3(1,stretch,1)*r*2),p),true)

func finish_fittings():
	for key in fittings:
		var mesh:PrimitiveMesh
		if key[1]:
			var ball:=SphereMesh.new()
			ball.radial_segments=10
			ball.rings=5
			mesh=ball
		else:
			mesh=BoxMesh.new()
		mesh.material=key[0]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=fittings[key].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,fittings[key][j])
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=mm
		if key[1]:
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	fittings.clear()

func batch(m):
	if not batches.has(m):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[m]=st
	return batches[m]

func join_rows(st,a,b):
	for i in range(a.size()-1):
		for v in [a[i],a[i+1],b[i],b[i],a[i+1],b[i+1]]:
			st.add_vertex(v)

func line(points,r,m,sides=6):
	var old=[]
	var st=batch(m)
	var x=Vector3.BACK
	for j in points.size():
		var u=(points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
		if abs(u.dot(x))>.98:
			x=Vector3.UP if abs(u.y)<.95 else Vector3.RIGHT
		var y=u.cross(x).normalized()
		x=y.cross(u)
		var row=[]
		for i in sides+1:
			var a=TAU*i/sides
			row.append(points[j]+r*(x*cos(a)+y*sin(a)))
		if old: join_rows(st,old,row)
		old=row

func polar(a,y,r):
	return Vector3(sin(a)*r,y,cos(a)*r)

func ring(y,r,t,m):
	var pts=[]
	for i in 129: pts.append(polar(i*TAU/128,y,r))
	line(pts,t,m,10)

func bell():
	var old=[]
	for q in [[1.48,2.60],[1.64,2.60],[1.68,2.64],[1.65,2.72],[1.54,2.80],[1.43,2.98],[1.33,3.07],[1.22,3.22],[1.10,3.48],[1.02,3.8],[.96,4.20],[.92,4.62],[.91,4.83],[.87,4.96],[.72,5.08],[.43,5.17],[.01,5.20],[.01,5.04],[.67,4.9],[.77,4.6],[.92,3.65],[1.1,3.15],[1.48,2.60]]:
		var row=[]
		for i in 161: row.append(polar(i*TAU/160,q[1],q[0]))
		if old: join_rows(batch(bronze),old,row)
		old=row
	for q in [[2.635,1.663,.029],[2.718,1.65,.018],[2.77,1.59,.012],[3.04,1.37,.025],[3.10,1.31,.012],[3.31,1.18,.017],[4.48,.936,.018],[4.55,.93,.032],[4.82,.91,.022],[4.90,.895,.014],[5.10,.66,.02]]:
		ring(q[0],q[1],q[2],brass)
	for i in 48:
		var a=i*TAU/48
		for s in [-1,1]:
			var pts=[]
			for j in 9:
				var t=j/8.
				pts.append(polar(a+t*TAU/48,2.905+s*.093*sin(t*PI),1.481-s*.057*sin(t*PI)))
			line(pts,.013,gold)
		if i%2==0:
			bead(polar(a,2.905,1.486),.032,brass)
			line([polar(a-.1,4.79,.925),polar(a,4.6,.939),polar(a+.1,4.79,.925)],.014,brass)
			bead(polar(a,4.74,.928),.026,gold)
		line([polar(a-.043,3.11,1.312),polar(a,3.27,1.217),polar(a+.043,3.11,1.312)],.009,brass)
	for i in 10:
		var a=i*TAU/10
		line([polar(a-.27,4.54,.95),polar(a,4.34,.97),polar(a+.27,4.54,.95)],.013,brass)
		line([polar(a,4.37,.97),polar(a,4.13,.99)],.013,gold)
		bead(polar(a,4.12,.997),.034,brass,1.6)
		line([polar(a-.085,3.33,1.18),polar(a,3.64,1.08),polar(a+.085,3.33,1.18)],.014,brass)
		if i!=0:
			line([polar(a-.1,4.05,1.015),polar(a+.1,3.79,1.045),polar(a,3.69,1.075),polar(a,4.08,1.005),polar(a+.1,4.01,1.015)],.016,brass)
	# A hammered eye inside a radiant seal
	for j in 24:
		var a=j*TAU/24
		line([seal(a,.296),seal(a,.39 if j%3==0 else .335)],.012,brass)
	for r in [.103,.255,.284]:
		var pts=[]
		for i in 49: pts.append(seal(i*TAU/48,r))
		line(pts,.014,gold)
	for s in [-1,1]:
		var pts=[]
		for i in 25:
			var t=i/24.
			pts.append(seal_point(.505*(t-.5),s*.133*sin(t*PI)))
		line(pts,.017,gold)
	bead(seal_point(0,0),.049,black,1.7)

func seal(a,r):
	return seal_point(r*cos(a),r*sin(a))
func seal_point(x,y):
	return polar(x,3.91+y,1.041-y*.162+maxf(0,-y)*.077)

func scaffold():
	beam(Vector3(-3,5.8,0),Vector3(3,5.8,0),.44,.53,wood)
	for s in [-1,1]:
		var x=s*2.27
		beam(Vector3(x,0,-1.88),Vector3(x,0,1.88),.63,.53,wood)
		for k in [-1,1]:
			var a=Vector3(x,.18,k*1.46)
			var b=Vector3(x,5.78,0)
			beam(a,b,.43,.43,wood)
			for t in [.07,.12,.64,.91]:
				beam(a.lerp(b,t-.012),a.lerp(b,t+.012),.469,.477,iron)
				bead(a.lerp(b,t)+Vector3(0,.06,k*.24),.055,brass)
		beam(Vector3(x,1.76,-1.3),Vector3(x,1.76,1.3),.36,.31,wood)
		beam(Vector3(x,.15,.92),Vector3(x+s*1.1,.15,.92),.42,.4,wood)
		beam(Vector3(x+s*.98,.24,.92),Vector3(x,1.78,.92),.27,.27,wood)
		for dx in [2.76,2.1,.41]:
			beam(Vector3(s*dx-.085,5.8,0),Vector3(s*dx+.085,5.8,0),.51,.57,iron)
			bead(Vector3(s*dx,5.8,.293),.056,brass)
		line([Vector3(s*.37,5.13,0),Vector3(s*.44,5.37,0),Vector3(s*.37,5.53,0),Vector3(0,5.55,0),Vector3(0,5.11,0)],.088,bronze,12)
		var pts=[]
		for i in 33:
			var t=i/32.
			pts.append(Vector3(s*(.56+t*1.72),5.69-.38*sin(PI*t)-.27*t,.34))
		line(pts,.025,cord)
		for j in [6,14,23,29]:
			var p=pts[j]
			var b=p-Vector3.UP*rng.randf_range(.12,.56)
			line([p,b],.009,red)
			bead(b,.036,brass,1.5)
			if j>20: herbs(b)
		herbs(Vector3(x,3.82,.77))
		for j in 7:
			candle(Vector3(x+s*rng.randf_range(.31,.97),.21,.92+rng.randf_range(-.14,.14)))
		for j in 10:
			candle(Vector3(x+rng.randf_range(-.55,.54),0,rng.randf_range(1.94,2.39)))
		light(Vector3(x,.65,2),1.7,2.15)
	beam(Vector3(0,2.3,0),Vector3(0,5.8,0),.13,.13,iron)
	bead(Vector3(0,2.38,0),.202,bronze,1.28)
	ring(2.34,.201,.02,brass)
	var path=[]
	for i in 65:
		var t=i/64.
		path.append(Vector3(-2.28*t,2.2-.45*t-1.02*sin(PI*t),1.47*t))
	line(path,.047,cord,10)
	for i in 3:
		var pts=[]
		for j in 241:
			var t=j/240.
			var a=i*TAU/3+t*TAU*24
			pts.append(Vector3(-2.28*t,2.2-.45*t-1.02*sin(PI*t),1.47*t)+Vector3(.55*cos(a),sin(a),.84*cos(a))*.043)
		line(pts,.017,cord)
	for i in 6:
		line([Vector3(-2.28,1.69+i*.039,1.75),Vector3(-2.28,1.69+i*.039,.87)],.024,cord)

func herbs(p):
	for j in 14:
		var q=p+Vector3(rng.randf_range(-.15,.15),-rng.randf_range(.24,.59),rng.randf_range(-.1,.11))
		line([p,q],.008,cord)
		for i in 5:
			var a=q.lerp(p,.11*i)
			line([a,a+Vector3(.053*(1-2*(i%2)),-.107,.021)],.018,leaf if j%3 else red)
	for j in 3:
		bead(p-Vector3.UP*j*.029,.061,red,.38)

func candle(p):
	var h=rng.randf_range(.105,.395)
	var q=p+Vector3.UP*h
	line([p,q],rng.randf_range(.032,.061),wax,10)
	bead(q,.042,wax,.39)
	bead(q+Vector3.UP*.066,.021,flame,2.42)

func light(p,e,r):
	var l=OmniLight3D.new()
	l.light_color=Color("ff9c40")
	l.light_energy=e
	l.omni_range=r
	add_child(l)
	l.position=p

func _ready():
	rng.seed=4931
	wood=weather(true)
	bronze=weather(false)
	bell()
	scaffold()
	for m in batches:
		var st=batches[m]
		st.generate_normals()
		put(st.commit(),m)
	finish_fittings()
	batches.clear()
	# Each pair of leaning posts sits on a solid timber sleeper.
	var body := StaticBody3D.new()
	add_child(body)
	for side in [-1,1]:
		var hit := CollisionShape3D.new()
		var plinth := BoxShape3D.new()
		plinth.size = Vector3(.63, 2.3, 3.76)
		hit.shape = plinth
		hit.position = Vector3(side*2.27, 1.15, 0)
		body.add_child(hit)
