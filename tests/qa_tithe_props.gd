extends Node
## QA close-up of every library prop the Tithelands overhaul dressing uses (qa-reviewer), to look for
## faction marks (red crosses) or anything modern. Windowed:
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- qa_tithe_props
## Saves user://shots/qa_tithe_props_<n>.png, 18 props a picture (6 x 3), labelled by ID.

const PROPS := [
	"res://assets/hideout/Camp_Equipment/bedding_rolled.scn",
	"res://assets/hideout/Camp_Equipment/bedding_straw.scn",
	"res://assets/hideout/Camp_Equipment/tent_small.scn",
	"res://assets/hideout/Environmental_Props/weapon_rack.scn",
	"res://assets/hideout/Mining_Equipment/rubble_small.scn",
	"res://assets/outpost/blacksmith/BS03_anvil_on_stump.scn",
	"res://assets/outpost/blacksmith/BS12_coal_pile.scn",
	"res://assets/outpost/blacksmith/BS13_firewood_stack.scn",
	"res://assets/outpost/blacksmith/BS14_quenching_barrel.scn",
	"res://assets/outpost/blacksmith/BS15_water_bucket.scn",
	"res://assets/outpost/blacksmith/BS18_iron_tools.scn",
	"res://assets/outpost/blacksmith/BS21_ash_pile.scn",
	"res://assets/outpost/carpenter/CR05_wooden_mallet.scn",
	"res://assets/outpost/carpenter/CR08_cut_logs.scn",
	"res://assets/outpost/carpenter/CR11_wooden_cart.scn",
	"res://assets/outpost/carpenter/CR12_cart_wheels.scn",
	"res://assets/outpost/castle_approach/CP07_movable_timber_barricade.scn",
	"res://assets/outpost/castle_approach/CP17_iron_lantern.scn",
	"res://assets/outpost/cottages/CO06_vegetable_garden.scn",
	"res://assets/outpost/cottages/CO07_garden_fence.scn",
	"res://assets/outpost/cottages/CO08_clothesline.scn",
	"res://assets/outpost/cottages/CO09_hanging_linen.scn",
	"res://assets/outpost/cottages/CO10_laundry_basket.scn",
	"res://assets/outpost/cottages/CO12_animal_pen.scn",
	"res://assets/outpost/cottages/CO13_chicken_coop.scn",
	"res://assets/outpost/cottages/CO15_household_tools.scn",
	"res://assets/outpost/environment/ENV19_tree_stumps.scn",
	"res://assets/outpost/inn/IN03_outdoor_bench.scn",
	"res://assets/outpost/inn/IN06_wooden_stools.scn",
	"res://assets/outpost/inn/IN09_wooden_mugs.scn",
	"res://assets/outpost/inn/IN11_cooking_pot.scn",
	"res://assets/outpost/inn/IN13_firewood_basket.scn",
	"res://assets/outpost/market/MK06_fruit_basket.scn",
	"res://assets/outpost/market/MK07_vegetable_basket.scn",
	"res://assets/outpost/market/MK08_grain_sacks.scn",
	"res://assets/outpost/market/MK09_bread_basket.scn",
	"res://assets/outpost/market/MK14_clay_pots.scn",
	"res://assets/outpost/market/MK15_ceramic_jugs.scn",
	"res://assets/outpost/market/MK16_wooden_bowls.scn",
	"res://assets/outpost/props/DT01_abandoned_wooden_bucket.scn",
	"res://assets/outpost/props/DT02_broken_crate.scn",
	"res://assets/outpost/props/DT03_empty_sack.scn",
	"res://assets/outpost/props/DT04_wooden_spoon.scn",
	"res://assets/outpost/props/DT05_clay_plate.scn",
	"res://assets/outpost/props/DT07_old_iron_chain.scn",
	"res://assets/outpost/props/DT08_rusted_tools.scn",
	"res://assets/outpost/props/DT10_broken_wagon_wheel.scn",
	"res://assets/outpost/props/DT12_scattered_firewood.scn",
	"res://assets/outpost/props/DT14_stone_piles.scn",
	"res://assets/outpost/props/DT15_animal_tracks_and_hoofprints.scn",
	"res://assets/outpost/props/DT20_abandoned_spear.scn",
	"res://assets/outpost/stable/ST04_rectangular_hay_bales.scn",
	"res://assets/outpost/stable/ST05_loose_hay_piles.scn",
	"res://assets/outpost/stable/ST07_wooden_feeding_trough.scn",
	"res://assets/outpost/stable/ST08_water_trough.scn",
	"res://assets/outpost/stable/ST12_hitching_post.scn",
	"res://assets/outpost/stable/ST13_horse_fence_section.scn",
	"res://assets/outpost/stable/ST14_stable_gate.scn",
	"res://assets/outpost/stable/ST23_wheelbarrow.scn",
	"res://assets/outpost/vfx/FX04_wall_mounted_lantern.scn",
	"res://assets/outpost/vfx/FX09_campfire.scn",
	"res://assets/props/bones/BN07_body_under_cloth.scn",
	"res://assets/props/camp/CM01_leanto_tent.scn",
	"res://assets/props/camp/CM03_travel_pack.scn",
	"res://assets/props/camp/CM05_water_skin.scn",
	"res://assets/props/lighting/LT04_lantern_post.scn",
	"res://assets/props/lighting/LT07_shrine_candles.scn",
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var per := 18
	var batch := 0
	while batch * per < PROPS.size():
		var root := Node3D.new()
		get_tree().root.add_child(root)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0.35, 0.37, 0.4)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.75, 0.75, 0.75)
		root.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50, 30, 0)
		root.add_child(sun)
		var floor := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(60, 60)
		floor.mesh = pm
		root.add_child(floor)
		for i in per:
			var k := batch * per + i
			if k >= PROPS.size():
				break
			var ps := load(PROPS[k]) as PackedScene
			var at := Vector3(-10.0 + (i % 6) * 4.0, 0, -3.5 + (i / 6) * 3.5)
			var lbl := Label3D.new()
			lbl.text = String(PROPS[k]).get_file().get_basename().substr(0, 5)
			lbl.position = at + Vector3(0, 0.05, 1.2)
			lbl.rotation_degrees = Vector3(-60, 0, 0)
			lbl.pixel_size = 0.006
			lbl.modulate = Color.BLACK
			root.add_child(lbl)
			if ps == null:
				print("QA missing ", PROPS[k])
				continue
			var n := ps.instantiate() as Node3D
			root.add_child(n)
			n.position = at
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.position = Vector3(0, 8.5, 9.0)
		cam.look_at(Vector3(0, 0.3, 0))
		cam.current = true
		for f in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/qa_tithe_props_%d.png" % batch)
		root.free()
		batch += 1
	print("QA saved %d pictures" % batch)
	get_tree().quit()
