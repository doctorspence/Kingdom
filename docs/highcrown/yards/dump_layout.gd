extends SceneTree
func conv(v):
	if v is Vector2: return [v.x, v.y]
	if v is Vector3: return [v.x, null if is_nan(v.y) else v.y, v.z]
	if v is Array or v is PackedVector2Array:
		var o := []
		for e in v: o.append(conv(e))
		return o
	if v is Dictionary:
		var d := {}
		for k in v: d[str(k)] = conv(v[k])
		return d
	if v is Rect2: return [v.position.x, v.position.y, v.end.x, v.end.y]
	if v is float and is_nan(v): return null
	if v is StringName: return str(v)
	return v
func _init():
	var L = load("res://levels/highcrown/highcrown_layout.gd")
	var out := {}
	for k in ["TERRACES","RAMPS","WALLS","GATES","TOWERS","STAIRS","HALLS","COVER","PROPS","STAKES","SHRINES","CHESTS","PACKS","GATE_DOORS","GRAVES","BREACHES","TUNNELS","SMOKE"]:
		out[k] = conv(L.get(k))
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out)); f.close(); quit()
