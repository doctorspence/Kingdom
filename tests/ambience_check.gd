extends Node
## Automated check of the volume sliders and the Tithelands round-4 ambient sounds (docs/tithelands_overhaul/ROUND4_PLAN.md item C).
##   Godot --headless --path . --script res://tests/run.gd -- ambience_check
## Proves: every bus sends to Master; each slider moves only its own bus; volumes save, reload and survive keyboard steps;
## every new cue is on Ambience; ZoneAudio beds are Ambience and its music Music; the intro music is on Music; OverhaulSounds
## picks the right layers (crickets at night, birds by day and at dawn, none of either in the Gullet) on the Ambience bus,
## and a crow take-off / small-bird flush / rabbit bolt triggers its cue. It saves to a throw-away file (Audio.settings_path), never your real settings.cfg.

const Sounds := preload("res://levels/tithelands/overhaul/r4_sounds.gd")
const IntroScript := preload("res://game/cinematic/intro_cinematic.gd")

var failures := 0
const TEMP_SETTINGS := "user://ambience_check_settings.cfg"
var _real_path := ""
var _saved_flag := true


class StubCrows extends Node:
	signal took_off(where: Vector3, birds: int)


class StubLife extends Node:
	signal flushed(where: Vector3, kind: StringName)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_saved_flag = Net.save_settings_enabled
	_real_path = Audio.settings_path
	Audio.settings_path = TEMP_SETTINGS  # the real settings.cfg is never touched
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SETTINGS))
	var before: Dictionary = Audio.volumes.duplicate()

	await _sliders()
	await _persistence()
	_restore(before)
	_cues()
	await _zone_audio_buses()
	_intro_buses()
	await _sounds_logic()
	await _real_zone()

	_restore(before)
	Audio.settings_path = _real_path
	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


## Puts the volumes, the settings file and the save switch back as they were.
func _restore(before: Dictionary) -> void:
	Net.save_settings_enabled = _saved_flag
	for g in Audio.GROUPS:
		Audio.set_volume(g, before[g])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SETTINGS))


func _db(g: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(g))


# --- Buses and sliders --------------------------------------------------------------------

func _sliders() -> void:
	Net.save_settings_enabled = false
	for g in Audio.GROUPS:
		var i := AudioServer.get_bus_index(g)
		_check("bus %s exists" % g, i != -1)
		if g != &"Master" and i != -1:
			_check("bus %s sends to Master" % g, AudioServer.get_bus_send(i) == &"Master")
	var panel := AudioSettings.new()
	add_child(panel)
	await get_tree().process_frame
	_check("the panel has one slider for each of the five groups", panel.find_children("Slider_*", "HSlider", true, false).size() == 5)
	for g in Audio.GROUPS:
		for h in Audio.GROUPS:
			Audio.set_volume(h, 0.5)
		var others := {}
		for h in Audio.GROUPS:
			if h != g:
				others[h] = _db(h)
		var slider := panel.find_child("Slider_%s" % g, true, false) as HSlider
		slider.value = 0.2
		var moved := absf(_db(g) - linear_to_db(0.2)) < 0.1
		var only := true
		for h in others:
			if absf(_db(h) - others[h]) > 0.001:
				only = false
		_check("the %s slider moves the %s bus (%.1f dB) and no other bus" % [g, g, _db(g)], moved and only)
	panel.queue_free()


