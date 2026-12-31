class_name CharacterPreview
extends SubViewportContainer
## Your character on a stone pedestal under an arch, lit by two torches, for the
## inventory screen. Shows the same gear other players see on you. Drag with the
## mouse (or the right stick) to turn it.

## The mouse wheel over the picture: +1 = closer.
signal zoomed(by: int)

const MANNEQUIN := preload("res://assets/characters/mannequin/UAL1_Standard.glb")
const STONE := preload("res://assets/textures_painted/stonewall/color.png")
const STONE_N := preload("res://assets/textures_painted/stonewall/normal.png")
const COBBLE := preload("res://assets/textures_painted/cobble/color.png")
const COBBLE_N := preload("res://assets/textures_painted/cobble/normal.png")
## The alcove behind the character: half its width, and the height where the arch starts.
const ARCH_R := 0.68
const ARCH_SPRING := 1.95
## The hero's idle flourishes (shield bang and roar, looking round...), main menu only.
const FLOURISH := preload("res://game/characters/idle_flourishes.gd")
## Seconds of plain idle between two flourishes.
const FLOURISH_GAP := Vector2(5.0, 9.0)

var _vp: SubViewport
var _turntable: Node3D
var _model: CharacterModel
var _torches: Array[OmniLight3D] = []
var _flames: Array[MeshInstance3D] = []
var _cam: Camera3D
## Where the main menu's camera stands, and where it goes for the face.
const HALL_CAM := Vector3(0, 1.18, 6.4)
## how close -> [camera, tilt]. "hall" is the menu itself, the others are the customization screen.
const VIEWS := {&"hall": [HALL_CAM, -2.0], &"whole": [Vector3(0, 1.24, 5.15), -1.6], &"chest": [Vector3(0, 1.74, 2.75), -2.0], &"face": [Vector3(0, 1.88, 1.62), 0.0]}
var _view := &"hall"
## Off = only the clothes under the gear, empty-handed (the customization screen).
var _gear := true
var _cam_tween: Tween
var _fill_light: OmniLight3D
var _env: Environment
var _torch_energy := 2.4
var _key_light: SpotLight3D
var _yaw := deg_to_rad(18.0)
var _drag := false
var _look_key := ""
var _t := 0.0
## Plays the idle flourishes now and then (use_hall_framing turns it on).
var flourishes := false
## The skill tree's hall: grey stone, green leaded windows, a wider pedestal, and a long wall
## with a torch at each end that runs on behind the tree. Set before adding it.
var skill_hall := false
## In the skill hall: where on this control the character stands (the wall fills the rest).
var hall_spot := Rect2(0, 0, 534, 684):
	set(v):
		hall_spot = v
		_aim_hall()
const HALL_FOV := 36.0
## The two wall torches, in metres from the character (chosen to flank the page).
const WALL_TORCHES := [-9.15, 2.85]
var _has_shield := false
var _has_weapon := false
var _flourish := &""        # the one playing, or ""
var _flourish_t := 0.0      # how far into it
var _flourish_wait := 0.0   # idle time left before the next
var _flourish_next := &""   # a chosen next one (the signature, after picking a character)
var _flourish_last := &""
var _cues_done := 0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_vp)
	_build_scene()
	if skill_hall:
		_build_skill_hall()
		resized.connect(_aim_hall)
		_aim_hall()


