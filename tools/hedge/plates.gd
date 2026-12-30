extends Node3D
const DIR := "res://assets/equipment/Weapons/Hedge/"
var folder: String
var cam := Camera3D.new()
func _ready() -> void:
	folder = OS.get_cmdline_user_args()[0]+"/"
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("24282c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = .61
	cam.environment = env
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	for side in [-1,1]:
		var sun := DirectionalLight3D.new()
		add_child(sun)
		sun.position = Vector3(side,.75,-side*.85)
		sun.look_at(Vector3.ZERO)
		sun.light_color = Color("ffe0bc") if side<0 else Color("b9dafa")
		sun.light_energy = 1.95
	for key in ["wickstaff","blackthorn_rod"]:
		var obj: Node3D = load(DIR+key+".scn").instantiate()
		add_child(obj)
		obj.rotation.y = .32
		var staff: bool = key=="wickstaff"
		get_viewport().transparent_bg = true
		await capture(key,Vector2(-.074,.395) if staff else Vector2(0,.209),1.86 if staff else .645,true)
		get_viewport().transparent_bg = false
		await capture(key+"_detail",Vector2(-.087,1.10) if staff else Vector2(0,.259),.45 if staff else .552,false)
		obj.free()
	get_tree().quit()

func capture(key:String,center:Vector2,height:float,icon:bool) -> void:
	cam.position = Vector3(center.x,center.y,2.)
	cam.size = height
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if icon:
		var box := img.get_used_rect().grow(5).intersection(Rect2i(Vector2i.ZERO,img.get_size()))
		img = img.get_region(box)
		img.resize(roundi(img.get_width()*768./img.get_height()),768,Image.INTERPOLATE_LANCZOS)
	img.save_png(folder+key+".png")
	print(key," ",img.get_size())
