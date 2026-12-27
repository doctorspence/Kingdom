class_name EnemyVoice
extends Node3D
## What an enemy means to tell its friends, SILENTLY: no sound and no words on screen
## (owner, 2026-12-27: "remove the speaking"). It still paces them: one signals at a time, and
## the others act on it after about as long as saying it would take (EnemyMind, EnemyTalk).
## Host only. The lines in data/voice/enemy_lines.json give the timing and let checks name what was meant.
## Only people do this: bandits and the Dark Ages ("loose"), the White Knights ("order").

const LINES := "res://data/voice/enemy_lines.json"
## How urgent it is.
enum Loud { TALK, CALL, SHOUT }
const LOUDNESS := {"talk": Loud.TALK, "call": Loud.CALL, "shout": Loud.SHOUT}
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

var enemy: Enemy
## "loose", "order", or "" (says nothing).
var style := ""
var name_index := 0
var given_name := ""
## Everything it said, newest last (for the checks).
var said: Array[String] = []

var _left := 0.0                 # seconds until it falls silent
var _loud := Loud.TALK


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
	# A name nobody standing near already has.
	var names: Array = lines()["names"][style]
	var used_names := {}
	for n in e.get_tree().get_nodes_in_group(&"enemies"):
		var o := n as Enemy
		if o and o != e and o.voice and o.voice.style == style and o.global_position.distance_to(e.global_position) < 35.0:
			used_names[o.voice.name_index] = true
	var free := range(names.size()).filter(func(i: int) -> bool: return not used_names.has(i))
	name_index = (free if not free.is_empty() else range(names.size())).pick_random()
	given_name = names[name_index]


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
	return _start(ids, loud)


## Stop mid-word (hit, startled, killed).
func hush() -> void:
	if _left > 0.0:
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


# --- Timing ------------------------------------------

func _start(ids: PackedStringArray, loud: Loud) -> float:
	if style == "":
		return 0.0
	_stop()
	_loud = loud
	var total := 0.0
	var text := PackedStringArray()
	for id in ids:
		total += _length(id)
		text.append(words(style, id))
	_left = total + 0.05
	said.append(" ".join(text))
	if said.size() > 40:
		said.pop_front()
	_speaking.append(self)
	set_process(true)
	return total


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_stop()


func _stop() -> void:
	_left = 0.0
	_speaking.erase(self)
	set_process(false)


func _exit_tree() -> void:
	_speaking.erase(self)
	if enemy and enemy.mind:
		enemy.mind._later.clear()


func _length(id: String) -> float:
	return 0.4 + 0.055 * words(style, id).length()
