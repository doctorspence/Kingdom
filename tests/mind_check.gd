extends Node
## Automated check of enemies living with each other (EnemyMind, EnemyTalk, EnemyVoice; ENEMY_LIFE_PLAN.md).
## Three parts that can run side by side:
##   ... --headless --script res://tests/run.gd -- mind_check calm    (names, voices, talk, visits, a body found)
##   ... --headless --script res://tests/run.gd -- mind_check fight   (calls and what they cause, cover, shoves)
##   ... --headless --script res://tests/run.gd -- mind_check nerve   (running, fetching help, begging, searching)

const C := Vector3(0, 0, -150)
const FAR := Vector3(0, 0.05, -330)

var player: Player
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var arena: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(arena)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	_clear()
	_box(C + Vector3(0, -0.5, -40), Vector3(400, 1, 400))
	var args := OS.get_cmdline_user_args()
	var part := args[1] if args.size() > 1 else "all"
	if part in ["calm", "all"]:
		_script_is_sound()
		await _names_and_talk()
		await _visits()
		await _finds_a_body()
	if part in ["fight", "all"]:
		await _calls()
		await _cover()
		await _shoves()
		await _knocks_you()
		await _bumps()
	if part in ["nerve", "all"]:
		await _fetches_help()
		await _begs()
		await _knights_stand()
		await _searches()
	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


# --- Calm -------------------------------------------------------------------------------

func _script_is_sound() -> void:
	var d := EnemyVoice.lines()
	var missing := 0
	var gendered := 0
	var topics_differ := 0
	for style: String in d["voices"]:
		var ids: Array[String] = []
		for topic: String in d["lines"][style]:
			if topic == "name":
				continue
			for i in (d["lines"][style][topic] as Array).size():
				ids.append("%s_%d" % [topic, i])
		for i in (d["names"][style] as Array).size():
			ids.append("name_%d" % i)
			ids.append("hail_%d" % i)
		for t in (d["talks"][style] as Array).size():
			for i in (d["talks"][style][t] as Array).size():
				ids.append("talk%d_%d" % [t, i])
		for id in ids:
			if EnemyVoice.words(style, id) == "":
				missing += 1
			for folder: String in d["voices"][style]:
				if not ResourceLoader.exists(EnemyVoice.FOLDER % [folder, id]):
					missing += 1
		print("      %s: %d lines in %d voices" % [style, ids.size(), (d["voices"][style] as Array).size()])
	_check("every line has words and a recording in every voice (%d missing)" % missing, missing == 0)


func _names_and_talk() -> void:
	await _go_to(C + Vector3(0, 0.05, 14))
	_look_away()
	var gang: Array[Enemy] = []
	for i in 3:
		gang.append(await _add("bandit_sword", C + Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0)) * 1.3))
	_deaf(gang)
	var names := {}
	var folders := {}
	for e in gang:
		names[e.voice.given_name] = true
		folders[e.voice.folder] = true
	_check("three bandits have three names (%s) and three voices" % ", ".join(names.keys()), names.size() == 3 and folders.size() == 3)
	for e in gang:
		e.mind._talk_wait = 0.5
		e.mind._visit_wait = 999.0
	var talked := await _wait_for(func() -> bool: return gang.any(func(e: Enemy) -> bool: return e.mind.talk != null), 5.0)
	_check("standing together, they start to talk", talked)
	var talk: EnemyTalk = null
	for e in gang:
		if e.mind.talk:
			talk = e.mind.talk
	if talk:
		var spoke := {}
		var overlap := 0
		var facing := 0
		var t := 0.0
		while not talk.over and t < 25.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			var speaking := gang.filter(func(e: Enemy) -> bool: return e.voice.is_speaking())
			for e: Enemy in speaking:
				spoke[e] = true
				if e.model.current_anim() == EnemyPost.TALK:
					facing += 1
			if speaking.size() > 1:
				overlap += 1
		_check("...at least two of them speak, taking turns (%d spoke, %d frames over each other)" % [spoke.size(), overlap], spoke.size() >= 2 and overlap == 0)
		_check("...talking with their hands", facing > 30)
		_check("...to the end of it (%.0f s)" % t, talk.turn >= talk.turns.size() - 1)
		for e in gang:
			for s in e.voice.said:
				print("      %s: %s" % [e.voice.given_name, s])
	# Seeing the player cuts it off.
	for e in gang:
		e.mind._talk_wait = 0.1
	await _wait_for(func() -> bool: return gang.any(func(e: Enemy) -> bool: return e.mind.talk != null), 5.0)
	await _seconds(0.6)
	_undeaf(gang)
	gang[0]._spotted(player)
	await _seconds(0.1)
	_check("seeing you breaks it off with a shout (%s)" % gang[0].voice.said[-1], gang.all(func(e: Enemy) -> bool: return e.mind.talk == null) and gang[0].voice.is_speaking())
	await _seconds(2.5)
	var answered := gang.filter(func(e: Enemy) -> bool: return e != gang[0] and _last_topic(e, ["answer_spot", "taunt", "aye"]))
	_check("...and a friend answers", not answered.is_empty())
	_clear()
	await _frames(3)


