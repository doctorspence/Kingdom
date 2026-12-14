extends Node3D
## Assembles the newly generated Witch-Hunter landscape with Kingdom art assets.

const LAND := preload("res://levels/witch_hunter/witch_hunter_landscape_zone.gd")
const NATURE := preload("res://levels/witch_hunter/witch_hunter_landscape_nature.gd")
const LANDMARKS := [
	["HuntersRidge", "Hunter's Ridge", 85.0, 325.0],
	["RidgeCamp", "Ridge Camp", 55.0, 280.0],
	["BlackthornAbbey", "Blackthorn Abbey", 215.0, 270.0],
	["CemeteryHill", "Cemetery Hill", 170.0, 220.0],
	["WitchHunterSettlement", "Witch-Hunter Settlement", 105.0, 175.0],
	["BlackwoodForest", "Blackwood Forest", 305.0, 225.0],
	["OldKeepRuins", "Old Keep Ruins", 310.0, 320.0],
	["DrownedMire", "Drowned Mire", 25.0, 190.0],
	["MarshwatchOutpost", "Marshwatch Outpost", 35.0, 100.0],
	["TheHollow", "The Hollow", 200.0, 105.0],
	["ForgottenMonastery", "Forgotten Monastery", 295.0, 95.0],
	["SouthernExit", "Southern Exit", 180.0, 7.0]
]

var zone: ZoneTerrain

func _ready() -> void:
	var world := get_node("WorldEnvironment") as WorldEnvironment
	world.environment = world.environment.duplicate()
	world.environment.ambient_light_energy = 1.0
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.42, 0.48, 0.36)
	world.environment.fog_density = 0.002
	world.environment.volumetric_fog_enabled = false
	world.environment.adjustment_enabled = true
	world.environment.adjustment_brightness = 1.04
	world.environment.adjustment_contrast = 1.08
	world.environment.adjustment_saturation = 1.15
	zone = LAND.new()
	zone.name = "Terrain"
	var ground_material := load("res://levels/common/materials/terrain_pbr.tres").duplicate() as ShaderMaterial
	ground_material.set_shader_parameter("blend_sharpness", 5.5)
	ground_material.set_shader_parameter("normal_strength", 0.75)
	zone.material = ground_material
	zone.water_material = load("res://levels/common/materials/water.tres")
	add_child(zone)
	_add_routes()
	var nature := Node3D.new()
	nature.name = "KingdomEnvironmentArt"
	nature.set_script(NATURE)
	add_child(nature)
	for data in LANDMARKS:
		var mark := Marker3D.new()
		mark.name = data[0]
		var mx: float = data[2]
		var my: float = data[3]
		mark.position = Vector3(mx - 180.0, zone.height_at(mx - 180.0, 180.0 - my), 180.0 - my)
		add_child(mark)
		var title := Label3D.new()
		title.text = data[1]
		title.position = Vector3(0, 5.0, 0)
		title.font_size = 44
		title.outline_size = 10
		title.modulate = Color(1.0, 0.84, 0.52)
		title.no_depth_test = true
		mark.add_child(title)

func _add_routes() -> void:
	_add_route_ribbons(zone.roads, 4.6, Color(0.46, 0.36, 0.23), "MainRoads")
	_add_route_ribbons(zone.tracks, 2.2, Color(0.34, 0.30, 0.21), "MountainTrails")

func _add_route_ribbons(lines: Array[PackedVector2Array], width: float, color: Color, label: String) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in lines:
		for segment in range(line.size() - 1):
			var a := line[segment]
			var b := line[segment + 1]
			var steps := maxi(1, int(ceil(a.distance_to(b) / 1.8)))
			for step in steps:
				var p0 := a.lerp(b, float(step) / steps)
				var p1 := a.lerp(b, float(step + 1) / steps)
				var side := (p1 - p0).normalized().orthogonal() * width * 0.5
				var v0 := _road_vertex(p0 - side)
				var v1 := _road_vertex(p0 + side)
				var v2 := _road_vertex(p1 - side)
				var v3 := _road_vertex(p1 + side)
				for vertex in [v0, v2, v1, v1, v2, v3]:
					surface.set_normal(Vector3.UP)
					surface.add_vertex(vertex)
	var road := MeshInstance3D.new()
	road.name = label
	road.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	material.albedo_color = color
	road.material_override = material
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road)

func _road_vertex(p: Vector2) -> Vector3:
	return Vector3(p.x, zone.height_at(p.x, p.y) + 0.18, p.y)
func _exit_tree() -> void:
	if is_instance_valid(zone):
		zone.free()
