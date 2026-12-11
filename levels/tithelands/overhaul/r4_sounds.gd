extends Node3D
## Tithelands overhaul round 4: positional ambient sounds, all on the Ambience bus (owner: sound, gameplay-programmer).
## Plan: docs/tithelands_overhaul/ROUND4_PLAN.md item C. Local-only: nothing synced, no collision, no gameplay effect.
##   Crickets   at night, from 3 emitters in grassy spots around you (not on roads, not in the village or the camp); fade in
##              with DayNight.night, quieter in rain, silent in the Gullet.
##   Birdsong   by day from trees (2 pooled emitters, random gaps); a stronger dawn chorus while night is falling through
##              ~0.6..0.2; fewer at noon; none at night or in rain.
##   Leaves     one rustle loop at the nearest tree cluster (the great oak counts extra); stronger at night and in rain.
##              zone_audio.gd's global forest and wind beds are untouched.
##   Events     the "ambient_crows" group's took_off(where, birds) plays a caw and wing flaps; the "ambient_life" group's
##              flushed(where, kind) plays a small-bird flutter or a tiny rabbit rustle (through Audio.sfx, cues in SfxLibrary).
## At most 6 looping/song players (3 + 1 + 2) plus the odd short one-shot. Sounds are synthesised by tools/synth_ambience.gd.
## Skipped in headless unless run_headless is set (the checks do that).

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const R4 := "res://assets/audio/ambience/r4/"
const BUS := &"Ambience"
const SILENT_DB := -60.0

@export var terrain: ZoneTerrain
## Test scenes turn this on; headless runs skip everything otherwise.
@export var run_headless := false
## Seconds to fade a layer in or out (the checks shorten it).
@export var fade := 3.0

## Problems found by KeepOut.check for this node's placed pieces (read by tests/tithe_overhaul_check.gd). Nothing here is solid.
var violations := PackedStringArray()

const GREAT_OAK := Vector2(-10.0, 103.0)
const VILLAGE := Vector2(-3.0, 108.0)
const VILLAGE_R := 30.0
const CAMP := Vector2(40.0, 128.0)
const CAMP_R := 16.0
const ROAD_CLEAR := 9.0
const CRICKET_COUNT := 3
const SONG_COUNT := 2
const CRICKET_DB := -10.0
const LEAF_DB := -14.0
const SONG_DB := -7.0

## Loudness each layer wants right now, 0..1 (read by the checks).
var targets := {&"crickets": 0.0, &"birds": 0.0, &"leaves": 0.0}
var levels := {&"crickets": 0.0, &"birds": 0.0, &"leaves": 0.0}
var day_night: DayNight
## True while the night is ending (sticky: set when `night` drops, cleared when it rises). Checks may set it.
var falling := false
## Checks put a Vector3 here to stand in for the camera.
var listener_override = null
var trees := PackedVector3Array()
var songs_played := 0
## Distant owl hoots heard (night only, every 25-60 s).
var owls_played := 0
var _owl_wait := 20.0

var _active := false
var _crickets: Array[AudioStreamPlayer3D] = []
var _cricket_set: Array[bool] = []
var _leaf: AudioStreamPlayer3D
var _leaf_set := false
var _songs: Array[AudioStreamPlayer3D] = []
var _song_streams: Array[AudioStream] = []
var _song_wait := 3.0
var _prev_night := -1.0
var _sample_wait := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if DisplayServer.get_name() == "headless" and not run_headless:
		set_process(false)
		return
	_active = true
	_rng.randomize()
	if day_night == null:
		day_night = get_parent().get_node_or_null("DayNight") as DayNight
	var loops: Array[AudioStream] = [_loop(R4 + "cricket_loop_a.wav"), _loop(R4 + "cricket_loop_b.wav")]
	for i in CRICKET_COUNT:
		var p := _player(loops[0 if i < 2 else 1], 38.0, 5.0)
		p.pitch_scale = [1.0, 0.94, 1.07][i]
		_crickets.append(p)
		_cricket_set.append(false)
	_leaf = _player(_loop(R4 + "leaf_rustle_loop.wav"), 48.0, 9.0)
	for f in ["bird_chaffinch", "bird_wren", "bird_tit", "bird_blackbird", "bird_robin"]:
		var s := load(R4 + f + ".wav") as AudioStream
		if s:
			_song_streams.append(s)
	for i in SONG_COUNT:
		_songs.append(_player(null, 75.0, 14.0))
	_connect_groups.call_deferred()
	# trees and the other nodes finish a few frames after the scene: read the trees and look for the groups again a bit later
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		_read_trees()
		_connect_groups())
	get_tree().create_timer(8.0).timeout.connect(_connect_groups)


