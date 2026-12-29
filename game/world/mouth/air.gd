extends "res://game/world/mouth/mouth_part.gd"
## The light and air of the Gullet's mouth (art pass 2026-12-29, docs/gullet_mouth/BRIEF.md). All light comes from things
## you can see:
##  - by day the sun through a break in the clouds: one shadowed spot lamp, narrow and far off so its rays are nearly
##    parallel, raking in from the upper left and in front (the game's own sun does not reach this east face). It follows
##    the day and the rain, fades out towards dusk and is out at night;
##  - a fire basket in the yard and a lantern on the right door post, low by day, the warm pools of the night;
##  - a shaft of dust with slow motes in front of the rock on the left.
## The murk is thinned and the picture warmed near the mouth only, eased with the camera's distance. DayNight rewrites
## those values every frame and this node runs after it, so nothing sticks. Underground all of it is off.

const BEAM := preload("res://game/world/mouth/air_beam.gdshader")
const BASKET := preload("res://assets/props/lighting/LT01_fire_basket.scn")
const CPA := preload("res://assets/outpost/castle_approach/castle_approach.gd")

## Camera distance from the mouth (metres) where the grade is complete and where it is gone.
const NEAR := 18.0
const FAR := 34.0
## The sun lamp: the way it shines, the spot it is aimed at, how far off it stands.
const SUN_DIR := Vector3(18.0, -21.0, -16.0)
const SUN_AIM := Vector3(0.0, 2.5, 4.0)
const SUN_FAR := 55.0
const SUN_ANGLE := 16.0
const SUN_ENERGY := 6.8
const SUN_COLOR := Color(1.0, 0.92, 0.81)
const SUN_LOW := Color(1.0, 0.8, 0.62)   # early and late
## What is left of the zone's air near the mouth by day.
const DEPTH_LEFT := 0.2
const VOL_LEFT := 0.22
const GROUND_FOG_LEFT := 0.08
## The sky fill in the high corners.
const FILL := 1.4
## The layer bit that marks what the sun lamp's shadow is made of; the smallest piece (metres) of each part that
## counts, and how far from the door.
const CASTERS := 1 << 14
const SHADOW_SIZE := {"Cliff": 1.0, "Portal": 0.7, "Yard": 0.8}
const SHADOW_REACH := 11.0
## How thick the black air down the tunnel is.
const DEEP := 0.45
## Night keeps this share of the clearing.
const NIGHT_KEEP := 0.7
## The dust shafts: from, to (the way the sun shines), radius, strength.
const BEAMS := [[Vector3(-11.0, 9.0, 7.5), 12.0, 2.5, 0.06], [Vector3(-12.5, 8.0, 4.8), 10.0, 1.6, 0.042]]

var _sun: SpotLight3D
var _clear: FogMaterial
var _deep: FogMaterial
var _beams: Array[ShaderMaterial] = []
var _motes: GPUParticles3D
var _mote_mat: StandardMaterial3D
var _basket: OmniLight3D
var _lamp: OmniLight3D
var _fills: Array[OmniLight3D] = []
var _ground_fogs: Array[Node] = []
var _look := 0.0
var _who := 0.0


func build() -> void:
	process_priority = 100   # after DayNight has set this frame's air, and after GroundFog
	_build_sun()
	_build_fires()
	_build_dust()
	_build_fills()
	_tag_casters.call_deferred()


## The rock, the timber and the carter's load within reach of the door throw the sun's shadows; grass, pebbles, the far
## walls and anything small do not.
func _tag_casters() -> void:
	for part: Node in get_parent().get_children():
		var least: float = SHADOW_SIZE.get(String(part.name), 0.0)
		if least <= 0.0:
			continue
		for n: Node in part.find_children("*", "GeometryInstance3D", true, false):
			var g := n as GeometryInstance3D
			if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				continue
			var box := g.get_aabb()
			var size := box.size * g.global_basis.get_scale().abs()
			if g is MultiMeshInstance3D:   # one piece's size, not the whole scatter's
				var mm := (g as MultiMeshInstance3D).multimesh
				size = mm.mesh.get_aabb().size if mm and mm.mesh else Vector3.ZERO
			var mid := to_local(g.global_transform * box.get_center())
			var near := g is MultiMeshInstance3D or (Vector2(mid.x, mid.z).length() < SHADOW_REACH and mid.z > -0.6 and mid.y < 10.0)   # (the sun is in front and high: the crag behind, far up and far out, shades nothing you see)
			if maxf(size.x, maxf(size.y, size.z)) >= least and near:
				g.layers |= CASTERS


