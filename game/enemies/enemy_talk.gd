class_name EnemyTalk
extends RefCounted
## A conversation between calm friends: one speaks, looks at the other, waits for the answer.
## Host only. Whoever started it runs it (EnemyMind.calm_tick). It breaks off the moment one
## of them hears something, is hit, or walks off.

## Seconds between one line and the reply.
const REPLY := Vector2(0.3, 0.85)
## Friends this close can talk together.
const RANGE := 5.5

static var _decks := {}  # style -> talk numbers still to be used before any comes round again

var cast := {}           # "a" / "b" / "c" -> Enemy
var turns: Array = []
var number := 0
var turn := -1
var over := false
var _wait := 0.4


## Start a talk among `who` (the first one opens it), or null if none fits.
static func begin(who: Array[Enemy]) -> EnemyTalk:
	var style := who[0].voice.style
	var talks: Array = EnemyVoice.lines()["talks"][style]
	var deck: Array = _decks.get(style, [])
	if deck.is_empty():
		deck = range(talks.size())
		deck.shuffle()
		_decks[style] = deck
	# (nothing left in the deck for so few people: any talk that fits)
	var others := range(talks.size())
	others.shuffle()
	for i: int in deck + others:
		var roles := {}
		for t: Array in talks[i]:
			roles[t[0]] = true
		if roles.size() > who.size():
			continue
		deck.erase(i)
		var talk := EnemyTalk.new()
		talk.number = i
		talk.turns = talks[i]
		var letters := ["a", "b", "c"]
		for k in mini(who.size(), 3):
			talk.cast[letters[k]] = who[k]
			who[k].mind.talk = talk
		return talk
	return null


func tick(delta: float) -> void:
	if over:
		return
	for e: Variant in cast.values():
		if not is_instance_valid(e) or not (e as Enemy).mind.is_calm() or (e as Enemy).mind.is_busy():
			stop()
			return
	_wait -= delta
	if _wait > 0.0:
		return
	turn += 1
	if turn >= turns.size():
		_finish()
		return
	var speaker: Enemy = cast[turns[turn][0]]
	var lasts := speaker.voice.say_ids(PackedStringArray(["talk%d_%d" % [number, turn]]), EnemyVoice.Loud.TALK)
	var heard_by: Enemy = null
	for e: Enemy in cast.values():
		if e != speaker:
			e.post.listen(speaker, lasts + 0.6)
			if heard_by == null or turn + 1 < turns.size() and cast[turns[turn + 1][0]] == e:
				heard_by = e
	speaker.post.speak(heard_by, lasts)
	_wait = lasts + randf_range(REPLY.x, REPLY.y)


## The last word: often somebody laughs.
func _finish() -> void:
	var last: Enemy = cast[turns[-1][0]]
	for e: Enemy in cast.values():
		if e != last and randf() < (0.55 if e.voice.style == "loose" else 0.2):
			e.post.speak(last, e.voice.say("laugh"))
			break
	stop()


func stop() -> void:
	over = true
	for e: Variant in cast.values():
		if is_instance_valid(e) and (e as Enemy).mind.talk == self:
			(e as Enemy).mind.talk = null
			(e as Enemy).mind.rest_from_talk()
