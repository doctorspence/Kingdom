extends Node
## Enemy voices and nerve over the network: one host and one joining player ("a"), both on this PC.
##   ... --script res://tests/run.gd -- net_mind_check host
##   ... --script res://tests/run.gd -- net_mind_check a
## The host makes a bandit-side enemy speak, then run; the friend's machine must show the same words, in the
## same voice, and the same state. Prints "RESULT <role> <name>=PASS|FAIL".

var role := "host"
var enemy: Enemy
var t := 0.0
var step := 0
var _heard := ""
var _ran := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	role = args[1] if args.size() > 1 else "host"
	Net.player_name = "Host" if role == "host" else "Alda"
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		print("RESULT %s timeout=FAIL" % role)
		get_tree().quit(3))


func _physics_process(delta: float) -> void:
	if enemy == null and get_tree().get_nodes_in_group(&"player").size() < 2:
		return  # (once started it runs to the end, even when the guest has left)
	if enemy == null:
		enemy = get_tree().current_scene.get_node_or_null("Enemies/Marauder") as Enemy
		return
	t += delta
	for n in get_tree().get_nodes_in_group(&"player"):
		(n as Player).health = maxf((n as Player).health, 50.0)
	if role == "host":
		_host()
	else:
		_guest()


func _host() -> void:
	if step == 0 and t > 3.0:
		step = 1
		enemy._gave_up_left = 999.0
		enemy.voice.folder = "rogue_c"
		enemy.voice.say_ids(PackedStringArray(["name_0", "flank_1"]), EnemyVoice.Loud.SHOUT)
		_check("speaks", enemy.voice.is_speaking())
	elif step == 1 and t > 7.0:
		step = 2
		enemy.mind.run_away(get_tree().get_first_node_in_group(&"local_player") as Player)
		_check("runs", enemy.state == Enemy.State.FLEE)
	elif step == 2 and t > 14.0:
		get_tree().quit()


func _guest() -> void:
	if enemy.voice.said.has("Wat! Go round! Go round!"):
		_heard = enemy.voice.folder
	_ran = _ran or enemy.state == Enemy.State.FLEE
	if t > 11.0 and step == 0:
		step = 1
		_check("hears_the_same_words", _heard != "")
		_check("in_the_same_voice", _heard == "rogue_c")
		_check("sees_it_run", _ran)
		get_tree().quit()


func _check(what: String, ok: bool) -> void:
	print("RESULT %s %s=%s" % [role, what, "PASS" if ok else "FAIL"])
