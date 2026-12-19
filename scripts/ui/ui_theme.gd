class_name UITheme
## Epische fantasy-UI: warm goud en perkament op donker.

const GOLD := Color(0.90, 0.76, 0.46)
const GOLD_DIM := Color(0.58, 0.47, 0.27)
const PARCH := Color(0.95, 0.91, 0.80)
const MUTED := Color(0.72, 0.66, 0.54)
const INK := Color(0.06, 0.05, 0.05, 0.86)

static func _box(bg: Color, border: Color, bw := 1, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(2)
	s.content_margin_left = pad + 6
	s.content_margin_right = pad + 6
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s

static func title_font() -> Font:
	return load("res://assets/fonts/Cinzel.ttf") as Font

static func build() -> Theme:
	var t := Theme.new()
	var body := load("res://assets/fonts/CrimsonText-Regular.ttf") as Font
	var bold := load("res://assets/fonts/CrimsonText-SemiBold.ttf") as Font
	t.default_font = body
	t.default_font_size = 22
	for ctl in ["Label", "RichTextLabel", "Button", "LineEdit", "ItemList"]:
		t.set_color("font_color", ctl, PARCH)
	t.set_font("normal_font", "RichTextLabel", body)
	t.set_font("bold_font", "RichTextLabel", bold)
	t.set_font_size("normal_font_size", "RichTextLabel", 22)
	t.set_font("font", "Button", title_font())
	t.set_font_size("font_size", "Button", 22)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", MUTED)
	t.set_stylebox("normal", "Button", _box(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0), 1, 8))
	t.set_stylebox("hover", "Button", _box(Color(0.90, 0.76, 0.46, 0.10), GOLD_DIM, 1, 8))
	t.set_stylebox("pressed", "Button", _box(Color(0.90, 0.76, 0.46, 0.22), GOLD, 1, 8))
	t.set_stylebox("disabled", "Button", _box(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0), 1, 8))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), GOLD_DIM, 1, 8))
	t.set_stylebox("panel", "PanelContainer", _box(INK, GOLD_DIM, 1, 18))
	t.set_stylebox("normal", "LineEdit", _box(Color(0, 0, 0, 0.5), GOLD_DIM, 1, 8))
	t.set_stylebox("focus", "LineEdit", _box(Color(0, 0, 0, 0.5), GOLD, 1, 8))
	t.set_stylebox("panel", "ItemList", _box(Color(0, 0, 0, 0.35), GOLD_DIM, 1, 6))
	t.set_stylebox("selected", "ItemList", _box(Color(0.90, 0.76, 0.46, 0.18), GOLD, 1, 4))
	t.set_stylebox("selected_focus", "ItemList", _box(Color(0.90, 0.76, 0.46, 0.18), GOLD, 1, 4))
	t.set_color("font_selected_color", "ItemList", GOLD)
	t.set_constant("v_separation", "ItemList", 6)
	t.set_font_size("font_size", "ItemList", 24)
	return t

static func heading(text: String, size := 30) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", GOLD)
	return l
