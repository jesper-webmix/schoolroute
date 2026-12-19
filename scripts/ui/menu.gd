extends Node
## Hoofdmenu: levende 3D-achtergrond, Doorgaan (Skyrim), karakterlijst (WoW), nieuwe held.

var ui: Control
var pages: Dictionary = {}
var char_list: ItemList
var char_info: RichTextLabel
var load_btn: Button
var del_btn: Button
var continue_btn: Button
var slots: Array = []
# creator
var name_edit: LineEdit
var race_list: ItemList
var class_list: ItemList
var creator_info: RichTextLabel
var music: AudioStreamPlayer
var race_ids: Array = []
var class_ids: Array = []

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var world: Node3D = preload("res://scripts/world/world.gd").new()
	world.menu_mode = true
	add_child(world)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = UITheme.build()
	layer.add_child(ui)
	_vignette()
	pages["main"] = _build_main()
	pages["chars"] = _build_chars()
	pages["create"] = _build_creator()
	pages["options"] = _build_options()
	for p in pages.values():
		ui.add_child(p)
	_start_music()
	_show("main")

func _start_music() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	var vol := float(cfg.get_value("audio", "music", 0.8))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol, 0.0001)))
	var stream := load("res://assets/audio/theme.ogg") as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	music = AudioStreamPlayer.new()
	music.stream = stream
	music.volume_db = -40.0
	add_child(music)
	music.play()
	create_tween().tween_property(music, "volume_db", -6.0, 4.0)

func _vignette() -> void:
	# donker verloop links voor leesbaarheid, lichte vignet rondom
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.02, 0.01, 0.82))
	g.set_color(1, Color(0.03, 0.02, 0.01, 0.0))
	g.set_offset(1, 0.6)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_LINEAR
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(1, 0.5)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tr)
	var g2 := Gradient.new()
	g2.set_color(0, Color(0, 0, 0, 0.0))
	g2.set_color(1, Color(0, 0, 0, 0.5))
	g2.set_offset(0, 0.6)
	var gt2 := GradientTexture2D.new()
	gt2.gradient = g2
	gt2.fill = GradientTexture2D.FILL_RADIAL
	gt2.fill_from = Vector2(0.5, 0.5)
	gt2.fill_to = Vector2(1.0, 0.5)
	var v := TextureRect.new()
	v.texture = gt2
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.stretch_mode = TextureRect.STRETCH_SCALE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(v)

func _show(name: String) -> void:
	for k in pages:
		pages[k].visible = (k == name)
	if name == "chars":
		_refresh_chars()
	if name == "main":
		_refresh_main()

func _btn(text: String, cb: Callable, parent: Control) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _page_root() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c

# ---------- hoofdpagina ----------
func _build_main() -> Control:
	var root := _page_root()
	var v := VBoxContainer.new()
	v.position = Vector2(120, 150)
	v.custom_minimum_size = Vector2(420, 0)
	v.add_theme_constant_override("separation", 6)
	root.add_child(v)
	var t := UITheme.heading("HOLLOWMARCH", 64)
	t.add_theme_color_override("font_shadow_color", Color(0.1, 0.05, 0.0, 0.9))
	t.add_theme_constant_override("shadow_offset_x", 3)
	t.add_theme_constant_override("shadow_offset_y", 4)
	t.add_theme_constant_override("outline_size", 0)
	v.add_child(t)
	var sub := Label.new()
	sub.text = "Een land dat zich zijn grootsheid herinnert"
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", UITheme.MUTED)
	sub.add_theme_font_size_override("font_size", 24)
	v.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 50)
	v.add_child(gap)
	continue_btn = _btn("Doorgaan", _continue, v)
	_btn("Mijn helden", func(): _show("chars"), v)
	_btn("Nieuwe held", func(): _show("create"); _refresh_creator(), v)
	_btn("Opties", func(): _show("options"), v)
	_btn("Afsluiten", func(): get_tree().quit(), v)
	var ver := Label.new()
	ver.text = "Pre-alpha · tech-test"
	ver.add_theme_color_override("font_color", UITheme.MUTED)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(30, -40)
	root.add_child(ver)
	return root

func _refresh_main() -> void:
	var s := Saves.list_slots()
	continue_btn.disabled = s.is_empty()
	if not s.is_empty():
		var l: Dictionary = s[0]
		continue_btn.text = "Doorgaan  ·  %s" % l.name
	else:
		continue_btn.text = "Doorgaan"

func _continue() -> void:
	var s := Saves.list_slots()
	if not s.is_empty():
		_play(s[0])

func _play(slot: Dictionary) -> void:
	GameData.current = Saves.load_slot(slot)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

# ---------- karakterlijst ----------
func _panel_page(title: String) -> Array:
	var root := _page_root()
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(980, 560)
	panel.position = Vector2(-490, -280)
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	v.add_child(UITheme.heading(title))
	return [root, v]

