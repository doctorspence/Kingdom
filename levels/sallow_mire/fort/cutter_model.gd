extends RefCounted
## One vertex-painted surface per joint. Profiles run up each part in millimetres:
## height, half width, half depth, forward offset, optional lateral offset.
const FACE_PATH := "res://game/characters/faces/hd_face.gd"
const KIT_PATH := "res://game/characters/faces/face_kit.gd"
const WOOL := "876444"
const SKIN := "ad7655"
const HIDE := "463127"
var vertex_count := 0
var surface := SurfaceTool.new()
var paint := StandardMaterial3D.new()

func build(cutter:Node3D, torso:Node3D, limbs:Array[Node3D]) -> void:
	paint.vertex_color_use_as_albedo = true
	paint.roughness = .87
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_coat()
	_finish(torso)
	# Use the character creator when available. Older game builds have no face kit.
	if ResourceLoader.exists(FACE_PATH) and ResourceLoader.exists(KIT_PATH):
		var kit = load(KIT_PATH)
		var choice:Dictionary = kit.default_choice()
		choice.merge({"shape":6,"brow":2,"eyes":9,"nose":3,"mouth":1,"hair":14,
			"beard":4,"marks":8,"mood":10},true)
		var face = load(FACE_PATH).meshes(kit.encode(choice))
		for mesh in [face.head,face.hair]:
			var part := MeshInstance3D.new()
			part.mesh = mesh
			part.position = Vector3(0,-.88,.045)
			torso.add_child(part)
	else:
		_profile(SKIN,[[685,53,71,58],[724,85,96,53],[796,92,113,51],[843,94,106,52],[902,74,82,45],[921,8,8,45]])
		_profile("704936",[[747,13,20,163],[762,19,21,168],[801,9,9,160]])
		_profile("443425",[[638,32,32,106],[700,75,58,110],[747,84,45,105]],.07)
		for side in [-1,1]:
			_profile("39281e",[[782,17,5,153,side*36],[792,21,6,154,side*36],[798,10,5,154,side*36]])
		_profile("675445",[[808,107,127,43],[829,119,134,43],[861,115,128,39],[923,90,98,15],[944,4,4,-5]],.04)
		_finish(torso)
	for side in [-1,1]:
		var leg := Node3D.new()
		cutter.add_child(leg)
		limbs.append(leg)
		leg.position = Vector3(side*.103,.88,0)
		_leg()
		_finish(leg)
		var arm := Node3D.new()
		torso.add_child(arm)
		limbs.append(arm)
		arm.position = Vector3(side*.208,.55,0)
		arm.rotation.z = side*.08
		_arm(side)
		_finish(arm)

func _finish(parent:Node3D) -> void:
	surface.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.material_override = paint
	parent.add_child(part)
	surface.clear()
	vertex_count = 0
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func _profile(tint:String, rows:Array, fold:=0.0, count:=24) -> void:
	var start := vertex_count
	vertex_count += count*rows.size()
	var base := Color(tint).srgb_to_linear()
	for j in rows.size():
		var r:Array = rows[j]
		for i in count:
			var a := TAU*i/count
			var crease := sin(9*a+r[0]*.009)+.48*sin(14*a-r[0]*.004)
			var f := 1.+crease*fold
			var x:float = r[4] if r.size()>4 else 0.
			var y:float = r[0]+fold*minf(150,r[1])*sin(3*a+.6*j)
			var tone := .86+.095*sin(i*47+j*13)+fold*crease*2
			if j==0: tone *= .52
			surface.set_color(Color(base.r*tone,base.g*tone,base.b*tone))
			surface.add_vertex(Vector3(x+sin(a)*r[1]*f,y,r[3]+cos(a)*r[2]*f)*.001)
			if j>0:
				var b := start+(j-1)*count
				var u := b+i
				var v := b+(i+1)%count
				for k in [u,u+count,v,v,u+count,v+count]:
					surface.add_index(k)
	for i in range(1,count-1):
		var top := start+(rows.size()-1)*count
		for k in [start,start+i,start+i+1,top,top+i+1,top+i]:
			surface.add_index(k)

