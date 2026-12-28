extends Node
## Do friends see each other's faces and clothes? Two copies on this PC:
##   ... --script res://tests/run.gd -- net_face_check host     (and: net_face_check a)
## Each prints "RESULT <role> faces=..."; the two lines must be the same, with two different faces.
## Then the host writes and reads back a save's face (in memory, no file is touched).

const FACES := {"host": "1.2.3.1.0.1.0.6.6.0.0.1.3", "a": "8.0.0.3.0.0.1.10.0.6.2.4.0"}
const STYLES := {"host": "2.1.0.1.0.0.0.4.10.3", "a": "1.0.1.0.0.7.5.3.1.2"}


func _init() -> void:
	name = "NetFaceCheck"


func _ready() -> void:
	var role: String = OS.get_cmdline_user_args()[1]
	Net.player_name = "Host" if role == "host" else "Alda"
	Net.character = {"class": Classes.ALL[0].id, "body": 0 if role == "host" else 1, "color": 0, "face": FACES[role], "style": STYLES[role]}
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	for i in 1500:
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group(&"player").size() >= 2:
			break
	await get_tree().create_timer(3.0).timeout
	var out := []
	for p: Player in get_tree().get_nodes_in_group(&"player"):
		var cloak := p.find_children("Outfit_cloak*", "MeshInstance3D", true, false).any(func(n: MeshInstance3D) -> bool: return n.visible)
		out.append("%s worn=%s clothes=%s cloak=%s" % [p.net_face, not p.find_children("Outfit_kit_head*", "MeshInstance3D", true, false).is_empty(), p.net_style, cloak])
	out.sort()
	print("RESULT %s faces=%s" % [role, out])
	await get_tree().create_timer(4.0 if role == "host" else 0.5).timeout
	for p: Player in get_tree().get_nodes_in_group(&"player"):
		if role == "host" and p.is_multiplayer_authority():
			p._load_character({"class": String(Classes.ALL[0].id), "face": FACES["a"], "style": STYLES["a"]})
			print("RESULT host save face and clothes load: ", p.net_face == FACES["a"] and p.net_style == STYLES["a"])
			p._load_character({"class": String(Classes.ALL[0].id)})
			print("RESULT host old save has no face or clothes choice: ", p.net_face == "" and p.net_style == "")
	get_tree().quit()