func _persistence() -> void:
	Net.save_settings_enabled = true
	var wanted := {&"Master": 0.35, &"Music": 0.15, &"Effects": 0.55, &"Ambience": 0.25, &"Interface": 0.95}
	for g in wanted:
		Audio.set_volume(g, wanted[g])
	Audio.save()
	for g in wanted:
		Audio.set_volume(g, 0.8)
	Audio.load_saved()
	var same := true
	for g in wanted:
		if absf(Audio.get_volume(g) - wanted[g]) > 0.001 or absf(_db(g) - linear_to_db(wanted[g])) > 0.1:
			same = false
	_check("saved volumes come back after a restart (Audio.load_saved) and reach the buses", same)
	# a keyboard or gamepad step (no drag, no focus change) must also be saved, a moment later
	var panel := AudioSettings.new()
	add_child(panel)
	await get_tree().process_frame
	(panel.find_child("Slider_Ambience", true, false) as HSlider).value = 0.45
	await get_tree().create_timer(1.0).timeout
	var cfg := ConfigFile.new()
	cfg.load(Audio.settings_path)
	_check("a slider step with no mouse drag is saved by itself (%.2f in settings.cfg)" % float(cfg.get_value("audio", "Ambience", -1.0)),
			absf(float(cfg.get_value("audio", "Ambience", -1.0)) - 0.45) < 0.001)
	panel.queue_free()
	Net.save_settings_enabled = false


# --- Cues and buses -------------------------------------------------------------------------

func _cues() -> void:
	for c in [&"crow", &"crow_takeoff", &"wing_flap", &"bird_flutter", &"rabbit_rustle", &"owl"]:
		var d := SfxLibrary.cue(c)
		_check("cue %s exists and is on Ambience" % c, not d.is_empty() and d["bus"] == &"Ambience")
		for f: String in d.get("files", []):
			_check("cue %s file exists: %s" % [c, f.get_file()], ResourceLoader.exists(f))
	for f in ["cricket_loop_a", "cricket_loop_b", "leaf_rustle_loop", "bird_chaffinch", "bird_wren", "bird_tit", "bird_blackbird", "bird_robin"]:
		_check("sound file %s.wav exists" % f, ResourceLoader.exists("res://assets/audio/ambience/r4/%s.wav" % f))
	var d := SfxLibrary.cue(&"crow_takeoff")
	_check("the crow take-off cue layers the wing flaps", &"wing_flap" in d.get("layers", []))


func _zone_audio_buses() -> void:
	var dn := DayNight.new()
	dn.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(dn)
	var za := ZoneAudio.new()
	za.run_headless = true
	za.day_night = dn
	add_child(za)
	await get_tree().process_frame
	var ok_beds := za._beds.size() == 5
	for n in za._beds:
		if (za._beds[n] as AudioStreamPlayer).bus != &"Ambience":
			ok_beds = false
	_check("all %d ZoneAudio beds are on Ambience" % za._beds.size(), ok_beds)
	_check("ZoneAudio music and boss players are on Music", za._music.bus == &"Music" and za._boss.bus == &"Music")
	za.queue_free()
	dn.queue_free()


func _intro_buses() -> void:
	var cin := IntroScript.new()
	add_child(cin)
	cin._start_audio()
	# (there is no intro_music file yet, so also read the source: the music player must be created on Music)
	var src := FileAccess.get_file_as_string("res://game/cinematic/intro_cinematic.gd")
	_check("the intro music is on the Music bus (file present: %s)" % str(cin._music != null),
			(cin._music == null or cin._music.bus == &"Music") and src.contains('_music = _load_player(Route.MUSIC_FILES, Route.MUSIC_DB, &"Music")'))
	_check("the intro voice-over is on the Interface bus (%s)" % (cin._voice.bus if cin._voice else &"none"), cin._voice != null and cin._voice.bus == &"Interface")
	if cin._voice:
		cin._voice.stop()
	if cin._music:
		cin._music.stop()
	cin.queue_free()


# --- OverhaulSounds ---------------------------------------------------------------------------

func _make_sounds(parent: Node3D, dn: DayNight) -> Node3D:
	var s: Node3D = Sounds.new()
	s.run_headless = true
	s.fade = 0.1
	s.day_night = dn
	s.listener_override = Vector3(0, 0, 40)
	parent.add_child(s)
	return s