func _coat() -> void:
	_profile(WOOL,[[-168,225,157,7],[-147,226,156,7],[-71,215,152,0],[22,195,143,0],
		[103,164,120,0],[136,158,119,0],[152,175,131,0],[181,183,135,0],
		[204,174,130,2],[236,181,128,3],[267,173,126,1],[357,188,134,2],
		[451,215,148,2],[531,222,129,-5],[580,222,109,-11],[607,198,97,-11],
		[646,96,81,0],[670,70,65,15]],.052,40)
	_profile(HIDE,[[92,171,127,0],[96,177,132,0],[136,172,127,0],[140,165,124,0]])
	_profile("96754b",[[97,33,8,132],[104,37,10,132],[132,37,10,132],[138,33,8,132]],0,12)
	_profile("41281c",[[104,26,7,137],[131,26,7,137]],0,12)
	_profile("61412c",[[-95,16,6,169,88],[-80,20,6,169,85],[75,20,6,148,53],[135,20,6,133,43]],.02)
	# Madder-dyed hood pushed down against the shoulders.
	_profile("702c24",[[437,47,22,135,-39],[513,124,70,71,-23],[557,196,143,1],
		[589,214,148,-9],[624,186,144,-16],[668,144,124,-25],[689,98,93,-13]],.06,40)
	_profile("933e2d",[[547,154,141,13],[575,206,164,0],[600,198,158,0],
		[613,171,148,0],[627,178,153,0],[648,158,146,10],[672,136,118,22],[682,76,83,33]],.046,40)
	_profile(SKIN,[[620,70,71,19],[701,66,72,25],[765,61,68,40]])

func _leg() -> void:
	_profile("51483c",[[-610,54,62,-12],[-536,75,78,-4],[-491,74,76,9],
		[-458,72,78,21],[-429,78,81,18],[-409,72,77,21],[-373,83,87,19],
		[-352,75,81,15],[-284,86,92,7],[-164,84,89,0],[-68,80,82,-5],[66,62,71,-7]],.047)
	_profile("2e231e",[[-878,55,135,59],[-870,60,139,59],[-853,61,141,59]])
	_profile(HIDE,[[-854,61,139,59],[-836,61,137,59],[-817,60,126,53],
		[-798,55,94,23],[-760,52,70,-7],[-733,61,74,-8],[-721,53,67,-10],
		[-701,60,68,-13],[-686,53,64,-11],[-605,67,74,-9],[-545,78,81,-6]],.032)
	_profile("594032",[[-595,74,80,-7],[-589,81,86,-7],[-538,84,89,-6],[-530,78,85,-5]],.03)
	_profile("302622",[[-718,62,72,-11],[-696,61,71,-11]],.015)

func _arm(side:int) -> void:
	_profile(WOOL,[[-327,65,67,11],[-283,78,83,0],[-254,70,76,0],
		[-224,83,85,-3],[-186,77,81,-4],[-107,86,96,-5],[-37,88,101,-7],
		[19,81,93,-8],[48,62,76,-9],[64,22,41,-9]],.055)
	_profile("a0835b",[[-349,62,64,14],[-339,74,77,12],[-321,71,73,10],
		[-313,78,79,9],[-287,80,82,6],[-280,68,76,5]],.046)
	_profile(SKIN,[[-573,27,36,112],[-552,32,37,103],[-501,35,40,82],
		[-427,47,51,48],[-384,55,60,29],[-315,52,58,8]],.009)
	_profile(SKIN,[[-663,19,40,136,-9*side],[-643,26,46,133],[-602,28,45,125],[-555,29,35,104]])
	for i in 4:
		var z := 166-i*20
		var tip := -724+absf(i-1)*11
		_profile("995f42",[[tip,6,6,z,-41*side],[tip+8,9,9,z,-36*side],
			[-685+i*5,10,10,z,-13*side],[-650,11,11,z,0],[-635,9,9,z-3,0]],0,10)
	_profile(SKIN,[[-664,7,8,179,-39*side],[-648,12,13,180,-35*side],
		[-619,15,16,164,-24*side],[-593,15,18,143,-14*side]],0,12)
