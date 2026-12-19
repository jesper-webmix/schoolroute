extends CanvasLayer
## Esc: pauzemenu met hervatten, opslaan en terug naar het hoofdmenu.

var box: Control
var status: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.theme = UITheme.build()
	box.visible = false
	add_child(box)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(320, 0)
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UITheme.heading("Gepauzeerd"))
	for entry in [["Hervatten", _resume], ["Opslaan", _save], ["Hoofdmenu", _to_menu]]:
		var b := Button.new()
		b.text = entry[0]
		b.pressed.connect(entry[1])
		v.add_child(b)
	status = Label.new()
	status.add_theme_color_override("font_color", UITheme.MUTED)
	v.add_child(status)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if box.visible:
			_resume()
		else:
			_open()
		get_viewport().set_input_as_handled()

func _open() -> void:
	box.visible = true
	status.text = ""
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _resume() -> void:
	box.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _player_pos() -> Vector3:
	var p := get_parent().get_node_or_null("Player")
	return p.global_position if p else Vector3.ZERO

func _save() -> void:
	Saves.save_character(GameData.current, _player_pos())
	status.text = "Opgeslagen."

func _to_menu() -> void:
	Saves.save_character(GameData.current, _player_pos())
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
