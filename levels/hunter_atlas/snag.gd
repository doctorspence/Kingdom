extends RefCounted
## Wind-bent deciduous snags. Sweep fluted cross sections along the wood grain.
var rng=RandomNumberGenerator.new()
var mesh=SurfaceTool.new()
var detail=false

func build(seed_id:int, close:bool):
	rng.seed=7821+seed_id*139
	detail=close
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk=[Vector3(0,-.68,0),Vector3.ZERO,Vector3(.04,.42,.03)]
	var lean=Vector3(rng.randf_range(-.23,.23),0,rng.randf_range(-.18,.18))
	for i in 10:
		var angle=i*.91+seed_id
		trunk.append(trunk.back()+lean+Vector3(.19*sin(angle),.61,.16*cos(angle)))
	sweep(trunk,[.68,.61,.45,.37,.33,.31,.285,.24,.19,.145,.105,.067,.024],18 if detail else 9)
	for i in (9 if detail else 5):
		var angle=i*2.4
		var ray=Vector3(cos(angle),0,sin(angle))
		var side=ray.cross(Vector3.UP)
		var reach=rng.randf_range(1.1,2.15)
		sweep([trunk[3]*.83,ray*.35+Vector3.UP*.39,ray*.67+Vector3.UP*.13,
			ray*reach*.72+side*.18,ray*reach-Vector3.UP*.36],[.15,.24,.18,.09,.02],7)
	for i in range(4,13):
		var angle=i*2.4+seed_id
		var dir=Vector3(cos(angle),rng.randf_range(.22,1.1),sin(angle)).normalized()
		var length=rng.randf_range(2.25,3.6)*(1.0-.047*(i-4))
		branch(trunk[i],dir,length,.165-.014*(i-4),2 if detail else 1)
	mesh.generate_tangents()
	return mesh.commit()

func branch(start,dir,length,radius,depth):
	var points=[start]
	var widths=[radius]
	var steps=5 if depth>0 else 3
	for i in steps:
		var turn=Vector3(rng.randf_range(-.43,.43),rng.randf_range(-.27,.47),rng.randf_range(-.43,.43))
		dir=(dir+turn).normalized()
		points.append(points.back()+dir*length/steps)
		widths.append(radius*pow(1.-.94*(i+1)/steps,.85))
	sweep(points,widths,7 if depth==2 else (5 if depth==1 else 3))
	if depth>0:
		for j in [2,3,4]:
			var axis=(points[j]-points[j-1]).normalized()
			var side=axis.cross(Vector3.UP).normalized()*(-1 if j%2 else 1)
			var fork=(axis*.49+side*rng.randf_range(.48,1.)+Vector3.UP*rng.randf_range(-.45,.74)).normalized()
			branch(points[j],fork,length*rng.randf_range(.39,.71),widths[j]*.72,depth-1)

var count=0
func sweep(points,widths,sides):
	var grain=Vector3.RIGHT
	var distance=0.
	var cycles=maxi(1,roundi(widths[0]*5))
	for i in points.size():
		var axis=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		if abs(axis.dot(grain))>.98:
			grain=Vector3.FORWARD
		var cross=axis.cross(grain).normalized()
		grain=cross.cross(axis)
		if i:
			distance+=points[i].distance_to(points[i-1])
		for j in sides+1:
			var a=j*TAU/sides
			var radial=grain*cos(a)+cross*sin(a)
			var ridge=sin(5*a+distance*.87)*.1+cos(3*a-distance*.6)*.065
			var v=points[i]+radial*widths[i]*(1.+ridge)
			var moss=clampf((.93-v.y)*.62+ridge,0.,.83)
			mesh.set_color(Color("ded4c8").lerp(Color("7d9954"),moss))
			mesh.set_normal((radial+axis*.07).normalized())
			mesh.set_uv(Vector2(float(j)*cycles/sides,-distance*.64))
			mesh.add_vertex(v)
			if i and j:
				var prev=count-sides-1
				for k in [prev-1,count-1,prev,prev,count-1,count]:
					mesh.add_index(k)
			count+=1

func conifer(style):
	rng.seed=568+style
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path=[Vector3.DOWN*.9,Vector3.ZERO,Vector3(.04,.44,.04)]
	var widths=[.43,.37,.265]
	for i in 12:
		path.append(Vector3(.089*sin(i*.64),i+1,.065*cos(i*.7)))
		widths.append(.245*(12-i)/12.+.008)
	sweep(path,widths,10)
	for i in 6:
		var ray=Vector3(sin(i*2.4),0,cos(i*2.4))
		sweep([path[2],ray*.33+Vector3.UP*.17,ray*.74,ray*1.16-Vector3.UP*.48],[.11,.17,.1,.01],5)
	for i in 14:
		var a=i*2.4
		var dir=Vector3(sin(a),rng.randf_range(-.36,.35),cos(a))
		var fork=Vector3.UP*(1.35+i*.33)
		var end=fork+dir*rng.randf_range(.32,1.1)
		sweep([fork,end,end+dir*.24+Vector3.UP*.19],[.058,.029,.008],4)
	mesh.generate_tangents()
	return mesh.commit()
