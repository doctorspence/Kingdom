class_name EnemyVoice
extends Node3D
## One enemy's voice: its name, which recorded voice it has, and saying things out loud
## (with the words over its head). The words are in data/voice/enemy_lines.json; the
## recordings are made by tools/voices/record_enemy_voices.py.
##
## The host decides who says what (EnemyMind, EnemyTalk) and tells every machine, so
## friends hear the same line from the same man. Only people talk: bandits and the Dark
## Ages ("loose"), the White Knights ("order"). Beasts, the drowned and bosses don't.

const LINES := "res://data/voice/enemy_lines.json"
const FOLDER := "res://assets/audio/voices/%s/%s.ogg"

## How far each loudness carries (metres), and how loud it plays.
enum Loud { TALK, CALL, SHOUT }
const LOUDNESS := {"talk": Loud.TALK, "call": Loud.CALL, "shout": Loud.SHOUT}
const CARRIES := [20.0, 40.0, 65.0]
const VOLUME := [-1.0, 0.5, 1.5]
## The words show over the head within this distance.
const READ_WITHIN := [11.0, 20.0, 28.0]
## Nobody else close by starts talking over a line at least as loud.
const FLOOR_RANGE := 13.0
## The same kind of remark isn't made again nearby for this long (seconds).
const REPEAT := {"spot": 6.0, "answer_spot": 5.0, "huh": 5.0, "hurt": 4.0, "taunt": 6.0, "drinking": 5.0,
		"bleeding": 14.0, "death": 2.5, "rage": 5.0, "lost": 6.0, "search": 6.0, "gone": 6.0, "won": 10.0,
		"mutter": 20.0, "on_edge": 14.0, "greet": 8.0, "watch_it": 5.0, "help": 2.5, "last": 12.0,
		"landed": 5.0, "missed": 6.0, "blocked": 7.0, "egg_on": 5.0}
const REPEAT_RANGE := 25.0

static var _data := {}
static var _speaking: Array[EnemyVoice] = []
static var _said: Array[Dictionary] = []     # {topic, at, time}
static var _last_pick := {}                  # "style/topic" -> the line used last
static var _streams := {}

var enemy: Enemy
## "loose", "order", or "" (says nothing).
var style := ""
var folder := ""        # which recorded voice
var name_index := 0
var given_name := ""
## Everything it said, newest last (for the checks).
var said: Array[String] = []

var _queue: Array = []           # line ids still to play
var _left := 0.0                 # seconds until it falls silent
var _clip_left := 0.0
var _loud := Loud.TALK
var _player: AudioStreamPlayer3D
var _label: Label3D


static func lines() -> Dictionary:
	if _data.is_empty():
		_data = (load(LINES) as JSON).data
	return _data


## Who can talk, and how: worked out from its data, the same on every machine.
static func style_of(d: EnemyData) -> String:
	if d == null or d.boss or d.dry_bones or d.id in [&"enemy_sir_gaspard", &"enemy_vale_brother"]:
		return ""  # bosses keep their own manner; the long dead have nothing to say
	var id := String(d.id)
	if "hound" in id or "war_dog" in id or "witch" == id.get_slice("_", 2) or "drowned" in id or "bog_" in id or "brute" in id:
		return ""
	if d.call_family == &"white_knights" or EnemyRivals.faction_of(d) == &"white_knights":
		return "order"
	if d.call_family in [&"bandits", &"dark_ages"] or EnemyRivals.faction_of(d) == &"dark_ages" or id == "enemy_hobb":
		return "loose"
	return ""


func setup(e: Enemy) -> void:
	enemy = e
	name = "Voice"
	style = style_of(e.data)
	set_process(false)
	if style == "":
		return
	# A name and a voice nobody standing near already has.
	var names: Array = lines()["names"][style]
	var folders: Array = lines()["voices"][style]
	var used_names := {}
	var used_folders := {}
	for n in e.get_tree().get_nodes_in_group(&"enemies"):
		var o := n as Enemy
		if o and o != e and o.voice and o.voice.style == style and o.global_position.distance_to(e.global_position) < 35.0:
			used_names[o.voice.name_index] = true
			used_folders[o.voice.folder] = int(used_folders.get(o.voice.folder, 0)) + 1
	var free := range(names.size()).filter(func(i: int) -> bool: return not used_names.has(i))
	name_index = (free if not free.is_empty() else range(names.size())).pick_random()
	given_name = names[name_index]
	var order := folders.duplicate()
	order.shuffle()
	order.sort_custom(func(a: String, b: String) -> bool: return int(used_folders.get(a, 0)) < int(used_folders.get(b, 0)))
	folder = order[0]