func _build_scene() -> void:
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.018, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.27, 0.22)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.09, 0.07, 0.055)
	env.fog_density = 0.035
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	_cam = Camera3D.new()
	var cam := _cam
	cam.fov = 30.0
	cam.position = Vector3(0, 1.32, 5.7)
	cam.rotation_degrees = Vector3(-3.0, 0, 0)
	_vp.add_child(cam)

	# Back wall with an arched alcove.
	var stone := _mat(STONE, STONE_N, Vector3(2.2, 2.2, 1), Color(0.62, 0.56, 0.5))
	var wall := CSGCombiner3D.new()
	_vp.add_child(wall)
	var slab := CSGBox3D.new()
	slab.size = Vector3(44, 10, 0.6) if skill_hall else Vector3(8, 6, 0.6)
	slab.position = Vector3(0, 4.6 if skill_hall else 2.6, -1.6)
	slab.material = stone
	wall.add_child(slab)
	var cut := CSGBox3D.new()
	cut.operation = CSGShape3D.OPERATION_SUBTRACTION
	cut.size = Vector3(ARCH_R * 2.0, ARCH_SPRING, 0.5)
	cut.position = Vector3(0, ARCH_SPRING * 0.5, -1.45)
	cut.material = stone
	wall.add_child(cut)
	var arch := CSGCylinder3D.new()
	arch.operation = CSGShape3D.OPERATION_SUBTRACTION
	arch.radius = ARCH_R
	arch.height = 0.5
	arch.sides = 32
	arch.rotation_degrees = Vector3(90, 0, 0)
	arch.position = Vector3(0, ARCH_SPRING, -1.45)
	arch.material = stone
	wall.add_child(arch)
	# The arch's dressed stones: a ring of blocks standing proud of the wall.
	var trim := _mat(STONE, STONE_N, Vector3(1, 1, 1), Color(1.0, 0.97, 0.9) if skill_hall else Color(0.72, 0.64, 0.55))
	for i in 13:
		var a := PI * float(i) / 12.0
		var block := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.26, 0.34, 0.2)
		block.mesh = bm
		block.material_override = trim
		block.position = Vector3(cos(a) * (ARCH_R + 0.13), ARCH_SPRING + sin(a) * (ARCH_R + 0.13), -1.22)
		block.rotation = Vector3(0, 0, a - PI * 0.5)
		_vp.add_child(block)
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.26, ARCH_SPRING, 0.22)
		pillar.mesh = pm
		pillar.material_override = trim
		pillar.position = Vector3(side * (ARCH_R + 0.13), ARCH_SPRING * 0.5, -1.22)
		_vp.add_child(pillar)

	# Floor and the round pedestal.
	var floor_mi := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(44 if skill_hall else 10, 6)
	floor_mi.mesh = fm
	floor_mi.material_override = _mat(COBBLE, COBBLE_N, Vector3(4, 2.4, 1), Color(0.45, 0.4, 0.36))
	floor_mi.position = Vector3(0, 0, 1.0)
	_vp.add_child(floor_mi)
	var ped_mat := _mat(COBBLE, COBBLE_N, Vector3(3, 0.6, 1), Color(0.6, 0.55, 0.5))
	for tier in [[1.05, 0.14, 0.07], [0.92, 0.14, 0.21]]:
		var p := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = tier[0]
		cm.bottom_radius = tier[0] + 0.03
		cm.height = tier[1]
		cm.radial_segments = 48
		p.mesh = cm
		p.material_override = ped_mat
		p.position = Vector3(0, tier[2], 0)
		_vp.add_child(p)

	_turntable = Node3D.new()
	_turntable.position = Vector3(0, 0.28, 0)
	_vp.add_child(_turntable)

	# Light: two warm torches, a soft key from the front, a cool rim from behind.
	for side in [-1.0, 1.0]:
		var torch := OmniLight3D.new()
		torch.light_color = Color(1.0, 0.62, 0.3)
		torch.light_energy = 2.4
		torch.omni_range = 5.5
		torch.omni_attenuation = 1.2
		torch.shadow_enabled = true
		torch.position = Vector3(side * 2.1, 2.5, 0.2)
		_vp.add_child(torch)
		_torches.append(torch)
		var flame := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.2
		flame.mesh = sm
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = Color(1.0, 0.7, 0.35)
		fmat.emission_enabled = true
		fmat.emission = Color(1.0, 0.55, 0.2)
		fmat.emission_energy_multiplier = 4.0
		flame.material_override = fmat
		flame.position = torch.position + Vector3(0, -0.05, -0.15)
		_vp.add_child(flame)
		_flames.append(flame)
	var key := SpotLight3D.new()
	_key_light = key
	key.light_color = Color(1.0, 0.86, 0.7)
	key.light_energy = 3.2
	key.spot_range = 9.0
	key.spot_angle = 28.0
	key.shadow_enabled = true
	key.position = Vector3(1.2, 3.6, 3.6)
	_vp.add_child(key)
	key.look_at(Vector3(0, 1.1, 0))
	# Only for the face view: soft light from the camera's side, so the eyes don't sink into shadow.
	_fill_light = OmniLight3D.new()
	_fill_light.light_color = Color(1.0, 0.9, 0.78)
	_fill_light.light_energy = 0.55
	_fill_light.omni_range = 3.0
	_fill_light.position = Vector3(-0.7, 2.1, 1.5)
	_fill_light.visible = false
	_vp.add_child(_fill_light)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.62, 0.8)
	rim.light_energy = 0.55
	rim.rotation_degrees = Vector3(-25, 160, 0)
	_vp.add_child(rim)


