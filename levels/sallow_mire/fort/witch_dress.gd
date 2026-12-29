extends RefCounted
## Hand-cut rings in model space, bound to the combat rig in its rest pose.
var rig: Skeleton3D
var local: Transform3D
var st: SurfaceTool
var joint := -1
const LEATHER := "412d22"
const BRASS := "c09050"
const BONE := "cfbd92"

func _start() -> void:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func _finish() -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .89
	st.set_material(mat)
	st.generate_normals()
	st.index()
	return st.commit()

func _vertex(at:Vector3, tint:Color, bone:int) -> void:
	st.set_color(tint)
	if bone>=0:
		st.set_bones(PackedInt32Array([bone,0,0,0]))
		st.set_weights(PackedFloat32Array([1,0,0,0]))
		at = local*at
	st.add_vertex(at)

func _bone(id:String) -> Vector3:
	joint = rig.find_bone(id)
	return local.affine_inverse()*rig.get_bone_global_rest(joint).origin

func _tube(a:Vector3,b:Vector3,r:float,s:float,dye:String,depth:=1.0,fold:=0.0,last:=-1) -> void:
	var y := (b-a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z)<.92 else Vector3.RIGHT).normalized()
	var z := x.cross(y)*depth
	var n := 24 if fold>0 else 10
	var pts := []
	for i in n:
		var t := TAU*i/n
		var v := (x*sin(t)+z*cos(t))*(1.0+fold*cos(7*t))
		pts.append([a+v*r-y*fold*.38*sin(5*t),b+v*s])
	for i in n:
		var p:Array = pts[i]
		var q:Array = pts[(i+1)%n]
		var c := Color(dye).darkened(.045*(i%3)).srgb_to_linear()
		var end := joint if last<0 else last
		_vertex(p[0],c,joint)
		_vertex(p[1],c,end)
		_vertex(q[0],c,joint)
		_vertex(q[0],c,joint)
		_vertex(p[1],c,end)
		_vertex(q[1],c,end)

func _band(at:Vector3, low:float, high:float, r:float, s:float, dye:String, depth:=1.0, fold:=0.0) -> void:
	_tube(at+Vector3.UP*low,at+Vector3.UP*high,r,s,dye,depth,fold)

func fit(e:Enemy, role:int) -> void:
	var m := e.model
	rig = m.find_children("*","Skeleton3D",true,false)[0]
	local = rig.global_transform.affine_inverse()*m.global_transform
	var cloth:String = ["674237","39534b","661f20"][role]
	var mantle:String = ["39332b","293433","bfac86"][role]
	_start()
	var hip := _bone("pelvis")
	_band(hip,-.61,-.55,.345,.33,mantle,.84,.09)
	_band(hip,-.56,.09,.333,.19,cloth,.84,.09)
	var chest := _bone("spine_03")
	var neck := _bone("neck_01")
	_bone("pelvis")
	_tube(hip, chest,.21,.23,cloth,.75,.055,rig.find_bone("spine_03"))
	_band(hip,.085,.15,.215,.21,LEATHER,.81)
	_band(hip+Vector3(0,0,.168),.092,.146,.042,.042,BRASS,.36)
	_band(hip+Vector3(-.195,0,.07),-.052,.1,.075,.053,LEATHER)
	_bone("spine_03")
	_tube(chest-Vector3.UP*.1,neck,.245,.19,cloth,.78)
	_band(neck,-.2,.045,.338,.135,mantle,.72,.07)
	_band(neck,-.198,-.18,.344,.328,BONE,.72,.07)
	_band(neck+Vector3(0,0,.207),-.17,-.085,.042,.025,BRASS,.53)
	for side in ["l","r"]:
		var hand := _bone("hand_"+side)
		var elbow := _bone("lowerarm_"+side)
		_tube(elbow,hand,.092,.058,cloth)
		var arm := _bone("upperarm_"+side)
		_tube(arm.lerp(elbow,-.24),elbow,.104,.095,cloth)
		_bone("hand_"+side)
		_tube(hand,hand+(hand-elbow)*.52,.061,.033,LEATHER)
		var foot := _bone("foot_"+side)
		_band(foot+Vector3(0,0,.05),-.071,.047,.073,.065,LEATHER,1.94)
		var knee := _bone("calf_"+side)
		_tube(knee,foot,.081,.06,LEATHER)
		var thigh := _bone("thigh_"+side)
		_tube(thigh,knee,.117,.084,cloth)
	var head := _bone("Head")
	_band(head,-.136,.103,.197,.166,mantle,1.09,.045)
	_band(head,.1,.225,.169,.097,mantle,1.09,.045)
	_tube(head+Vector3.UP*.215,head+Vector3(0,.275,-.136),.108,.002,mantle)
	var face := head+Vector3(0,0,.152)
	_band(face,-.075,.065,.076,.101,"211918",.68)
	_band(face,.064,.149,.101,.018,"211918",.68)
	_band(face+Vector3(0,0,.033),-.083,.01,.077,.093,cloth,.54)
	for side in [-1,1]:
		_band(face+Vector3(side*.037,0,.063),.037,.046,.014,.012,BONE,.46)
		if role==2:
			for j in 3:
				var root := head+Vector3(side*.136,.091,.09-j*.074)
				_tube(root,root+Vector3(side*(.06+j*.025),.232+j*.044,-.096),.031,.002,BONE)
	for mesh in rig.get_children():
		if mesh is MeshInstance3D:
			mesh.hide()
	var robe := MeshInstance3D.new()
	robe.mesh = _finish()
	robe.skeleton = ^".."
	rig.add_child(robe)
	m._meshes.append(robe)
	_weapon(e,role)

func _weapon(e:Enemy,role:int) -> void:
	_start()
	joint = -1
	var h := .89 if role==2 else .38
	_band(Vector3.ZERO,-.22,h,.026,.023,LEATHER)
	_band(Vector3.ZERO,h-.09,h+.02,.031,.031,BRASS)
	var point := Vector3.UP*h
	if role==1:
		_tube(point,point+Vector3.UP*.39,.05,.001,"9aa99a",.33)
		point += Vector3.UP*.39
	else:
		for i in 12:
			var a := (i+1)*.235
			var next := Vector3(.231*(1-cos(a)),h+.29*sin(a),0)
			_tube(point,next,.048-i*.0037,.044-(i*.0037),"b3b0a4",.24)
			point = next
	var blade := MeshInstance3D.new()
	blade.mesh = _finish()
	blade.set_meta(&"axe",true)
	var tip := Marker3D.new()
	tip.name = "Tip"
	tip.position = point
	blade.add_child(tip)
	e.model.attach_to_hand(blade,"r")
	e._weapon = blade
