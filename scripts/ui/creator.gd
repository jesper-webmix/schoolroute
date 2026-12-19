extends Control
## Character creator: kies naam, race en class, zie bonussen, start de wereld.

var name_edit: LineEdit
var race_list: ItemList
var class_list: ItemList
var info: RichTextLabel
var race_ids: Array = []
var class_ids: Array = []

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 60; root.offset_top = 40; root.offset_right = -60; root.offset_bottom = -40
	root.add_theme_constant_override("separation", 14)
	add_child(root)
	var title := Label.new()
	title.text = "HOLLOWMARCH: kies je held"
	title.add_theme_font_size_override("font_size", 36)
	root.add_child(title)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Naam"
	name_edit.text = "Wanderer"
	root.add_child(name_edit)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 20)
	root.add_child(cols)
	race_list = _make_list(cols, "Race")
	class_list = _make_list(cols, "Class")
	for id in GameData.races:
		race_ids.append(id)
		race_list.add_item(GameData.races[id].name)
	for id in GameData.classes:
		class_ids.append(id)
		class_list.add_item(GameData.classes[id].name)
	race_list.select(0); class_list.select(0)
	race_list.item_selected.connect(func(_i): _refresh())
	class_list.item_selected.connect(func(_i): _refresh())
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.custom_minimum_size = Vector2(420, 0)
	cols.add_child(info)
	var go := Button.new()
	go.text = "Begin het avontuur"
	go.custom_minimum_size = Vector2(0, 48)
	go.pressed.connect(_start)
	root.add_child(go)
	_refresh()

func _make_list(parent: Control, header: String) -> ItemList:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(240, 0)
	var l := Label.new()
	l.text = header
	box.add_child(l)
	var il := ItemList.new()
	il.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(il)
	parent.add_child(box)
	return il

func _preview() -> Character:
	var c := Character.new()
	c.setup(race_ids[race_list.get_selected_items()[0]], class_ids[class_list.get_selected_items()[0]], GameData)
	return c

func _refresh() -> void:
	var c := _preview()
	var race: Dictionary = GameData.races[c.race_id]
	var t := "[b]%s[/b]\n" % race.name
	t += "Bonus: %s\n" % JSON.stringify(race.bonuses)
	t += "Zwakte: %s\n\n" % (JSON.stringify(race.weakness) if race.weakness else "geen")
	t += "[b]%s[/b], startskills:\n" % GameData.classes[c.class_id].name
	for sid in GameData.classes[c.class_id].start_skills:
		t += "  %s: level %d\n" % [GameData.skills[sid].name, c.level(sid)]
	var abil: Array = []
	for a in GameData.abilities.values():
		if c.knows_ability(a):
			abil.append(a.id)
	t += "\nStart-abilities: %s" % (", ".join(abil) if abil else "geen")
	info.text = t

func _start() -> void:
	var c := _preview()
	c.char_name = name_edit.text if name_edit.text.strip_edges() != "" else "Wanderer"
	GameData.current = c
	get_tree().change_scene_to_file("res://scenes/main.tscn")
