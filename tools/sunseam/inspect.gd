extends "res://tools/character_inspection.gd"
## Render on the actual in-game Martial, with the same day / torch / indoor lights as character inspection.
const SET := {"chest":"top", "legs":"bottom", "head":"hat"}
const ITEMS := {"chest":"robe_top", "legs":"robe_bottom", "head":"hat"}
const ASSETS := "res://assets/equipment/Armor/Sunseam/"
const NAMES := ["common","uncommon","rare","epic","legendary"]
const MOTIONS := [&"Walk",&"Sprint",&"Sword_Attack",&"ual2/Idle_Shield",&"ual2/Sword_Block",&"Roll"]
var folder := ""
var via_item := false

func _ready() -> void:
	super()
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		_far=4.95
		_high=.95
		wear(4)
		return
	folder = args[1] + "/"
	DirAccess.make_dir_recursive_absolute(folder)
	via_item = args[0] in ["all","verify","tiers"]
	get_viewport().msaa_3d = Viewport.MSAA_4X
	await frames(8)
	model._anim.pause()
	if args[0] == "icons":
		await icons()
	elif args[0] == "brim":
		wear(4)
		await view("front",0.,1.657,1.72,0.)
		await view("side",90.,1.695,2.12,0.)
		await view("other_side",-90.,1.695,2.12,0.)
		await view("rear",168.,1.67,1.98,0.)
		await view("quarter",26.,1.674,1.65,0.)
		await view("high",-24.,1.656,1.7,.075)
		await view("full",0.)
	elif args[0] == "quick":
		for rank in [4,0]:
			wear(rank)
			await view(NAMES[rank], 0.)
			await view(NAMES[rank]+"_collar", 23.,1.60,2.38)
			await view(NAMES[rank]+"_back", 165.)
	else:
		light("day")
		await view("baseline",0.)
		for rank in 5:
			wear(rank)
			for kind in ["day","indoor","torch"]:
				light(kind)
				var tag: String = NAMES[rank] + "_" + kind
				await view(tag+"_front",0.)
				if args[0]=="tiers": break
				await view(tag+"_back",180.)
				await view(tag+"_left",90.)
				await view(tag+"_right",-90.)
				await view(tag+"_collar",23.,1.60,2.38)
				await view(tag+"_hem",-17.,.59,2.44)
				if args[0]=="verify": break
		if args[0]!="tiers": await movement()
	print("SUNSEAM FINISHED ",args[0])
	get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_H:
				model.set_armor("head",null if model.armor_in("head") else load(ASSETS+"sunseam_hat.scn"),4)
				return
			KEY_G:
				wear(4,[] if model.armor_in("legs") else ["head","chest","legs"])
				return
			KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5:
				wear(event.keycode-KEY_F1)
				return
	super(event)

func wear(rank: int, subset := ["chest","legs","head"], variant := "") -> void:
	for slot: String in SET:
		var scene: PackedScene
		if slot in subset:
			var suffix: String = variant if slot=="head" else ""
			if via_item:
				var data: ItemData = load("res://data/items/armor/item_wizard_"+ITEMS[slot]+suffix+".tres")
				assert(data.model_scene.resource_path.begins_with(ASSETS))
				scene=data.model_scene
			else:
				scene=load(ASSETS+"sunseam_"+SET[slot]+suffix+(".scn" if suffix=="" else ".tscn"))
		model.set_armor(slot,scene,rank)
		assert(model.armor_in(slot) == (slot in subset))

func frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame

func view(tag: String, angle: float, y:=.947, distance:=5.98, pitch:=0.03) -> void:
	var a := deg_to_rad(angle)
	var at := Vector3(0,y,0)
	if tag in ["side","other_side"]:
		at.z=.052
	if tag.begins_with("icon_"):
		var shift := -.047 if tag.begins_with("icon_hat") else (.078 if tag=="icon_top" else .015)
		at += Vector3(cos(a),0,-sin(a))*shift
	cam.fov=22.
	cam.look_at_from_position(at+Vector3(sin(a),pitch,cos(a))*distance,at)
	await frames(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.save_png(folder+tag+".png")!=OK: push_error("Write failed "+tag)
	print("CAPTURE ",tag)

func icons() -> void:
	get_viewport().transparent_bg=true
	light("studio")
	_env.background_color=Color(0,0,0,0)
	for child in get_children():
		if child is MeshInstance3D: child.hide()
	for slot: String in SET:
		for tint in (["","_grey","_red"] if slot=="head" else [""]):
			wear(2,[slot],tint)
			for part in model._outfit.values():
				for n in part: n.hide()
			var h: float={"head":1.729,"chest":1.144,"legs":.546}[slot]
			var d: float={"head":1.57,"chest":2.54,"legs":2.79}[slot]
			await view("icon_"+SET[slot]+tint,24.,h,d,.18)

func movement() -> void:
	light("day")
	for slot: String in SET:
		wear(2,[slot])
		await view("single_"+slot,12.)
	for tint in ["_red","_grey"]:
		wear(3,["head","chest","legs"],tint)
		await view("dye"+tint,18.,1.60,2.38)
	wear(4,["head","legs"])
	model.set_armor("chest",load("res://data/items/armor/item_knight_breastplate.tres").model_scene)
	await view("mixed_plate",24.)
	wear(3,["head","chest"])
	model.set_armor("legs",load("res://data/items/armor/item_chainmail_legs.tres").model_scene)
	await view("mixed_mail",-26.)
	wear(4)
	model.attach_to_hand(MARTIAL.weapon.visual_scene.instantiate(),"r")
	model.attach_to_hand(load("res://data/items/weapons/item_round_shield.tres").shield.visual_scene.instantiate(),"l")
	for anim: StringName in MOTIONS:
		assert(model._anim.has_animation(anim))
		model.play(anim,0.,1.,true)
		model._anim.pause()
		var secs:=model._anim.get_animation(anim).length
		for i in 5:
			model._anim.seek((i+.5)*secs/5.,true)
			await view("pose_"+String(anim).get_file()+str(i),[22.,78.,-25.,152.,-72.][i],1.,6.45)