## Two tall green windows, round columns and a broad pedestal round the usual alcove.
func _build_skill_hall() -> void:
	_cam.position = Vector3(0, 1.62, 6.3)
	_cam.rotation_degrees = Vector3(-4.0, 0, 0)
	_env.ambient_light_color = Color(0.34, 0.38, 0.34)
	_env.fog_light_color = Color(0.06, 0.075, 0.065)
	_torch_energy = 1.5
	for torch in _torches:  # paler than the inventory's, so the stone stays grey
		torch.light_color = Color(1.0, 0.82, 0.62)
	var grey := _mat(STONE, STONE_N, Vector3(1, 1.6, 1), Color(0.62, 0.64, 0.62))
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = _leaded_glass()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	for side in [-1.0, 1.0]:
		var win := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.52, 1.95)
		win.mesh = quad
		win.material_override = glass
		win.position = Vector3(side * 1.5, 2.05, -1.28)
		_vp.add_child(win)
		for jamb in [-1.0, 1.0]:
			_block(Vector3(0.09, 1.55, 0.16), Vector3(side * 1.5 + jamb * 0.3, 1.86, -1.24), grey)
			var slope := _block(Vector3(0.09, 0.58, 0.16), Vector3(side * 1.5 + jamb * 0.155, 2.85, -1.24), grey)
			slope.rotation.z = jamb * deg_to_rad(31.0)
		_block(Vector3(0.78, 0.12, 0.26), Vector3(side * 1.5, 1.03, -1.2), grey)
		var spill := OmniLight3D.new()
		spill.light_color = Color(0.45, 0.95, 0.55)
		spill.light_energy = 1.1
		spill.omni_range = 2.6
		spill.position = Vector3(side * 1.45, 2.0, -0.7)
		_vp.add_child(spill)
		# a round column with its base and capital, standing before the arch
		for part in [[0.13, 2.2, 1.2], [0.2, 0.16, 0.08], [0.2, 0.14, 2.34]]:
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = part[0]
			cm.bottom_radius = part[0]
			cm.height = part[1]
			mi.mesh = cm
			mi.material_override = grey
			mi.position = Vector3(side * 1.06, part[2], -1.0)
			_vp.add_child(mi)
	var step := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.3
	disc.bottom_radius = 1.36
	disc.height = 0.08
	disc.radial_segments = 48
	step.mesh = disc
	step.material_override = grey
	step.position = Vector3(0, 0.04, 0)
	_vp.add_child(step)
	for flame in _flames:  # those two hung outside the old, narrow picture
		flame.visible = false
	for x: float in WALL_TORCHES:
		_wall_torch(Vector3(x, 2.35, -1.05))


## Look straight at the character, but let the picture run on to the edges of this control: the
## camera's view is shifted, not turned, so the wall stays flat and the character looks the same.
func _aim_hall() -> void:
	if not skill_hall or _cam == null or size.y < 1.0:
		return
	var near := 0.05
	var per_px := 2.0 * near * tan(deg_to_rad(HALL_FOV * 0.5)) / hall_spot.size.y
	var off := size * 0.5 - hall_spot.get_center()
	_cam.set_frustum(per_px * size.y, Vector2(off.x, -off.y) * per_px, near, 60.0)


## An iron cup on a bracket, its flame, and the light it throws on the wall.
func _wall_torch(at: Vector3) -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.07, 0.065, 0.06)
	iron.roughness = 0.65
	iron.metallic = 0.4
	for part in [[0.1, 0.045, 0.2, -0.12], [0.115, 0.115, 0.035, -0.02], [0.03, 0.022, 0.55, -0.45]]:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = part[0]
		cm.bottom_radius = part[1]
		cm.height = part[2]
		mi.mesh = cm
		mi.material_override = iron
		mi.position = at + Vector3(0, part[3], 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vp.add_child(mi)
	_block(Vector3(0.05, 0.05, 0.3), at + Vector3(0, -0.4, -0.13), iron)
	_block(Vector3(0.16, 0.36, 0.04), at + Vector3(0, -0.4, -0.26), iron)
	var flame := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34, 0.62)
	quad.center_offset = Vector3(0, 0.27, 0)  # it grows and shrinks from the cup
	flame.mesh = quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _flame_picture()
	m.albedo_color = Color(1.5, 1.35, 1.2)
	flame.material_override = m
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = at + Vector3(0, -0.02, 0.02)
	_vp.add_child(flame)
	_flames.append(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.38)
	light.omni_range = 9.0
	light.omni_attenuation = 1.0
	light.position = at + Vector3(0, 0.35, 1.1)
	_vp.add_child(light)
	_torches.append(light)