func _build_chars() -> Control:
	var a := _panel_page("Mijn helden")
	var v: VBoxContainer = a[1]
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 20)
	v.add_child(cols)
	char_list = ItemList.new()
	char_list.custom_minimum_size = Vector2(460, 0)
	char_list.item_selected.connect(func(_i): _update_char_info())
	char_list.item_activated.connect(func(_i): _load_selected())
	cols.add_child(char_list)
	char_info = RichTextLabel.new()
	char_info.bbcode_enabled = true
	char_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(char_info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	load_btn = _btn("Speel", _load_selected, row)
	del_btn = _btn("Verwijder", _delete_selected, row)
	_btn("Nieuwe held", func(): _show("create"); _refresh_creator(), row)
	_btn("Terug", func(): _show("main"), row)
	return a[0]

func _refresh_chars() -> void:
	slots = Saves.list_slots()
	char_list.clear()
	for s in slots:
		var c := Saves.load_slot(s)
		var race: String = GameData.races[s.race].name
		var cls: String = GameData.classes[s["class"]].name
		char_list.add_item("%s   ·   %s %s   ·   lvl %d" % [s.name, race, cls, c.total_level()])
	Saves.active_id = ""
	if slots.size() > 0:
		char_list.select(0)
	_update_char_info()

func _update_char_info() -> void:
	var sel := char_list.get_selected_items()
	var has := sel.size() > 0
	load_btn.disabled = not has
	del_btn.disabled = not has
	if not has:
		char_info.text = "[i]Nog geen helden. Maak er een in [b]Nieuwe held[/b].[/i]"
		return
	var s: Dictionary = slots[sel[0]]
	var c := Saves.load_slot(s)
	Saves.active_id = ""
	var best: Array = []
	for sid in c.xp:
		if c.base_level(sid) > 1:
			best.append([c.base_level(sid), GameData.skills[sid].name])
	best.sort_custom(func(a, b): return a[0] > b[0])
	var t := "[b]%s[/b]\n%s %s\n\nSpeeltijd: %s\nTotaal level: %d\n\n[b]Hoogste skills[/b]\n" % [s.name, GameData.races[s.race].name, GameData.classes[s["class"]].name, Saves.format_time(float(s.get("playtime", 0))), c.total_level()]
	for i in mini(5, best.size()):
		t += "  %s  %d\n" % [best[i][1], best[i][0]]
	t += "\nLaatst gespeeld: %s" % Time.get_datetime_string_from_unix_time(int(s.saved_at), true)
	char_info.text = t

func _load_selected() -> void:
	var sel := char_list.get_selected_items()
	if sel.size() > 0:
		_play(slots[sel[0]])

func _delete_selected() -> void:
	var sel := char_list.get_selected_items()
	if sel.size() > 0:
		Saves.delete_slot(slots[sel[0]].id)
		_refresh_chars()

# ---------- creator ----------
func _build_creator() -> Control:
	var a := _panel_page("Nieuwe held")
	var v: VBoxContainer = a[1]
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Naam"
	name_edit.text = "Wanderer"
	v.add_child(name_edit)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	v.add_child(cols)
	race_list = _creator_list(cols, "Ras")
	class_list = _creator_list(cols, "Class")
	for id in GameData.races:
		race_ids.append(id)
		race_list.add_item(GameData.races[id].name)
	for id in GameData.classes:
		class_ids.append(id)
		class_list.add_item(GameData.classes[id].name)
	race_list.select(0)
	class_list.select(0)
	race_list.item_selected.connect(func(_i): _refresh_creator())
	class_list.item_selected.connect(func(_i): _refresh_creator())
	creator_info = RichTextLabel.new()
	creator_info.bbcode_enabled = true
	creator_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(creator_info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	_btn("Begin het avontuur", _create_and_play, row)
	_btn("Terug", func(): _show("main"), row)
	return a[0]

func _creator_list(parent: Control, header: String) -> ItemList:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(220, 0)
	var l := Label.new()
	l.text = header
	l.add_theme_color_override("font_color", UITheme.GOLD)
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

func _refresh_creator() -> void:
	var c := _preview()
	var race: Dictionary = GameData.races[c.race_id]
	var t := "[b]%s[/b]\nBonus: %s\nZwakte: %s\n\n" % [race.name, JSON.stringify(race.bonuses), JSON.stringify(race.weakness) if race.weakness else "geen"]
	t += "[b]%s[/b], startskills\n" % GameData.classes[c.class_id].name
	for sid in GameData.classes[c.class_id].start_skills:
		t += "  %s  level %d\n" % [GameData.skills[sid].name, c.level(sid)]
	var abil: Array = []
	for a in GameData.abilities.values():
		if c.knows_ability(a):
			abil.append(a.id)
	t += "\nStart-abilities: %s" % (", ".join(abil) if abil else "geen")
	creator_info.text = t

func _create_and_play() -> void:
	var c := _preview()
	c.char_name = name_edit.text.strip_edges() if name_edit.text.strip_edges() != "" else "Wanderer"
	GameData.current = c
	Saves.create_slot(c)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

# ---------- opties ----------
func _build_options() -> Control:
	var a := _panel_page("Opties")
	var v: VBoxContainer = a[1]
	var cb := CheckBox.new()
	cb.text = "Volumetrische mist (zwaar voor de videokaart)"
	cb.button_pressed = true
	cb.toggled.connect(func(on): ProjectSettings.set_setting("hollowmarch/volumetric_fog", on))
	v.add_child(cb)
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 14)
	var vl := Label.new()
	vl.text = "Volume"
	vrow.add_child(vl)
	var vs := HSlider.new()
	vs.min_value = 0.0
	vs.max_value = 1.0
	vs.step = 0.05
	vs.custom_minimum_size = Vector2(320, 24)
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	vs.value = float(cfg.get_value("audio", "music", 0.8))
	vs.value_changed.connect(func(v: float):
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
		var c := ConfigFile.new()
		c.load("user://settings.cfg")
		c.set_value("audio", "music", v)
		c.save("user://settings.cfg"))
	vrow.add_child(vs)
	v.add_child(vrow)
	var note := Label.new()
	note.text = "Meer instellingen volgen: resolutie, schaduwen, volume, besturing."
	note.add_theme_color_override("font_color", UITheme.MUTED)
	v.add_child(note)
	_btn("Terug", func(): _show("main"), v)
	return a[0]