func can_talk() -> bool:
	return style != "" and enemy.state != Enemy.State.DEAD and enemy.is_inside_tree()


func is_speaking() -> bool:
	return _left > 0.0


## Host: say something of this kind, first calling `to` by name. Returns how long it takes
## (seconds), or 0 if it kept quiet (somebody louder is talking, or it was just said).
func say(topic: String, to: Enemy = null, force := false) -> float:
	if not can_talk():
		return 0.0
	var options: Array = lines()["lines"][style].get(topic, [])
	if options.is_empty():
		return 0.0
	var loud := loudness(topic)
	if not force and (_said_near(topic) or not _has_floor(loud)):
		return 0.0
	var key := style + "/" + topic
	var i := randi() % options.size()
	if options.size() > 1 and i == int(_last_pick.get(key, -1)):
		i = (i + 1) % options.size()
	_last_pick[key] = i
	_said.append({"topic": topic, "at": enemy.global_position, "time": EnemyTactics.now()})
	var ids := PackedStringArray()
	if to and to.voice and to.voice.given_name != "":
		ids.append(("name_%d" if loud == Loud.SHOUT or loud == Loud.CALL else "hail_%d") % to.voice.name_index)
	ids.append("%s_%d" % [topic, i])
	return say_ids(ids, loud)


## Host: call somebody by name and nothing else.
func call_name(to: Enemy) -> float:
	if not can_talk() or to == null or to.voice == null or to.voice.given_name == "":
		return 0.0
	return say_ids(PackedStringArray(["name_%d" % to.voice.name_index]), Loud.SHOUT)


## Host: say exactly these recorded lines, one after the other, on every machine.
func say_ids(ids: PackedStringArray, loud: Loud) -> float:
	_net_say.rpc(folder, ids, loud)
	return _start(folder, ids, loud)


@rpc("authority", "call_remote", "reliable")
func _net_say(voice_folder: String, ids: PackedStringArray, loud: int) -> void:
	_start(voice_folder, ids, loud as Loud)


## Stop mid-word (hit, startled, killed).
func hush() -> void:
	if _left > 0.0:
		_stop()
		_net_hush.rpc()


@rpc("authority", "call_remote", "reliable")
func _net_hush() -> void:
	_stop()


static func loudness(topic: String) -> Loud:
	var table: Dictionary = lines()["loud"]
	for k: String in table:
		if topic in table[k]:
			return LOUDNESS[k]
	return Loud.TALK


## The words of a line id ("spot_2", "talk4_1", "name_3").
static func words(for_style: String, id: String) -> String:
	var d := lines()
	var topic := id.get_slice("_", 0) if id.begins_with("talk") else id.substr(0, id.rfind("_"))
	var i := int(id.substr(id.rfind("_") + 1))
	if topic == "name" or topic == "hail":
		return String(d["names"][for_style][i]) + ("!" if topic == "name" else ".")
	if id.begins_with("talk"):
		return d["talks"][for_style][int(topic.trim_prefix("talk"))][i][1]
	return d["lines"][for_style][topic][i]


func _said_near(topic: String) -> bool:
	var now := EnemyTactics.now()
	while not _said.is_empty() and now - float(_said[0]["time"]) > 30.0:
		_said.pop_front()
	var gap: float = REPEAT.get(topic, 3.0)
	for s in _said:
		var ago := now - float(s["time"])
		if s["topic"] == topic and ago >= 0.0 and ago < gap and (s["at"] as Vector3).distance_to(enemy.global_position) < REPEAT_RANGE:
			return true
	return false


