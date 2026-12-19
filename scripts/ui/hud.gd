extends CanvasLayer
## HUD: Tab toont skills. F = test-XP (houthakken), G = test-XP (melee). Alleen voor ontwikkeling.

var panel: PanelContainer
var text: RichTextLabel
var toast: Label
var toast_t := 0.0

func _ready() -> void:
	panel = PanelContainer.new()
	panel.position = Vector2(30, 30)
	panel.custom_minimum_size = Vector2(380, 0)
	panel.visible = false
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.custom_minimum_size = Vector2(360, 0)
	panel.add_child(text)
	add_child(panel)
	toast = Label.new()
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.position.y = 80
	toast.add_theme_font_size_override("font_size", 26)
	add_child(toast)
	var hint := Label.new()
	hint.text = "WASD lopen · Shift sprint · V 1e/3e persoon · Tab skills · F/G test-XP · Esc muis vrij"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(20, -40)
	add_child(hint)
	if GameData.current == null:
		GameData.current = Character.new()
		GameData.current.setup("marcher", "vanguard", GameData)
	GameData.current.level_up.connect(_on_level_up)

func _on_level_up(skill_id: String, lvl: int) -> void:
	toast.text = "%s is nu level %d!" % [GameData.skills[skill_id].name, lvl]
	toast_t = 3.0
	_render()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_TAB:
			panel.visible = not panel.visible
			_render()
		KEY_F:
			GameData.current.add_xp("woodcutting", 40.0); _render()
		KEY_G:
			GameData.current.add_xp("melee", 40.0); _render()

func _process(delta: float) -> void:
	toast_t -= delta
	if toast_t <= 0.0:
		toast.text = ""

func _render() -> void:
	if not panel.visible:
		return
	var c: Character = GameData.current
	var t := "[b]%s[/b]: %s %s, totaal level %d\n\n" % [c.char_name, GameData.races[c.race_id].name, GameData.classes[c.class_id].name, c.total_level()]
	for fam in GameData.families:
		t += "[b]%s[/b]\n" % fam.capitalize()
		for sid in GameData.families[fam]:
			var l := c.level(sid)
			if l > 1 or c.xp[sid] > 0:
				var nxt := Xp.xp_for_level(c.base_level(sid) + 1)
				t += "  %s %d  (%d/%d xp)\n" % [GameData.skills[sid].name, l, c.xp[sid], nxt]
	text.text = t