func _visits() -> void:
	await _go_to(C + Vector3(0, 0.05, 20))
	var a := await _add("bandit_sword", C + Vector3(-5, 0, 0))
	var b := await _add("bandit_sword", C + Vector3(4, 0, 0))
	_deaf([a, b])
	await _seconds(0.5)
	a.mind._visit_wait = 0.1
	b.mind._visit_wait = 999.0
	var came := await _wait_for(func() -> bool: return a.global_position.distance_to(b.global_position) < 2.2, 12.0)
	_check("one strolls over to a friend", came)
	await _seconds(1.5)
	_check("...greets him by name (%s)" % (a.voice.said[-1] if not a.voice.said.is_empty() else "nothing"),
			not a.voice.said.is_empty() and a.voice.said[0].begins_with(b.voice.given_name))
	var home := a._spawn.origin
	a.mind._visit_wait = 999.0
	var back := await _wait_for(func() -> bool: return a.mind.act == EnemyMind.Act.NONE and a.global_position.distance_to(home) < 1.0, 45.0)
	_check("...they talk, and he walks back", back and b.voice.said.size() > 0)
	_clear()
	await _frames(3)


func _finds_a_body() -> void:
	await _go_to(C + Vector3(0, 0.05, 27))
	var dead := await _add("bandit_sword", C + Vector3(0, 0, -7))
	dead._die()
	var a := await _add("bandit_sword", C + Vector3(0, 0, 0))
	var b := await _add("bandit_sword", C + Vector3(8, 0, 6))  # (too far from the body to see it first)
	_deaf([a, b])
	for e: Enemy in [a, b]:
		e.mind._visit_wait = 999.0
	var went := await _wait_for(func() -> bool:
		if a.mind.act == EnemyMind.Act.NONE:
			a.model.face_instantly(Vector3(0, 0, -1))
		return a.mind.act == EnemyMind.Act.BODY, 5.0)
	_check("a calm bandit notices a friend's body", went)
	var knelt := await _wait_for(func() -> bool: return a.mind.act == EnemyMind.Act.KNEEL, 9.0)
	_check("...goes to it and kneels", knelt and a.global_position.distance_to(dead.global_position) < 1.8)
	var up := await _wait_for(func() -> bool: return a.state == Enemy.State.SEARCH and b.state == Enemy.State.SEARCH, 7.0)
	_check("...shouts, and both go looking for who did it (%s)" % a.voice.said[-1], up)
	_check("...keener than before", a.mind.perception() > 1.0 and b.mind.perception() > 1.0)
	_clear()
	await _frames(3)


# --- Fighting ----------------------------------------------------------------------------

