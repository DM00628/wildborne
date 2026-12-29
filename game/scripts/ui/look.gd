class_name Look
extends RefCounted
## The interface's colours and shared widgets: night-pine panels, moonlit text, one ember accent.
const INK := Color("#0c191a")
const PINE := Color("#15302f")
const MOON := Color("#f4ecd6")
const MIST := Color("#a9c4bc")
const EMBER := Color("#f0a94b")
const MOSS := Color("#9dc06a")
const ROSE := Color("#e0705a")

static func box(c: Color, r := 14, pad := 16, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.corner_radius_top_left = r; s.corner_radius_bottom_right = r
	s.corner_radius_top_right = int(r * .35); s.corner_radius_bottom_left = int(r * .35) # leaf-shaped corners
	s.content_margin_left = pad; s.content_margin_right = pad; s.content_margin_top = pad * .7; s.content_margin_bottom = pad * .7
	if border.a > 0:
		s.border_color = border
		s.set_border_width_all(2)
	return s

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = int(18 * Settings.text_scale)
	for c in ["Label", "RichTextLabel", "Button", "CheckButton", "LineEdit", "OptionButton"]:
		t.set_color("font_color", c, MOON)
	t.set_color("default_color", "RichTextLabel", MOON)
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, box(Color(PINE, .92), 14, 20))
		t.set_stylebox("hover", c, box(Color("#22504a"), 14, 20))
		t.set_stylebox("pressed", c, box(EMBER, 14, 20))
		t.set_stylebox("focus", c, box(Color.TRANSPARENT, 14, 20, EMBER))
		t.set_stylebox("disabled", c, box(Color(PINE, .4), 14, 20))
		t.set_color("font_hover_color", c, Color.WHITE)
		t.set_color("font_pressed_color", c, INK)
		t.set_color("font_disabled_color", c, Color(MIST, .5))
	t.set_stylebox("panel", "PanelContainer", box(Color(INK, .90), 26, 26))
	t.set_stylebox("normal", "LineEdit", box(Color(PINE, .95), 10, 14))
	t.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, 10, 14, EMBER))
	t.set_stylebox("slider", "HSlider", _bar(Color("#2c4b47")))
	t.set_stylebox("grabber_area", "HSlider", _bar(MOSS)); t.set_stylebox("grabber_area_highlight", "HSlider", _bar(EMBER))
	t.set_constant("separation", "VBoxContainer", 10); t.set_constant("separation", "HBoxContainer", 10)
	return t

static func _bar(c: Color) -> StyleBoxFlat:
	var s := box(c, 4, 0); s.content_margin_top = 4; s.content_margin_bottom = 4
	return s

static func label(text: String, size := 18, c := MOON, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(size * Settings.text_scale))
	l.add_theme_color_override("font_color", c)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func button(text: String, cb: Callable, min_w := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 48)
	b.pressed.connect(func(): Audio.play("tick"); cb.call())
	return b

static func shade(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .6)); l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_color_override("font_outline_color", Color(INK, .72)); l.add_theme_constant_override("outline_size", 7)
	return l