## Characters come and go: they keep their shadow in the sun too (the map is redrawn only while one near it moves).
func _tag_characters() -> void:
	for who: Node in get_tree().get_nodes_in_group(&"player") + get_tree().get_nodes_in_group(&"enemy"):
		var at := who as Node3D
		if at == null or to_local(at.global_position).length() > 30.0:
			continue
		for n: Node in at.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).layers |= CASTERS


## The pale sky over the quarry thrown back into the two high corners, so the far walls keep their shape instead of
## going black. Weak, high up, no shadow, gone at night.
func _build_fills() -> void:
	for at: Vector3 in [Vector3(-12.0, 14.0, 10.0), Vector3(15.0, 12.0, 8.0)]:
		var l := OmniLight3D.new()
		l.position = at
		l.omni_range = 17.0
		l.omni_attenuation = 1.0
		l.light_color = Color(0.82, 0.76, 0.66)
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.light_energy = 0.0
		add_child(l)
		_fills.append(l)


func _build_sun() -> void:
	_sun = SpotLight3D.new()
	var dir := SUN_DIR.normalized()
	_sun.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), SUN_AIM - dir * SUN_FAR)
	_sun.spot_range = 74.0
	_sun.spot_angle = SUN_ANGLE
	_sun.spot_attenuation = 0.0
	_sun.spot_angle_attenuation = 1.5
	_sun.light_color = SUN_COLOR
	_sun.light_energy = 0.0
	_sun.light_specular = 0.35
	_sun.light_volumetric_fog_energy = 0.6
	_sun.shadow_enabled = true
	_sun.shadow_bias = 0.04
	_sun.shadow_normal_bias = 1.0
	_sun.shadow_blur = 1.6
	# Only what is tagged throws a shadow from this lamp (_tag_casters): the big shapes near the door. So its shadow
	# costs little, and as nothing tagged sways in the wind the engine keeps the picture until something moves.
	_sun.shadow_caster_mask = CASTERS
	_sun.set_meta(&"own_shadow", true)   # ShadowBudget leaves it alone: it stands too far off to be counted by distance
	_sun.light_projector = _clouds(_sun.transform, tan(deg_to_rad(SUN_ANGLE)))
	add_child(_sun)


## The break in the clouds the sun comes through, as a picture in front of the lamp: full on the shelf, the door and the
## yard, broken cloud shadow over the crag above and off to the left, so the lit rock stands out against it.
func _clouds(lamp: Transform3D, spread: float) -> ImageTexture:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 1229
	noise.frequency = 0.2
	noise.fractal_octaves = 3
	for iy in N:
		for ix in N:
			# Where this texel's ray lands: the yard floor, or the face of the shelf if it gets there first.
			var ray := lamp.basis * Vector3(((ix + 0.5) / N * 2.0 - 1.0) * spread, (1.0 - (iy + 0.5) / N * 2.0) * spread, -1.0)
			var t := -lamp.origin.y / ray.y
			if lamp.origin.z + ray.z * t < 1.0:
				t = (1.0 - lamp.origin.z) / ray.z
			var p := lamp.origin + ray * t
			var n := noise.get_noise_3d(p.x, p.y, p.z)
			var x := p.x + 3.0 * n
			var light := lerpf(0.08, 1.0, smoothstep(-9.6, -6.6, x))        # the crag off to the left
			light *= lerpf(1.0, 0.3, smoothstep(6.0, 10.0, p.y + 2.5 * n))   # the heights
			light *= lerpf(1.0, 0.45, smoothstep(10.0, 15.0, x))             # and off to the right
			light *= lerpf(1.0, 0.4, smoothstep(10.5, 15.0, p.z + 3.0 * n))  # the near foreground
			light *= 0.9 + 0.3 * n
			light = clampf(light, 0.0, 1.0)
			img.set_pixel(ix, iy, Color(light, light, light))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_fires() -> void:
	var basket := BASKET.instantiate() as Node3D
	basket.position = Vector3(4.6, ground(4.6, 7.4), 7.4)
	add_child(basket)
	_basket = _light_of(basket)
	if _basket:
		_basket.light_volumetric_fog_energy = 0.12
	# The lantern on the right door post, hung from a short iron arm.
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.09, 0.085, 0.08)
	iron.metallic = 0.6
	iron.roughness = 0.6
	var arm := BoxMesh.new()
	arm.size = Vector3(0.05, 0.05, 0.6)
	put(arm, Transform3D(Basis.IDENTITY, Vector3(1.95, 2.74, 1.12)), iron, 60.0, false)
	var stay := BoxMesh.new()
	stay.size = Vector3(0.035, 0.035, 0.5)
	put(stay, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(40.0)), Vector3(1.95, 2.58, 1.02)), iron, 60.0, false)
	var lamp := CPA.iron_lantern()
	lamp.position = Vector3(1.95, 2.69, 1.36)
	add_child(lamp)
	_lamp = _light_of(lamp)
	if _lamp:
		_lamp.light_volumetric_fog_energy = 0.12
	for m: Node in lamp.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _light_of(n: Node) -> OmniLight3D:
	var found := n.find_children("*", "OmniLight3D", true, false)
	return found[0] as OmniLight3D if not found.is_empty() else null