func _calls() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var gang: Array[Enemy] = []
	for i in 3:
		gang.append(await _add("bandit_sword", C + Vector3(-1.5 + i * 1.5, 0, 3.2)))
	for e in gang:
		e._aggro(player, false)
		e.mind.can_break = false
	player.model.face_instantly(Vector3(0, 0, 1))
	EnemyMind._next_plan[player.get_instance_id()] = EnemyTactics.now() + 99.0
	await _seconds(0.5)
	# "Get behind them!"
	var team: Array[Enemy] = [gang[1], gang[2]]
	for e in team:
		e._set_state(Enemy.State.CHASE)
	EnemyVoice._said.clear()
	for e in gang:
		e.voice.hush()
	gang[0].mind._call_flank(team)
	var call: String = gang[0].voice.said[-1] if not gang[0].voice.said.is_empty() else ""
	var sent: Enemy = null
	var t := 0.0
	while t < 2.0 and sent == null:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		for e in team:
			if e.mind.sent_round():
				sent = e
	_check("\"%s\" sends one round" % call, sent != null)
	if sent:
		_check("...the one named", call.begins_with(sent.voice.given_name))
		_check("...only after the call can be heard (%.1f s)" % t, t > 0.4)
		var widest := 0.0
		t = 0.0
		while t < 5.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			_keep_alive()
			player.model.face_instantly(Vector3(0, 0, 1))
			var from := sent.global_position - player.global_position
			from.y = 0.0
			widest = maxf(widest, rad_to_deg(Vector3(0, 0, 1).angle_to(from)))
		_check("...and he gets behind you (%.0f degrees round)" % widest, widest > 110.0)
	# Left to themselves, they call things, and hold off at times.
	EnemyMind._next_plan.erase(player.get_instance_id())
	var heard := {}
	var held := 0
	t = 0.0
	while t < 26.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		_keep_alive()
		for e in gang:
			if EnemyTactics.now() < e.mind._hold_until:
				held += 1
			for s in e.voice.said:
				heard[s] = true
	print("      heard: ", " | ".join(heard.keys()))
	_check("in half a minute's fight they say plenty (%d different things)" % heard.size(), heard.size() >= 8)
	# A blow lands: the one who struck says so, or a friend eggs it on.
	var reacted := {}
	var table: Dictionary = EnemyVoice.lines()["lines"]["loose"]
	EnemyMind._next_plan[player.get_instance_id()] = EnemyTactics.now() + 99.0
	for i in 12:
		EnemyVoice._said.clear()
		for e in gang:
			e.voice.hush()
			e._set_state(Enemy.State.CHASE)
			e.target = player
			e.voice.said.clear()
			e.mind._later.clear()
		gang[0].mind.swung(HitInfo.Result.HIT)
		for f in 100:
			await get_tree().physics_frame
			_keep_alive()
			for e in gang:
				e._cooldown = 999.0  # (no blows of their own to talk about)
				if not e.voice.said.is_empty():
					for topic: String in ["landed", "egg_on"]:
						if e.voice.said[-1] in table[topic] and (e == gang[0]) == (topic == "landed"):
							reacted[topic] = true
		if reacted.size() == 2:
			break
	_check("a blow lands: the striker crows (%s), a friend eggs him on (%s)" % [reacted.has("landed"), reacted.has("egg_on")],
			reacted.size() == 2)
	_clear()
	await _frames(3)


func _cover() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var a := await _add("bandit_sword", C + Vector3(0, 0, 2.6))
	var b := await _add("bandit_sword", C + Vector3(3.0, 0, 2.6))
	for e: Enemy in [a, b]:
		e._aggro(player, false)
		e.mind.can_break = false
	EnemyMind._next_plan[player.get_instance_id()] = EnemyTactics.now() + 99.0
	await _seconds(0.3)
	for e: Enemy in [a, b]:
		e._set_state(Enemy.State.CHASE)
		e._cooldown = 3.0
	a.health = a.max_health * 0.4
	a._apply_hit(_blow(a.max_health * 0.1, 0.06))
	_check("badly hurt, it cries out (%s)" % a.voice.said[-1], a.voice.is_speaking())
	_check("...and a friend takes it on", b.mind._protects == a and a.mind._behind == b)
	var between := 0
	var t := 0.0
	while t < 4.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		_keep_alive()
		if b.global_position.distance_to(player.global_position) + 0.8 < a.global_position.distance_to(player.global_position):
			between += 1
	_check("...standing nearer you than the hurt one (%.1f s of 4)" % (between / 60.0), between > 90)
	_check("...calling to him (%s)" % (b.voice.said[-1] if not b.voice.said.is_empty() else "nothing"), not b.voice.said.is_empty())
	_clear()
	await _frames(3)


## How far a light and a heavy blow throw it.
func _shoves() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var moved := []
	for stop: float in [0.05, 0.12]:
		var e := await _add("bandit_sword", C + Vector3(0, 0, 2.0))
		e._aggro(player, false)
		e._set_state(Enemy.State.CHASE)
		e._poise = 999.0
		e._reflex_wait = 9.0
		e.mind.enabled = false
		var from := e.global_position
		e._apply_hit(_blow(5.0, stop))
		var far := 0.0
		for i in 45:
			await get_tree().physics_frame
			far = maxf(far, e.global_position.z - from.z)
		moved.append(far)
		_clear()
		await _frames(3)
	_check("a light blow knocks it back a little (%.2f m), a heavy one a good step (%.2f m)" % moved, moved[0] > 0.08 and moved[1] > moved[0] * 1.8 and moved[1] < 2.0)


