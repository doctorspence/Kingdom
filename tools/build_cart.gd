extends SceneTree
## Bakes the roadside cart (levels/tithelands/props/cart.tscn uses it) from the craftsman's kit, game/world/oak_craft.gd.
##   Godot_console.exe --headless --path . --script res://tools/build_cart.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var mesh: ArrayMesh = load("res://game/world/oak_craft.gd").cart(1.56, 2.8, 0.55, 0.46, false)
	for s in mesh.get_surface_count():
		var m := mesh.surface_get_material(s) as ShaderMaterial
		mesh.surface_set_material(s, load("res://assets/outpost/materials/craft_%s.tres" % m.shader.resource_path.get_file().get_basename()))
	print("cart saved: ", error_string(ResourceSaver.save(mesh, "res://levels/tithelands/props/cart_mesh.res", ResourceSaver.FLAG_COMPRESS)))
	quit()
