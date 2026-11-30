extends Node
## The map screen's picture of every zone (game/ui/map_panel.gd), so the map can show
## zones you aren't standing in: res://maps/minimap_<zone id>.png, 256 px, from each
## zone's own terrain. Rerun after changing a zone's ground.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- ../tools/render_minimaps

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: String in Net.ZONES:
		var scene: Node = load(Net.ZONES[id]).instantiate()
		get_tree().root.add_child(scene)
		for i in 10:
			await get_tree().process_frame
		var terrain := scene.get_node_or_null("Terrain")
		if terrain and terrain.has_method(&"map_image"):
			var img: Image = terrain.call(&"map_image", 256)
			var path := "res://maps/minimap_%s.png" % id
			img.save_png(path)
			print("saved ", path)
		else:
			push_error("no terrain in " + id)
		scene.queue_free()
		for i in 5:
			await get_tree().process_frame
	get_tree().quit()