## How far an ordinary and a heavy blow move the player.
func _knocks_you() -> void:
	var moved := []
	for damage: float in [14.0, 45.0]:
		await _go_to(C + Vector3(0, 0.05, 0))
		player._set_state(Player.State.MOVE)
		var e := await _add("bandit_sword", C + Vector3(0, 0, -1.6))
		e.mind.enabled = false
		e._gave_up_left = 9999.0
		var hit := e.make_hit(0)
		hit.damage = damage
		hit.attack = null
		hit.origin = e.global_position
		player.is_blocking = false
		player._iframe_timer = 0.0
		var from := player.global_position
		player.receive_hit(hit)
		await _seconds(0.7)
		moved.append(player.global_position.distance_to(from))
		_clear()
		await _frames(3)
	_check("an ordinary blow moves you a little (%.2f m), a heavy one knocks you back (%.2f m)" % moved, moved[0] > 0.05 and moved[1] > 0.4 and moved[1] < 1.6)


func _bumps() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var a := await _add("bandit_sword", C + Vector3(0, 0, 1.8))
	var b := await _add("bandit_sword", C + Vector3(0, 0, 2.95))
	for e: Enemy in [a, b]:
		e._aggro(player, false)
		e._set_state(Enemy.State.CHASE)
		e._cooldown = 5.0
		e._reflex_wait = 9.0
	a._poise = 999.0
	await _frames(2)
	var from := b.global_position
	a._apply_hit(_blow(5.0, 0.14))
	var hit := false
	for i in 40:
		await get_tree().physics_frame
		hit = hit or b._shove.length() > 0.3
	_check("thrown into a friend, he staggers too (%.2f m)" % b.global_position.distance_to(from), hit)
	_clear()
	await _frames(3)


# --- Nerve ---------------------------------------------------------------------------------

func _fetches_help() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var run := await _add("bandit_sword", C + Vector3(0, 0, 3))
	var one := await _add("bandit_sword", C + Vector3(-1, 0, 38))
	var two := await _add("bandit_sword", C + Vector3(1, 0, 38))
	for e: Enemy in [one, two]:
		e.data = e.data.duplicate()
		e.data.leash_range = 60.0
	run.data = run.data.duplicate()
	run.data.leash_range = 60.0
	run._aggro(player, false)
	await _seconds(0.3)
	run.mind.can_break = true
	run._set_state(Enemy.State.CHASE)
	run.mind.run_away(player)
	_check("its nerve gone, a bandit runs, shouting (%s)" % run.voice.said[-1], run.state == Enemy.State.FLEE)
	_check("...toward friends who don't know yet", run.mind._helper in [one, two])
	var told := await _wait_for(func() -> bool: return one.state == Enemy.State.SEARCH and two.state == Enemy.State.SEARCH, 16.0)
	_check("...tells them, and they set off", told)
	var back := await _wait_for(func() -> bool: return one.target == player or two.target == player, 16.0)
	_check("...and he brings them back to you", back)
	_clear()
	await _frames(3)


func _begs() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var e := await _add("bandit_sword", C + Vector3(0, 0, 2))
	e._aggro(player, false)
	await _seconds(0.2)
	e._set_state(Enemy.State.CHASE)
	e.mind.run_away(player)
	var begged := false
	var t := 0.0
	while t < 3.0 and not begged:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		player.global_position = e.global_position + Vector3(0, 0, -1.3)
		begged = e.mind.is_begging()
	_check("caught, he begs (%s)" % e.voice.said[-1], begged)
	_check("...and doesn't swing", e.state == Enemy.State.FLEE and e._attack.attack == null or e.state != Enemy.State.ATTACK)
	await _go_to(C + Vector3(0, 0.05, -14))
	await _seconds(0.8)
	_check("let go, he runs", not e.mind.is_begging() and Vector3(e.velocity.x, 0, e.velocity.z).length() > 2.0)
	_clear()
	await _frames(3)


func _knights_stand() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var knights: Array[Enemy] = []
	for i in 3:
		knights.append(await _add("zealot", C + Vector3(-2 + 2 * i, 0, 3.5)))
	for e in knights:
		e._called = true
		e._aggro(player, false)
	await _seconds(0.3)
	knights[0]._die()
	knights[1]._die()
	var ran := false
	var t := 0.0
	while t < 6.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		_keep_alive()
		ran = ran or knights[2].state == Enemy.State.FLEE
	_check("the last Knight never runs, and says something (%s)" % (knights[2].voice.said[-1] if not knights[2].voice.said.is_empty() else "nothing"),
			not ran and not knights[2].voice.said.is_empty())
	_clear()
	await _frames(3)
	# Bandits: mostly they do.
	var broke := 0
	for round_ in 4:
		var gang: Array[Enemy] = []
		for i in 3:
			gang.append(await _add("bandit_sword", C + Vector3(-2 + 2 * i, 0, 3.5)))
		for e in gang:
			e._aggro(player, false)
		await _seconds(0.2)
		gang[0]._die()
		await _seconds(0.2)
		gang[1]._die()
		t = 0.0
		while t < 3.0 and gang[2].state != Enemy.State.FLEE:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			_keep_alive()
		if gang[2].state == Enemy.State.FLEE:
			broke += 1
		_clear()
		await _frames(3)
	_check("the last of three bandits often runs (%d of 4)" % broke, broke >= 1)