## Nobody near is in the middle of something at least as loud. (Somebody quieter gives way.)
func _has_floor(loud: Loud) -> bool:
	var quieter: Array[EnemyVoice] = []
	for v in _speaking:
		if v == self or not is_instance_valid(v) or not v.is_speaking() or v.style != style:
			continue
		if v.enemy.global_position.distance_to(enemy.global_position) > FLOOR_RANGE:
			continue
		if v._loud >= loud:
			return false
		quieter.append(v)
	for v in quieter:
		v.hush()
	return true


# --- Every machine: play it, show the words ------------------------------------------

func _start(voice_folder: String, ids: PackedStringArray, loud: Loud) -> float:
	if style == "":
		return 0.0
	_stop()
	folder = voice_folder
	_loud = loud
	var total := 0.0
	var text := PackedStringArray()
	for id in ids:
		total += _length(id)
		text.append(words(style, id))
	_queue = Array(ids)
	_left = total + 0.05
	_clip_left = 0.0
	said.append(" ".join(text))
	if said.size() > 40:
		said.pop_front()
	_speaking.append(self)
	_show_words(" ".join(text))
	set_process(true)
	_process(0.0)
	return total


func _process(delta: float) -> void:
	_left -= delta
	_clip_left -= delta
	if _left <= 0.0:
		_stop()
		return
	if _clip_left <= 0.0 and not _queue.is_empty():
		var id: String = _queue.pop_front()
		_clip_left = _length(id)
		_play(id)
	if _label and _label.visible:
		_label.position = Vector3.UP * (2.35 * enemy.data.scale)
		_size_words()


## The words keep about the same size on screen up close, and fade out right in front of the camera.
func _size_words() -> void:
	var cam := get_viewport().get_camera_3d()
	var away := cam.global_position.distance_to(_label.global_position) if cam else 6.0
	_label.pixel_size = 0.0038 * clampf(away / 6.0, 0.15, 1.0)
	var alpha := clampf(_left * 4.0, 0.0, 1.0) * clampf((away - 1.2) / 0.8, 0.0, 1.0)
	_label.modulate.a = alpha
	_label.outline_modulate.a = alpha * 0.8


func _stop() -> void:
	_left = 0.0
	_queue.clear()
	_speaking.erase(self)
	if _player:
		_player.stop()
	if _label:
		_label.visible = false
	set_process(false)


func _exit_tree() -> void:
	_speaking.erase(self)
	if enemy and enemy.mind:
		enemy.mind._later.clear()


func _stream(id: String) -> AudioStream:
	var path := FOLDER % [folder, id]
	if not _streams.has(path):
		_streams[path] = load(path) if ResourceLoader.exists(path) else null
	return _streams[path]


func _length(id: String) -> float:
	var s := _stream(id)
	return s.get_length() if s else 0.4 + 0.055 * words(style, id).length()


func _play(id: String) -> void:
	var s := _stream(id)
	if s == null:
		return
	if _player == null:
		_player = AudioStreamPlayer3D.new()
		# (Senses: follows the Effects slider and is never muffled, so calls stay readable.)
		_player.bus = &"Senses"
		_player.attenuation_filter_cutoff_hz = 9000.0
		add_child(_player)
	_player.position = Vector3.UP * (1.6 * enemy.data.scale)
	_player.stream = s
	_player.volume_db = VOLUME[_loud]
	_player.max_distance = CARRIES[_loud]
	_player.unit_size = CARRIES[_loud] / 5.0
	_player.play()


func _show_words(text: String) -> void:
	if not Prefs.enemy_words:
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or cam.global_position.distance_to(global_position) > READ_WITHIN[_loud]:
		return
	if _label == null:
		_label = Label3D.new()
		_label.font_size = 40
		_label.outline_size = 9
		_label.outline_modulate = Color(0, 0, 0, 0.8)
		_label.pixel_size = 0.0042
		_label.width = 620.0
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_label)
	_label.text = text
	_label.modulate = Color(0.93, 0.9, 0.82) if _loud == Loud.TALK else Color(1.0, 0.86, 0.62)
	_label.position = Vector3.UP * (2.35 * enemy.data.scale)
	_label.visible = true
	_size_words()