func _player(stream: AudioStream, max_dist: float, unit: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = BUS
	p.max_distance = max_dist
	p.unit_size = unit
	p.volume_db = SILENT_DB
	add_child(p)
	return p


func _loop(path: String) -> AudioStream:
	var s := load(path) as AudioStreamWAV
	if s == null:
		return null
	s = s.duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


# --- Events from the crow and life nodes ---------------------------------------------------

## Connects to every node in the two groups (safe to call again: it never connects twice, and empty groups are fine).
func _connect_groups() -> void:
	if not _active or not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(&"ambient_crows"):
		if n.has_signal(&"took_off") and not n.is_connected(&"took_off", _on_took_off):
			n.connect(&"took_off", _on_took_off)
	for n in get_tree().get_nodes_in_group(&"ambient_life"):
		if n.has_signal(&"flushed") and not n.is_connected(&"flushed", _on_flushed):
			n.connect(&"flushed", _on_flushed)


func _on_took_off(where: Vector3, birds: int) -> void:
	if DayNight.cave > 0.5:
		return
	Audio.sfx(&"crow_takeoff", where)  # a caw with a burst of wingbeats under it
	if birds >= 4:
		get_tree().create_timer(0.25).timeout.connect(func() -> void:
			Audio.sfx(&"crow", where + Vector3(_rng.randf_range(-2.0, 2.0), 1.0, _rng.randf_range(-2.0, 2.0)), 0.0, 0.9))


func _on_flushed(where: Vector3, kind: StringName) -> void:
	if DayNight.cave > 0.5:
		return
	if kind == &"small_birds":
		Audio.sfx(&"bird_flutter", where)
	elif kind == &"rabbit" or kind == &"hare":
		Audio.sfx(&"rabbit_rustle", where)


# --- The layers ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	tick(delta)


## One step of the sound logic (the checks call this directly).
func tick(delta: float) -> void:
	if not _active:
		return
	_sample_wait -= delta
	if _sample_wait <= 0.0:
		_sample_wait = 0.5
		var n := DayNight.night
		if _prev_night >= 0.0:
			if n < _prev_night - 0.002:
				falling = true
			elif n > _prev_night + 0.002:
				falling = false
		_prev_night = n
	_update_targets()
	for k in levels:
		levels[k] = move_toward(levels[k], targets[k], delta / maxf(fade, 0.01))
	var here := _listener()
	_tick_crickets(here)
	_tick_leaf(here)
	_tick_songs(delta, here)
	_tick_owl(delta, here)


func _update_targets() -> void:
	var night := DayNight.night
	var rain := day_night.rain_amount if day_night else 0.0
	var surface := 1.0 - clampf(DayNight.cave, 0.0, 1.0)
	targets[&"crickets"] = surface * smoothstep(0.35, 0.85, night) * (1.0 - 0.65 * rain)
	targets[&"leaves"] = surface * clampf(0.3 + 0.35 * night + 0.5 * rain, 0.0, 1.0)
	# birds: the day level dips at noon; while night is falling there is a stronger chorus; none in rain or at night
	var day_level := (1.0 - 0.4 * _noon()) * 0.6
	var act: float
	if falling:
		act = lerpf(day_level, 1.0, clampf(night / 0.3, 0.0, 1.0)) * clampf((0.6 - night) / 0.15, 0.0, 1.0)
	else:
		act = day_level * clampf((0.4 - night) / 0.25, 0.0, 1.0)
	targets[&"birds"] = surface * act * (1.0 - clampf(rain * 4.0, 0.0, 1.0))


## 0 at dawn and dusk, 1 at midday.
func _noon() -> float:
	if day_night == null:
		return 0.5
	var daylight := day_night.day_minutes / (day_night.day_minutes + day_night.night_minutes)
	var phase := day_night.time / daylight
	return sin(clampf(phase, 0.0, 1.0) * PI)


func _listener() -> Vector3:
	if listener_override is Vector3:
		return listener_override
	var cam := get_viewport().get_camera_3d()
	return cam.global_position if cam else Vector3.INF


func _tick_crickets(here: Vector3) -> void:
	var lvl: float = levels[&"crickets"]
	for i in _crickets.size():
		var p := _crickets[i]
		if lvl <= 0.004 or here == Vector3.INF:
			if p.playing:
				p.stop()
			_cricket_set[i] = false
			continue
		if _cricket_set[i] and p.global_position.distance_to(here) > 40.0:
			_cricket_set[i] = false  # walked away from it: move it to the far edge of hearing, where it comes in quietly
		if not _cricket_set[i]:
			var far := p.playing
			var spot = _grass_spot(here, 28.0 if far else 9.0, 36.0 if far else 34.0)
			if spot == null:
				continue
			p.global_position = spot
			_cricket_set[i] = true
		if not p.playing:
			p.play(_rng.randf() * maxf(p.stream.get_length() - 1.0, 0.0))
		p.volume_db = linear_to_db(lvl) + CRICKET_DB - 1.5 * i


func _tick_leaf(here: Vector3) -> void:
	var lvl: float = levels[&"leaves"]
	if lvl <= 0.004 or here == Vector3.INF:
		if _leaf.playing:
			_leaf.stop()
		_leaf_set = false
		return
	if _leaf_set and _leaf.global_position.distance_to(here) > 46.0:
		_leaf_set = false
	if not _leaf_set:
		var spot = _tree_cluster(here)
		if spot == null:
			return
		_leaf.global_position = spot
		_leaf_set = true
	if not _leaf.playing:
		_leaf.play(_rng.randf() * maxf(_leaf.stream.get_length() - 1.0, 0.0))
	_leaf.volume_db = linear_to_db(lvl) + LEAF_DB


func _tick_songs(delta: float, here: Vector3) -> void:
	var lvl: float = levels[&"birds"]
	if lvl <= 0.05 or here == Vector3.INF or _song_streams.is_empty():
		_song_wait = minf(_song_wait, 4.0)  # the first song comes soon after the birds wake
		return
	_song_wait -= delta
	if _song_wait > 0.0:
		return
	_song_wait = _rng.randf_range(3.0, 9.0) / maxf(lvl, 0.2)
	for p in _songs:
		if p.playing:
			continue
		var spot = _tree_near(here, 12.0, 48.0)
		if spot == null:
			spot = _grass_spot(here, 12.0, 40.0)
			if spot != null:
				spot += Vector3.UP * 1.2
		if spot == null:
			return
		p.global_position = spot
		p.stream = _song_streams[_rng.randi() % _song_streams.size()]
		p.pitch_scale = _rng.randf_range(0.92, 1.1)
		p.volume_db = linear_to_db(clampf(lvl, 0.1, 1.0)) + SONG_DB
		p.play()
		songs_played += 1
		return


## A tawny owl now and then on a still night, from a tree or hedge at a distance.
func _tick_owl(delta: float, here: Vector3) -> void:
	var rain := day_night.rain_amount if day_night else 0.0
	if DayNight.night < 0.7 or DayNight.cave > 0.05 or rain > 0.3 or here == Vector3.INF:
		return
	_owl_wait -= delta
	if _owl_wait > 0.0:
		return
	_owl_wait = _rng.randf_range(25.0, 60.0)
	var spot = _tree_near(here, 22.0, 45.0)
	if spot == null:
		spot = _grass_spot(here, 22.0, 40.0)
		if spot != null:
			spot += Vector3.UP * 4.0
	if spot != null and Audio.sfx(&"owl", spot):
		owls_played += 1


# --- Choosing spots ------------------------------------------------------------------------

## A grassy spot (off every road, out of the village and the camp, above the water) between rmin and rmax of `origin`, or null.
func _grass_spot(origin: Vector3, rmin: float, rmax: float):
	for t in 14:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(rmin, rmax)
		var x := origin.x + cos(a) * r
		var z := origin.z + sin(a) * r
		if not _grassy(x, z):
			continue
		if terrain == null:
			return Vector3(x, origin.y, z)
		var l := terrain.to_local(Vector3(x, 0.0, z))
		return terrain.to_global(Vector3(l.x, terrain.height_at(l.x, l.z) + 0.3, l.z))
	return null


## True when (x, z) in the world is open grass: not near a road or track, not in the village or camp, not in water.
func _grassy(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if p.distance_to(VILLAGE) < VILLAGE_R or p.distance_to(CAMP) < CAMP_R:
		return false
	if terrain == null:
		return true
	var l := terrain.to_local(Vector3(x, 0.0, z))
	if maxf(absf(l.x), absf(l.z)) > terrain.size * 0.5 - 4.0:
		return false
	var d := KeepOut.road_distances(terrain, Rect2(Vector2(l.x, l.z), Vector2.ZERO))
	if minf(d.x, minf(d.y, d.z)) < ROAD_CLEAR:
		return false
	return terrain.height_at(l.x, l.z) > terrain.water_level() + 0.4


## Every tree trunk under Woods and Oaks (the real collider positions) plus the great oak. Read once, a moment after load.
func _read_trees() -> void:
	var out := PackedVector3Array()
	var zone := get_parent()
	for nn in ["Woods", "Oaks"]:
		var node := zone.get_node_or_null(nn) if zone else null
		if node == null:
			continue
		for c in node.find_children("*", "CollisionShape3D", true, false):
			var cs := c as CollisionShape3D
			if cs and cs.shape is CapsuleShape3D:
				out.append(cs.global_position)
	var oak := Vector3(GREAT_OAK.x, 0.0, GREAT_OAK.y)
	if terrain:
		oak = terrain.to_global(Vector3(GREAT_OAK.x, terrain.height_at(GREAT_OAK.x, GREAT_OAK.y), GREAT_OAK.y))
	out.append(oak)
	trees = out


## A random tree between rmin and rmax of `origin` (a point up in its crown), or null.
func _tree_near(origin: Vector3, rmin: float, rmax: float):
	if trees.is_empty():
		return null
	for t in 24:
		var tr := trees[_rng.randi() % trees.size()]
		var d := Vector2(tr.x - origin.x, tr.z - origin.z).length()
		if d >= rmin and d <= rmax:
			return tr + Vector3.UP * 3.5
	return null


## The densest of 14 sampled trees within 55 m (the great oak scores extra), or null.
func _tree_cluster(origin: Vector3):
	if trees.is_empty():
		return null
	var best = null
	var best_score := -1
	for t in 14:
		var tr := trees[_rng.randi() % trees.size()]
		if Vector2(tr.x - origin.x, tr.z - origin.z).length() > 55.0:
			continue
		var score := 0
		for o in trees:  # how many trees stand within 12 m of this one (runs only when the emitter has to move)
			if Vector2(o.x - tr.x, o.z - tr.z).length() < 12.0:
				score += 1
		if Vector2(tr.x - GREAT_OAK.x, tr.z - GREAT_OAK.y).length() < 6.0:
			score += 6
		if score > best_score:
			best_score = score
			best = tr
	return null if best == null else best + Vector3.UP * 3.0