func _build_dust() -> void:
	# The zone's murk thinned where the mouth is, seen from anywhere.
	var fog := FogVolume.new()
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	fog.size = Vector3(46.0, 34.0, 40.0)
	fog.position = Vector3(0.0, 7.0, 7.0)
	_clear = FogMaterial.new()
	_clear.edge_fade = 0.3
	_clear.height_falloff = 0.0
	_clear.density = 0.0
	fog.material = _clear
	add_child(fog)
	# Gloom down the tunnel as seen from outside: the way in reads black and deep. Gone as you step up to it.
	var gloom := FogVolume.new()
	gloom.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	gloom.size = Vector3(3.2, 3.6, 8.4)
	gloom.position = Vector3(0.0, 1.8, -4.6)
	_deep = FogMaterial.new()
	_deep.albedo = Color.BLACK
	_deep.edge_fade = 0.4
	_deep.height_falloff = 0.0
	_deep.density = 0.0
	gloom.material = _deep
	add_child(gloom)
	var dir := SUN_DIR.normalized()
	for b: Array in BEAMS:
		var from: Vector3 = b[0]
		var to := from + dir * float(b[1])
		var r: float = b[2]
		var mid := (from + to) * 0.5
		var box := BoxMesh.new()
		box.size = (to - from).abs() + Vector3.ONE * r * 3.4
		var mat := ShaderMaterial.new()
		mat.shader = BEAM
		mat.set_shader_parameter(&"from_point", from - mid)
		mat.set_shader_parameter(&"to_point", to - mid)
		mat.set_shader_parameter(&"radius", r)
		mat.set_meta(&"strength", b[3])
		_beams.append(mat)
		put(box, Transform3D(Basis.IDENTITY, mid), mat, 70.0, false)
	# Motes turning slowly in the first shaft.
	var from: Vector3 = BEAMS[0][0]
	var axis := dir * float(BEAMS[0][1])
	_motes = GPUParticles3D.new()
	_motes.amount = 260
	_motes.lifetime = 12.0
	_motes.preprocess = 12.0
	_motes.randomness = 1.0
	_motes.position = from + axis * 0.55
	_motes.visibility_aabb = AABB(Vector3(-6, -6, -6), Vector3(12, 12, 12))
	_motes.visibility_range_end = 30.0
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(3.2, 3.6, 2.6)
	pm.direction = Vector3(1, -0.3, 0.2)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.09
	pm.gravity = Vector3(0.0, -0.006, 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.15
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.06
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture1D.new()
	tex.gradient = ramp
	pm.color_ramp = tex
	_motes.process_material = pm
	var round_ := GradientTexture2D.new()
	var dot_ := Gradient.new()
	dot_.set_color(0, Color.WHITE)
	dot_.set_color(1, Color(1, 1, 1, 0))
	round_.gradient = dot_
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(0.5, 0.0)
	round_.width = 16
	round_.height = 16
	_mote_mat = StandardMaterial3D.new()
	_mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mote_mat.vertex_color_use_as_albedo = true
	_mote_mat.albedo_texture = round_
	_mote_mat.disable_fog = true
	_mote_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_mote_mat.distance_fade_min_distance = 0.8
	_mote_mat.distance_fade_max_distance = 3.0
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.028
	quad.material = _mote_mat
	_motes.draw_pass_1 = quad
	add_child(_motes)


func _process(delta: float) -> void:
	if _sun == null:
		return
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	var night := DayNight.night
	var open := 1.0 - DayNight.cave
	# How much of the sun gets through: the day's arc, the clouds that come with the rain.
	var sun := 1.0
	var low := 0.0
	var wet := 0.0
	if dn:
		wet = dn.rain_amount
		var arc := clampf(dn.time / dn.day_share(), 0.0, 1.0)
		sun = smoothstep(0.0, 0.14, arc) * (1.0 - smoothstep(0.78, 0.99, arc))
		low = 1.0 - smoothstep(0.05, 0.28, minf(arc, 1.0 - arc))
	sun *= (1.0 - night) * (1.0 - 0.9 * wet) * open
	_sun.light_energy = SUN_ENERGY * sun
	_sun.light_color = SUN_COLOR.lerp(SUN_LOW, low)
	_sun.visible = sun > 0.01
	for l in _fills:
		l.light_energy = FILL * (0.3 if l.position.x < 0.0 else 1.0) * (1.0 - night) * (1.0 - 0.6 * wet) * open
		l.visible = l.light_energy > 0.01
	for m in _beams:
		m.set_shader_parameter(&"strength", float(m.get_meta(&"strength")) * sun)
		m.set_shader_parameter(&"tint", SUN_COLOR.lerp(SUN_LOW, low))
	_mote_mat.albedo_color = Color(1.0, 0.86, 0.64, 0.55 * sun)
	_motes.visible = sun > 0.05
	# The fires burn all day; at night they are what you see by.
	var dark := maxf(night, 0.5 * wet)
	if _basket:
		_basket.set(&"base_energy", lerpf(0.4, 3.0, dark))
		_basket.omni_range = lerpf(6.0, 11.0, dark)
	if _lamp:
		_lamp.set(&"base_energy", lerpf(0.25, 1.7, dark))
		_lamp.omni_range = lerpf(4.5, 7.0, dark)

	_who -= delta
	if _who <= 0.0:
		_who = 2.0
		_tag_characters()

	var env: Environment = dn.environment.environment if dn and dn.environment else null
	if env == null:   # (nothing would put these values back)
		return
	var keep := lerpf(1.0, NIGHT_KEEP, night) * open
	_clear.density = -env.volumetric_fog_density * (1.0 - VOL_LEFT) * keep * (1.0 - 0.4 * wet)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := to_local(cam.global_position)
	_deep.density = DEEP * smoothstep(1.5, 8.0, p.z) * open
	var w := (1.0 - smoothstep(NEAR, FAR, Vector2(p.x, p.z).length())) * open
	if w <= 0.0:
		return
	var a := w * keep * (1.0 - 0.45 * wet)   # the air
	env.fog_density *= lerpf(1.0, DEPTH_LEFT, a)
	env.fog_height_density *= 1.0 - a
	env.volumetric_fog_density *= lerpf(1.0, VOL_LEFT, a)
	# GroundFog sets its thickness every frame before this; scaled here, not stored.
	_look -= delta
	if _look <= 0.0:   # (zones load as you walk; the search is not for every frame)
		_look = 3.0
		_ground_fogs = get_tree().root.find_children("GroundFog", "MeshInstance3D", true, false)
	for f: Variant in _ground_fogs:
		if not is_instance_valid(f):
			continue
		var mat := (f as MeshInstance3D).material_override as ShaderMaterial
		if mat and (f as MeshInstance3D).visible:
			mat.set_shader_parameter(&"thickness", float(mat.get_shader_parameter(&"thickness")) * lerpf(1.0, GROUND_FOG_LEFT, a))
	var d := w * (1.0 - night)   # the daytime picture
	if d <= 0.0:
		return
	var fair := d * (1.0 - 0.7 * wet)
	# Less of the flat grey shade light, and warmer, so shade is deep but readable and the sun stands out.
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.56, 0.49, 0.42), 0.8 * d)
	env.ambient_light_energy *= lerpf(1.0, 0.65, fair)
	env.adjustment_saturation = lerpf(env.adjustment_saturation, 0.7, d)
	env.adjustment_contrast = lerpf(env.adjustment_contrast, 1.13, fair)
	env.tonemap_exposure *= lerpf(1.0, 1.08, fair)
	env.ssao_intensity = lerpf(env.ssao_intensity, 2.3, d)