func _searches() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var a := await _add("bandit_sword", C + Vector3(-1, 0, 5))
	var b := await _add("bandit_sword", C + Vector3(1, 0, 5))
	for e: Enemy in [a, b]:
		e._aggro(player, false)
	await _seconds(0.4)
	await _go_to(FAR)
	for e: Enemy in [a, b]:
		e.mind.last_seen = C
		e._set_state(Enemy.State.CHASE)
		e._unseen = Enemy.LOSE_TRACK_TIME + 1.0
		e._los.clear()
	# (out of sight for good: the ground between is open, so say so)
	for e: Enemy in [a, b]:
		e.target = null
		e._awareness[player.get_multiplayer_authority()] = 1.0  # (they had seen you, or been hit)
	a.mind.start_search(C, a.mind.search_number())
	b.mind.start_search(C, b.mind.search_number())
	_check("having lost you, they look for you (%s)" % (a.voice.said[-1] if not a.voice.said.is_empty() else ""), a.state == Enemy.State.SEARCH and b.state == Enemy.State.SEARCH)
	var apart := 0.0
	var t := 0.0
	while t < 20.0 and (a.state == Enemy.State.SEARCH or b.state == Enemy.State.SEARCH):
		await get_tree().physics_frame
		t += 1.0 / 60.0
		apart = maxf(apart, a.global_position.distance_to(b.global_position))
	_check("...in different places (up to %.1f m apart)" % apart, apart > 4.0)
	_check("...then give up and go home (%.0f s)" % t, t > 4.0 and a.state in [Enemy.State.RETURN, Enemy.State.IDLE])
	# One of them finds you: the other comes too.
	a.mind.start_search(C, 0)
	b.mind.start_search(C, 1)
	a.raise_alarm(player, 0.3)
	b.raise_alarm(player, 0.3)
	_check("called while searching, both come", await _wait_for(func() -> bool: return a.is_fighting() and b.is_fighting(), 3.0))
	_clear()
	await _frames(3)


# --- Helpers ---------------------------------------------------------------------------------

func _blow(damage: float, stop: float) -> HitInfo:
	var hit := HitInfo.new()
	hit.attacker = player
	hit.origin = player.global_position
	hit.damage = damage
	hit.poise_damage = 1.0
	hit.hit_stop = stop
	return hit


func _last_topic(e: Enemy, topics: Array) -> bool:
	for s in e.voice.said:
		for topic: String in topics:
			for w: String in EnemyVoice.lines()["lines"][e.voice.style].get(topic, []):
				if s.ends_with(w):
					return true
	return false


## They can't notice the player (so calm life can be watched).
func _deaf(list: Array) -> void:
	for e: Enemy in list:
		e.data = e.data.duplicate()
		e.data.perception = 0.0
		e._gave_up_left = 9999.0


func _undeaf(list: Array) -> void:
	for e: Enemy in list:
		e.data.perception = 1.0
		e._gave_up_left = 0.0


func _look_away() -> void:
	player.model.face_instantly(Vector3(0, 0, 1))


func _keep_alive() -> void:
	player.health = player.max_health()
	player._poise = player.max_poise()


func _add(kind: String, at: Vector3) -> Enemy:
	var e := (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy
	e.position = at + Vector3.UP * 0.05
	get_tree().current_scene.add_child(e) if get_tree().current_scene else get_tree().root.add_child(e)
	e.add_to_group(&"check_spawned")
	await _frames(2)
	return e


func _clear() -> void:
	for n in get_tree().get_nodes_in_group(&"enemies"):
		n.remove_from_group(&"enemies")
		n.queue_free()


func _go_to(at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_keep_alive()
	await _frames(3)


func _box(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	get_tree().root.add_child(body)
	body.global_position = at


func _wait_for(done: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if done.call():
			return true
		_keep_alive()
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	return done.call()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _frames(int(s * Engine.physics_ticks_per_second))


func _check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