## A soft teardrop of fire, painted in code.
static func _flame_picture() -> ImageTexture:
	var img := Image.create(64, 128, true, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 64:
			var up := 1.0 - (y + 0.5) / 128.0
			var half := 0.92 * pow(up, 0.45) * pow(1.0 - up, 0.85) * 1.25
			var u := absf((x + 0.5) / 32.0 - 1.0 + 0.16 * sin(up * 5.0)) / maxf(half, 0.001)
			var heat := clampf(1.0 - u, 0.0, 1.0)
			var c := Color(0.85, 0.2, 0.03).lerp(Color(1.0, 0.72, 0.25), smoothstep(0.1, 0.6, heat)).lerp(Color(1.0, 0.95, 0.7), smoothstep(0.55, 1.0, heat) * (1.0 - up * 0.7))
			c.a = smoothstep(0.0, 0.4, heat)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _block(box_size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	_vp.add_child(mi)
	return mi


## A pointed window of small green panes set in lead, painted in code.
static func _leaded_glass() -> ImageTexture:
	var w := 128
	var h := 480
	var img := Image.create(w, h, true, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := absf(x + 0.5 - w * 0.5) / (w * 0.5)
			var top := 115.0 * u  # the pointed head
			if y < top:
				continue
			var a := (x + y * 0.62) / 30.0
			var b := (x - y * 0.62) / 30.0
			var edge := minf(minf(fposmod(a, 1.0), 1.0 - fposmod(a, 1.0)), minf(fposmod(b, 1.0), 1.0 - fposmod(b, 1.0)))
			var pane := fposmod(sin(floorf(a) * 12.99 + floorf(b) * 78.23) * 43758.5, 1.0)  # each pane its own green
			var c := Color(0.09, 0.3, 0.14).lerp(Color(0.34, 0.72, 0.36), pane) * (0.75 + 0.45 * (1.0 - float(y) / h))
			if edge < 0.07 or u > 0.95 or y < top + 5.0 or absf(x - w * 0.5) < 2.0:
				c = Color(0.035, 0.045, 0.04)
			c.a = 1.0
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _mat(tex: Texture2D, normal: Texture2D, uv: Vector3, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = StoneStyle.grey(tex) if skill_hall else tex
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = normal
	m.roughness = 0.92
	m.uv1_scale = uv
	m.uv1_triplanar = skill_hall  # laid over the whole hall at one size, so the blocks run on unbroken
	if skill_hall:
		m.uv1_world_triplanar = tint.r < 0.9  # (the arch's stones each show their own face)
		m.uv1_scale = Vector3.ONE * (0.42 if tex == STONE else 0.6)
	return m


## Dress the model in the player's gear (rebuilds only when something changed).
func show_player(player: Player) -> void:
	if player == null or player.inventory == null:
		return
	_dress(player.inventory, player.net_body, player.net_color, player.stats.class_data.id if player.stats and player.stats.class_data else &"", player.net_face, player.net_style)


## Dress the model from saved data, no live player needed (the main menu).
## class_id: the character's class; inventory_dict: the save's "inventory" (empty
## = a brand-new character, shown in that class's starting gear).
func show_look(class_id: StringName, body: int, color: int, inventory_dict: Dictionary, face := "", style := "") -> void:
	var inv := Inventory.new()
	if inventory_dict.is_empty():
		for base in Classes.by_id(class_id).starting_items:
			var it := ItemInstance.make(base, 1, ItemInstance.Rarity.COMMON)
			inv.backpack.add(it)
			inv.equip(it.uid)
	else:
		inv.load_dict(inventory_dict)
	_dress(inv, body, color, class_id, face, style)


## Move the camera to one of VIEWS. Away from the hall the hero stands still, in better light.
func look(view: StringName) -> void:
	if view == _view:
		return
	if _view == &"hall":
		_yaw = deg_to_rad(20.0)
		_flourish = &""
		if _model:
			_model.play(&"Idle", 0.3)
	elif view == &"hall":
		_flourish_wait = 0.8
	_view = view
	_fill_light.visible = view != &"hall"
	var near := view == &"face"
	_fill_light.position = Vector3(-0.7, 2.1, 1.5) if near else Vector3(-1.1, 2.2, 3.0)
	_fill_light.omni_range = 3.0 if near else 6.0
	_fill_light.light_energy = 0.55 if near else 1.5
	if _cam_tween:
		_cam_tween.kill()
	_cam_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cam_tween.tween_property(_cam, "position", VIEWS[view][0], 0.7)
	_cam_tween.tween_property(_cam, "rotation_degrees:x", VIEWS[view][1], 0.7)


## With or without armor and weapon, from the next show_look on.
func show_gear(on: bool) -> void:
	_gear = on



## The whole screen is the hall (main menu): the camera stands back so the hero
## stands in the middle of a wide room, and the torches move in so they show
## between the side panels. Call once, before showing anyone.
func use_hall_framing() -> void:
	flourishes = true
	_cam.fov = 34.0
	_cam.position = HALL_CAM
	_cam.rotation_degrees = Vector3(-2.0, 0, 0)
	# Darker room, so the light falls in uneven warm pools (the Throne Hall look).
	_env.ambient_light_energy = 0.22
	_env.fog_density = 0.06
	_torch_energy = 1.5
	_key_light.light_energy = 2.4
	_key_light.spot_angle = 18.0
	for i in _torches.size():
		var side := -1.0 if i == 0 else 1.0
		# the flame sits in its sconce on the wall; its light hangs a little in front
		_flames[i].position = Vector3(side * 1.25, 2.0, -1.12)
		_flames[i].scale = Vector3(0.55, 0.55, 0.55)
		_flames[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_torches[i].position = _flames[i].position + Vector3(0, 0.1, 0.55)
		_torches[i].omni_range = 4.0
		# an iron sconce under each flame
		var sconce := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.02
		cm.height = 0.12
		sconce.mesh = cm
		sconce.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.09, 0.075, 0.06)
		iron.roughness = 0.6
		iron.metallic = 0.6
		sconce.material_override = iron
		sconce.position = _flames[i].position + Vector3(0, -0.08, 0)
		_vp.add_child(sconce)


func _dress(inv: Inventory, net_body: int, net_color: int, class_id := &"", face := "", style := "") -> void:
	var look: String = preload("res://assets/equipment/eq_outcast.gd").look_for(class_id)
	var main := inv.main_hand()
	var off := inv.off_hand()
	var weapon: WeaponData = main.base.weapon if main and main.base.weapon else null
	var shield: ShieldData = off.base.shield if off and off.base.shield and not (weapon and weapon.two_handed) else null
	var armor := {}
	var finish := {}
	for s in ["head", "shoulders", "chest", "legs", "hands", "feet", "cloak"]:
		var it: ItemInstance = inv.equipped.get(s)
		finish[s] = it.rarity if it else 0
		armor[s] = it.base.model_scene if it and it.base.model_scene else null
		if not _gear:
			armor[s] = null
	if not _gear:
		weapon = null
		shield = null
	if _view == &"face":
		armor["head"] = null   # any helmet comes off while the camera is on the face
	var key := "%s/%s/%s/%d/%d/%s/%s/%s" % [look, face, style, net_body, net_color, weapon.id if weapon else &"", shield.id if shield else &"", armor]
	key += str(finish)
	if key == _look_key and _model:
		return
	_look_key = key
	if _model == null:
		_model = CharacterModel.new()
		_model.body_tint = Color(0.42, 0.4, 0.37, 1)
		_model.idle_anim = &"Idle"
		var body := MANNEQUIN.instantiate()
		body.name = "Model"
		_model.add_child(body)
		_turntable.add_child(_model)
	_model.clear_hands()
	_model.both_hands = weapon != null and weapon.both_hands_always
	if weapon:
		_model.hands_choke = weapon.hands_choke
		_model.hands_apart = weapon.hands_apart
	if weapon and weapon.visual_scene:
		_model.attach_to_hand(weapon.visual_scene.instantiate(), "r")
	if shield and shield.visual_scene:
		_model.attach_to_hand(shield.visual_scene.instantiate(), "l")
	_model.set_face(face)
	_model.set_style(style)
	_model.set_body(net_body == 1)
	_model.set_outfit(true, net_body == 1, look)
	for s in armor:
		_model.set_armor(s, armor[s], finish[s])
	_model.set_tint(Classes.body_color(net_color, face))
	_has_shield = shield != null and weapon != null
	_has_weapon = weapon != null and not weapon.id == &"weapon_fists"
	# Leave headroom for the Wickstaff crook in the standard inventory portrait.
	if not skill_hall and not flourishes and _view == &"hall":
		_cam.fov = 35.0 if weapon and weapon.id == &"weapon_lantern_staff" else 30.0
	if _view != &"hall":
		return
	_flourish = &""
	_model.play(&"Idle", 0.2)
	# A new hero on the pedestal shows off straight away.
	if flourishes:
		_flourish_next = _signature()
		_flourish_wait = 0.8


# --- Idle flourishes --------------------------------------------------------------------------

## The hero's big move: banging the shield then roaring, or (no shield) a battle roar.
func _signature() -> StringName:
	return &"Shield_Bang_Roar" if _has_shield else &"Battle_Roar"


## Play a flourish now (by its name in idle_flourishes.gd). Returns false if it can't.
func play_flourish(clip: StringName) -> bool:
	if _model == null or not _model.is_inside_tree():
		return false
	var ap: AnimationPlayer = _model.find_children("*", "AnimationPlayer", true, false)[0]
	if not ap.has_animation_library(FLOURISH.LIB):
		var sk: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0]
		var lib: AnimationLibrary = FLOURISH.library(sk, ap)
		if lib == null:
			return false
		ap.add_animation_library(FLOURISH.LIB, lib)
	var anim := StringName("%s/%s" % [FLOURISH.LIB, clip])
	if not ap.has_animation(anim):
		return false
	_model.play(anim, 0.3, 1.0, true)
	_flourish = clip
	_flourish_last = clip
	_flourish_t = 0.0
	_cues_done = 0
	return true


func _pick_flourish() -> StringName:
	var pool: Array[StringName] = [_signature(), _signature(), &"Look_Around", &"Neck_Roll"]
	if _has_weapon:
		pool.append(&"Weapon_Check")
	pool = pool.filter(func(c: StringName) -> bool: return c != _flourish_last)
	return pool[randi() % pool.size()]


func _update_flourish(delta: float) -> void:
	if _model == null:
		return
	if _flourish != &"":
		_flourish_t += delta
		var cues: Array = FLOURISH.CUES.get(_flourish, [])
		while _cues_done < cues.size() and _flourish_t >= cues[_cues_done][0]:
			var cue: Array = cues[_cues_done]
			Audio.sfx(cue[1], Vector3.INF, -4.0, cue[2])
			_cues_done += 1
		# Blend back into the idle just before the clip ends.
		if _flourish_t >= FLOURISH.CLIPS[_flourish][1] - 0.35:
			_flourish = &""
			_model.play(&"Idle", 0.45)
			_flourish_wait = randf_range(FLOURISH_GAP.x, FLOURISH_GAP.y)
		return
	_flourish_wait -= delta
	if _flourish_wait <= 0.0:
		var next := _flourish_next if _flourish_next != &"" else _pick_flourish()
		_flourish_next = &""
		if not play_flourish(next):
			_flourish_wait = FLOURISH_GAP.y


func turn(amount: float) -> void:
	_yaw += amount


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if flourishes and _view == &"hall":
		_update_flourish(delta)
	# Right stick turns the character.
	var stick := Input.get_axis("look_left", "look_right")
	if absf(stick) > 0.2:
		_yaw += stick * delta * 2.5
	_turntable.rotation.y = lerp_angle(_turntable.rotation.y, _yaw, minf(1.0, delta * 12.0))
	for i in _torches.size():
		var f := sin(_t * 9.0 + i * 2.1) * 0.12 + sin(_t * 23.0 + i) * 0.08 + sin(_t * 3.1 + i * 4.0) * 0.1
		_torches[i].light_energy = _torch_energy * (1.0 + f)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoomed.emit(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif event is InputEventMouseMotion and _drag:
		_yaw += event.relative.x * 0.012
		accept_event()
