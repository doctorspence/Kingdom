extends Node3D
## Physical clues occupy the same space as the player. The distant reply comes
## from the court above, even though the iron pin is still being struck below.
var knocks := AudioStreamPlayer3D.new()
var answer := AudioStreamPlayer3D.new()
var wait := 0.0
var seen := {}
var cursor := 0
var elapsed := 0.0
var rng := RandomNumberGenerator.new()
const BEATS := [0.0,.32,1.14,3.6,3.92,4.74]
const AREAS := [
	[Vector3(0,22,84),6.5,"The Fort Beneath the Mire","Find the missing peat cutter"],
	[Vector3(0,0,10),7,"Hall of Grates","Three knocks from below. Three more ahead."],
	[Vector3(0,0,-34),11,"Eagle Court","A scrap of the cutter’s red wool hangs behind the eagle."],
	[Vector3(-35,0,0),8,"Barracks","A soot trail leads north to the baths."],
	[Vector3(35,0,0),8,"Grain Store","A copper wire leads north. Wheel tracks lead east."],
	[Vector3(-71,-8,-36),9,"The Furnaces","Cold ashes. Footprints turn south."],
	[Vector3(-71,-8,0),9,"Bone Pit","A draught stirs the ashes by the east wall."],
	[Vector3(71,-8,0),9,"Tool Vault","An iron bar lies on the workbench."],
	[Vector3(0,-8,-36),10,"Shrine of Ashes","An iron key catches the light in the northwest corner."],
	[Vector3(0,-8,25),5,"Haulage Shaft","The cage rises to the dig camp."],
]
func _ready() -> void:
	rng.seed = 1707
	for node in [knocks,answer]:
		add_child(node)
		node.max_distance = 39
		node.unit_size = 8.5
		node.volume_db = -6
		node.bus = &"Effects"
		node.stream = _strike()
	knocks.position = Vector3(0,-2,0)
	answer.position = Vector3(0,2,-26)
	answer.pitch_scale = .82
	_dust(Vector3(1,7,-2),Vector3(8,6,14))
	_dust(Vector3(0,6,-36),Vector3(7,6,8))
	_dust(Vector3(1,-4,0),Vector3(5,3,6))
	# Torn ends on the ancient lintel repeated on the prisoner's kerchief.
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("852e20")
	for i in 11:
		var scrap := MeshInstance3D.new()
		var cloth := BoxMesh.new()
		cloth.material = red
		var l := rng.randf_range(.55,1.05)
		cloth.size = Vector3(.07,l,.032)
		scrap.mesh = cloth
		scrap.position = Vector3(1.72+i*.052,5.45-l*.5,-47.1+.036*sin(i*.8))
		scrap.rotation.y = .48*cos(i*.8)
		add_child(scrap)

func _strike() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var bytes := PackedByteArray()
	bytes.resize(26000)
	for i in 13000:
		var t := float(i)/22050
		var tap := rng.randf_range(-.52,.52)*exp(-130*t)
		tap += sin(1853*t)*.29*exp(-13*t)+sin(4491*t)*.21*exp(-9*t)+sin(10887*t)*.14*exp(-19*t)
		bytes.encode_s16(2*i,int(tap*24000))
	sound.data = bytes
	return sound

func _dust(center:Vector3,extent:Vector3) -> void:
	var cloud := GPUParticles3D.new()
	var air := ParticleProcessMaterial.new()
	air.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	air.emission_box_extents = extent
	air.gravity = Vector3(.012,-.017,.005)
	air.scale_min = .35
	air.scale_max = 1
	var mote := QuadMesh.new()
	mote.size = Vector2(.017,.017)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color("e9d6ab")
	mat.emission_enabled = true
	mat.emission = Color("706558")
	mote.material = mat
	cloud.position = center
	cloud.amount = 480
	cloud.lifetime = 12
	cloud.preprocess = 3
	cloud.process_material = air
	cloud.draw_pass_1 = mote
	cloud.visibility_aabb = AABB(-extent-Vector3.ONE,extent*2+Vector3.ONE*2)
	add_child(cloud)

func _process(dt:float) -> void:
	wait -= dt
	if wait > 0: return
	wait = .08
	var me := get_tree().get_first_node_in_group(&"local_player") as Node3D
	if not me: return
	var here := to_local(me.global_position)
	if here.y>30 or absf(here.x)>85 or here.z>97: return
	if absf(here.y)<3 and here.length()<20 and not WorldState.get_flag(&"fort_freed"):
		elapsed += .08
		if cursor<BEATS.size() and elapsed>=BEATS[cursor]:
			var voice := knocks if cursor<3 else answer
			voice.play()
			cursor+=1
		if elapsed>18:
			elapsed = 0
			cursor = 0
	var hud := get_node_or_null("../../Hud") as Hud
	if not hud: return
	for place in AREAS:
		if not seen.has(place[2]) and absf(here.y-place[0].y)<4 and here.distance_to(place[0])<place[1]:
			seen[place[2]] = true
			hud.show_banner(place[2]+"\n"+place[3],3.5)
			break