func _run_ticks(s: Node3D, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		s.tick(0.25)
		t += 0.25


func _playing(s: Node3D) -> Dictionary:
	var c := 0
	var songs := 0
	var wrong_bus := 0
	for p in s.get_children():
		var p3 := p as AudioStreamPlayer3D
		if p3 == null:
			continue
		if p3.bus != &"Ambience":
			wrong_bus += 1
		if p3.playing:
			if p3 in s._crickets:
				c += 1
			elif p3 in s._songs:
				songs += 1
	return {"crickets": c, "songs": songs, "leaf": s._leaf.playing, "wrong_bus": wrong_bus}


func _sounds_logic() -> void:
	# headless without the switch: nothing starts
	var quiet: Node3D = Sounds.new()
	add_child(quiet)
	_check("OverhaulSounds does nothing in headless unless asked", not quiet._active and quiet.get_child_count() == 0)
	quiet.queue_free()

	var root3 := Node3D.new()
	add_child(root3)
	var dn := DayNight.new()
	dn.process_mode = Node.PROCESS_MODE_DISABLED
	root3.add_child(dn)
	var crows := StubCrows.new()
	crows.add_to_group(&"ambient_crows")
	root3.add_child(crows)
	var life := StubLife.new()
	life.add_to_group(&"ambient_life")
	root3.add_child(life)
	var s := _make_sounds(root3, dn)
	await get_tree().process_frame
	await get_tree().process_frame
	s.trees = PackedVector3Array([Vector3(15, 0, 40), Vector3(20, 0, 44), Vector3(-18, 0, 30), Vector3(-10, 0, 103), Vector3(25, 0, 50)])
	var p := {}
	_check("it makes 3 cricket, 1 leaf and 2 song players, all on Ambience", s._crickets.size() == 3 and s._songs.size() == 2 and _playing(s)["wrong_bus"] == 0)

	DayNight.cave = 0.0
	dn.rain_amount = 0.0
	DayNight.night = 1.0
	_run_ticks(s, 2.0)
	p = _playing(s)
	_check("night: crickets sing (%d), no birds (%d), leaves rustle (%s)" % [p["crickets"], p["songs"], str(p["leaf"])],
			p["crickets"] == 3 and p["songs"] == 0 and p["leaf"] and s.targets[&"birds"] == 0.0)
	var on_ground := true
	for c in s._crickets:
		if c.global_position.distance_to(s.listener_override) > 40.0 or c.global_position.distance_to(s.listener_override) < 8.0:
			on_ground = false
	_check("crickets sit around the listener (9..36 m)", on_ground)
	var night_leaf: float = s._leaf.volume_db
	var night_cricket: float = s._crickets[0].volume_db
	dn.rain_amount = 1.0
	_run_ticks(s, 2.0)
	_check("rain: crickets quieter (%.1f -> %.1f dB), leaves louder than a dry night (%.1f dB)" % [night_cricket, s._crickets[0].volume_db, s._leaf.volume_db],
			s._crickets[0].volume_db < night_cricket - 3.0 and s._leaf.volume_db >= night_leaf - 0.1)
	dn.rain_amount = 0.0
	DayNight.cave = 1.0
	_run_ticks(s, 2.0)
	p = _playing(s)
	_check("in the Gullet everything is off", p["crickets"] == 0 and p["songs"] == 0 and not p["leaf"])

	DayNight.cave = 0.0
	DayNight.night = 0.0
	dn.time = 0.15
	_run_ticks(s, 2.0)
	_run_ticks(s, 12.0)
	p = _playing(s)
	_check("day: birds sing (songs started %d), crickets silent (%d)" % [s.songs_played, p["crickets"]], s.songs_played > 0 and p["crickets"] == 0)
	var wrong: int = _playing(s)["wrong_bus"]
	_check("every OverhaulSounds player is on the Ambience bus", wrong == 0)
	var morning: float = s.targets[&"birds"]
	dn.time = 0.5 * dn.day_minutes / (dn.day_minutes + dn.night_minutes)
	s.tick(0.1)
	var noon: float = s.targets[&"birds"]
	_check("fewer birds at noon (%.2f) than in the morning (%.2f)" % [noon, morning], noon < morning)
	dn.time = 0.15
	DayNight.night = 0.35
	s._prev_night = 0.4
	s._sample_wait = 0.0
	s.tick(0.1)  # night is dropping: dawn
	var dawn: float = s.targets[&"birds"]
	_check("dawn chorus (night 0.35 and falling) is stronger (%.2f) than the morning (%.2f)" % [dawn, morning], s.falling and dawn > morning + 0.15)
	DayNight.night = 0.6
	s.falling = false
	s._update_targets()
	_check("dusk (night rising) has fewer birds than dawn (%.2f)" % s.targets[&"birds"], s.targets[&"birds"] < dawn)
	DayNight.night = 0.0
	dn.rain_amount = 0.8
	s._update_targets()
	_check("no birds in rain (%.2f)" % s.targets[&"birds"], s.targets[&"birds"] == 0.0)
	dn.rain_amount = 0.0

	s._owl_wait = 0.0
	DayNight.night = 1.0
	Audio._last_played.clear()
	s.tick(0.1)
	_check("a tawny owl hoots at night (%d)" % s.owls_played, s.owls_played == 1)
	DayNight.night = 0.0
	# events
	Audio.recent_cues.clear()
	Audio._last_played.clear()
	crows.took_off.emit(Vector3(0, 1, 40), 5)
	await get_tree().create_timer(0.5).timeout
	_check("a crow take-off plays the caw and wing flaps (%s)" % [Audio.recent_cues], &"crow_takeoff" in Audio.recent_cues and &"wing_flap" in Audio.recent_cues)
	life.flushed.emit(Vector3(3, 0, 40), &"small_birds")
	life.flushed.emit(Vector3(4, 0, 40), &"rabbit")
	_check("small birds flush: flutter; rabbit: a tiny rustle (%s)" % [Audio.recent_cues], &"bird_flutter" in Audio.recent_cues and &"rabbit_rustle" in Audio.recent_cues)
	var n_before := Audio.played_count
	DayNight.cave = 1.0
	crows.took_off.emit(Vector3(0, 1, 40), 3)
	_check("no take-off sound in the Gullet", Audio.played_count == n_before)
	DayNight.cave = 0.0
	root3.queue_free()
	DayNight.night = 0.0


## The real Tithelands scene: the node is in it, wired, and its cricket spots are off the roads and out of the village.
func _real_zone() -> void:
	var zone: Node3D = load("res://levels/tithelands/tithelands.tscn").instantiate()
	var s: Node3D = zone.get_node_or_null("OverhaulSounds")
	_check("the Tithelands scene has OverhaulSounds", s != null)
	if s == null:
		zone.free()
		return
	s.run_headless = true
	s.fade = 0.1
	var dnode := zone.get_node("DayNight")
	dnode.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().root.add_child(zone)
	for i in 30:
		await get_tree().process_frame
	s._read_trees()
	_check("it reads the zone's trees (%d)" % s.trees.size(), s.trees.size() >= 1)  # headless builds few scatter trees; the great oak is always there
	var terrain: ZoneTerrain = zone.get_node("Terrain")
	DayNight.night = 1.0
	DayNight.cave = 0.0
	dnode.rain_amount = 0.0
	var bad := 0
	var checked := 0
	for spot_at in [Vector3(0, 0, 10), Vector3(0, 0, 60), Vector3(-40, 0, 90), Vector3(30, 0, 120), Vector3(-60, 0, 20)]:
		s.listener_override = spot_at
		for c in s._crickets:
			c.stop()
		for i in s._cricket_set.size():
			s._cricket_set[i] = false
		_run_ticks(s, 1.0)
		for c in s._crickets:
			if not c.playing:
				continue
			checked += 1
			var l := terrain.to_local(c.global_position)
			var d := KeepOut.road_distances(terrain, Rect2(Vector2(l.x, l.z), Vector2.ZERO))
			var in_village: bool = Vector2(c.global_position.x, c.global_position.z).distance_to(s.VILLAGE) < s.VILLAGE_R
			if minf(d.x, minf(d.y, d.z)) < s.ROAD_CLEAR - 0.01 or in_village:
				bad += 1
	_check("%d cricket spots in the real zone: all off the roads and out of the village (%d bad)" % [checked, bad], checked > 0 and bad == 0)
	zone.queue_free()
	DayNight.night = 0.0


const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
