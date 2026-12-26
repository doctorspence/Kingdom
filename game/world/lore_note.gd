extends Node3D
## Something short to read or look at in the world (a notice, a ledger, a grave). Press interact to
## open it and again to put it away; walking off closes it too. Each player sees only their own.

@export var prompt := "Read"
@export var title := ""
@export_multiline var text := ""
## Walk this far away (metres) and it closes.
const CLOSE_AT := 4.0

var _layer: CanvasLayer
var _reader: Node3D


func _ready() -> void:
	add_to_group(&"interactables")
	add_to_group(&"lore_notes")
	set_process(false)


func _exit_tree() -> void:
	close()


func is_open() -> bool:
	return _layer != null


func get_interact_text() -> String:
	return "Put it away" if is_open() else prompt


func interact(player: Node3D) -> void:
	if is_open():
		close()
		return
	get_tree().call_group(&"lore_notes", &"close")
	_reader = player
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.theme = UiStyle.theme()
	_layer.add_child(centre)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 14)
	panel.add_child(box)
	var head := Label.new()
	head.text = title
	head.add_theme_font_override(&"font", UiStyle.serif_bold())
	head.add_theme_font_size_override(&"font_size", 24)
	head.add_theme_color_override(&"font_color", UiStyle.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var body := Label.new()
	body.text = text
	body.custom_minimum_size.x = 560.0
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override(&"font_size", 20)
	box.add_child(body)
	set_process(true)


func close() -> void:
	if _layer:
		_layer.queue_free()
	_layer = null
	_reader = null
	set_process(false)


func _process(_delta: float) -> void:
	if not is_instance_valid(_reader) or _reader.global_position.distance_to(global_position) > CLOSE_AT:
		close()
