class_name Style
## Palette and widget theme for every screen: dark navy, cyan, off-white, amber.
const NAVY := Color("071a33"); const PANEL := Color(.035, .11, .21, .94); const LINE := Color("1c6f92"); const CYAN := Color("35e0e6"); const TEAL := Color("3fe6a8")
const TEXT := Color("e9f3ee"); const DIM := Color("8fb1bd"); const AMBER := Color("ffb63d"); const RED := Color("ff5a4d")
const RARITY := {"common": Color("a9c3c9"), "uncommon": Color("7fe0a0"), "rare": Color("5cc4ff"), "epic": Color("c794ff"), "legendary": Color("ffc64a")}
static var _font: Font
static var _theme: Theme

static func font() -> Font:
	if _font == null: _font = load("res://fonts/departure_mono.woff2")
	return _font

static func box(bg: Color, border: Color, w := 3, pad := 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border; s.set_border_width_all(w); s.set_corner_radius_all(9); s.corner_detail = 1; s.anti_aliasing = false
	s.content_margin_left = pad; s.content_margin_right = pad; s.content_margin_top = pad * .6; s.content_margin_bottom = pad * .6
	return s

static func theme() -> Theme:
	if _theme: return _theme
	var t := Theme.new(); _theme = t; t.default_font = font(); t.default_font_size = 22
	t.set_stylebox("panel", "PanelContainer", box(PANEL, LINE, 3, 28))
	t.set_stylebox("normal", "Button", box(Color(.05, .17, .30), Color("1c5674"), 3)); t.set_stylebox("hover", "Button", box(Color(.07, .26, .42), CYAN, 3)); t.set_stylebox("pressed", "Button", box(Color(.10, .40, .52), CYAN, 3))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), CYAN, 3)); t.set_stylebox("disabled", "Button", box(Color(.04, .10, .17), Color("123449"), 3))
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: t.set_color(c, "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color("4f6b78")); t.set_color("font_color", "Label", TEXT)
	t.set_constant("separation", "VBoxContainer", 12); t.set_constant("separation", "HBoxContainer", 14); t.set_constant("h_separation", "GridContainer", 12); t.set_constant("v_separation", "GridContainer", 12)
	var g := box(Color("35e0e6"), Color("35e0e6"), 0, 6); g.content_margin_left = 5; var tr := box(Color(.04, .13, .22), LINE, 0, 6)
	t.set_stylebox("grabber", "VScrollBar", g); t.set_stylebox("grabber_highlight", "VScrollBar", g); t.set_stylebox("grabber_pressed", "VScrollBar", g); t.set_stylebox("scroll", "VScrollBar", tr)
	var sl := box(Color(.04, .13, .22), LINE, 2, 4); sl.content_margin_top = 7; sl.content_margin_bottom = 7; t.set_stylebox("slider", "HSlider", sl); var ga := box(Color("1f8fa6"), LINE, 2, 4); t.set_stylebox("grabber_area", "HSlider", ga); t.set_stylebox("grabber_area_highlight", "HSlider", ga)
	return t

static func label(txt: String, size := 22, col := TEXT, wrap := 0.0) -> Label:
	var l := Label.new(); l.text = txt; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	if wrap > 0: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = wrap
	return l

static func button(txt: String, cb: Callable, disabled := false) -> Button:
	var b := Button.new(); b.text = txt; b.disabled = disabled; b.pressed.connect(func(): Sfx.play("ui", .7); cb.call()); return b

static func photo(file: String) -> Texture2D:
	var path: String = Game.photo_dir + file
	if file == "" or not FileAccess.file_exists(path): return null
	var i := Image.load_from_file(ProjectSettings.globalize_path(path)); return ImageTexture.create_from_image(i) if i else null

static func money(v) -> String:
	var s := str(int(v)); var o := ""
	for i in s.length(): o += s[i] + ("," if (s.length() - i - 1) % 3 == 0 and i < s.length() - 1 else "")
	return o + " cr"
