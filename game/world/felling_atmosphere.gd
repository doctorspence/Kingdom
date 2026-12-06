extends Node3D
## The felled clearing on Mill Lane lets the sky in. Three small things, all local
## to the clearing and all scaled down towards night:
##  - a negative-density fog volume thins the volumetric fog over the clearing;
##  - while the camera is in the clearing, the zone's plain depth fog and low
##    ground fog are thinned a little (eased in over the last few metres of the
##    lane, so it feels like the trees opening up). DayNight rewrites those values
##    every frame, and this node runs after it, so nothing sticks once you leave;
##  - one soft unshadowed light lifts the ground and the woodyard.
## Nothing else in the zone is touched.

const CENTER := Vector2(-124.0, -78.0)
const RADIUS := 30.0
## Camera distance from the centre where the opening starts and is complete.
const EDGE_OUT := 40.0
const EDGE_IN := 20.0
## How much of the zone's fog the clearing removes at its middle, by day (night keeps NIGHT_KEEP of it).
const VOL_CLEAR := 0.75
const DEPTH_CLEAR := 0.5
const GROUND_CLEAR := 0.7
const NIGHT_KEEP := 0.4

@export var terrain: SculptedTerrain

var _mat: FogMaterial
var _light: OmniLight3D
var _env: Environment


func _ready() -> void:
	process_priority = 100  # after DayNight has set the day's fog for this frame
	_build.call_deferred()


func _build() -> void:
	if terrain == null:
		return
	terrain.height_at(0, 0)
	var y := terrain.height_at(CENTER.x, CENTER.y)
	var at := Vector3(CENTER.x, y, CENTER.y) - position  # zone metres, the node's own place taken off
	var fog := FogVolume.new()
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	fog.size = Vector3(RADIUS * 2.0, 34.0, RADIUS * 2.0)
	_mat = FogMaterial.new()
	_mat.edge_fade = 0.2
	_mat.height_falloff = 0.0
	_mat.density = 0.0
	fog.material = _mat
	fog.position = at + Vector3(0, 12.0, 0)
	add_child(fog)
	_light = OmniLight3D.new()
	_light.shadow_enabled = false
	_light.omni_range = 34.0
	_light.omni_attenuation = 1.2
	_light.light_color = Color(0.78, 0.82, 0.86)
	_light.light_energy = 0.0
	_light.light_volumetric_fog_energy = 0.0
	_light.light_specular = 0.0
	_light.position = at + Vector3(0, 9.0, 0)
	add_child(_light)


func _process(_delta: float) -> void:
	if _mat == null:
		return
	if _env == null:
		var we := get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
		if we:
			_env = we.environment
		if _env == null:
			return
	var night := DayNight.night
	var keep := lerpf(1.0, NIGHT_KEEP, night)  # how much of the day's effect remains
	# The volume cancels part of the day's global volumetric density, wherever you look from.
	_mat.density = -_env.volumetric_fog_density * VOL_CLEAR * keep
	_light.light_energy = lerpf(0.9, 0.0, night)
	# The camera's own opening-up weight.
	var cam := get_viewport().get_camera_3d()
	if cam == null or DayNight.cave > 0.0:
		return
	var p := cam.global_position - global_position  # zone metres
	var w := 1.0 - smoothstep(EDGE_IN, EDGE_OUT, Vector2(p.x, p.z).distance_to(CENTER))
	w *= keep
	if w <= 0.0:
		return
	_env.fog_density *= 1.0 - DEPTH_CLEAR * w
	_env.fog_height_density *= 1.0 - GROUND_CLEAR * w
	_env.volumetric_fog_density *= 1.0 - 0.3 * w
