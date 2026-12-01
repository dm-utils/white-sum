class_name Art
extends RefCounted
## Art layer of White Sum (kit design 16.8): theme table, active theme, depth, badge and widget styling.
## Static only; same interface in every game so it can move into the kit later (16.11).

const THEMES := { # first key is the default
	"ivory_jade": {"name": {"nl": "Ivoor en jade", "en": "Ivory and jade"},
		"colors": {"bg_top": Color("6B4528"), "bg_bottom": Color("3A2313"), "board": Color(0.118, 0.067, 0.031, 0.42),
			"frame": Color(0.886, 0.804, 0.651, 0.35), "shadow": Color(0, 0, 0, 0.4), "side": Color("B7A380"),
			"gloss": Color(1, 1, 1, 0.75), "text": Color("FFF8E6"), "dim": Color("E2CDA6"), "accent": Color("F3B54A"),
			"button": Color("F3ECDC"), "button_pressed": Color("E2D6BC"), "button_text": Color("3A2313"),
			"badge": Color("3A2313"), "badge_text": Color("FFF8E6"),
			"piece": Color("F3ECDC"), "pip": Color("1F6A56"), "pip_chosen": Color("C87A1C"),
			"tray": Color(0.118, 0.067, 0.031, 0.55), "band": Color(0.953, 0.71, 0.29, 0.2),
			"grain": Color(0.165, 0.09, 0.039, 0.35), "lamp": Color(1.0, 0.886, 0.659, 0.38),
			"panel": Color("3A2313"), "boot": Color("6B4528")},
		"assets": ["piece_stone", "piece_pip_jade", "piece_pip_amber"]},
}
const SHADOW_DY := 0.05 ## shadow offset, in cells
const SIDE := 0.06 ## side face, in cells
const LIFT := 0.04 ## lifted piece moves up, in cells
const BADGE := 0.36 ## badge diameter, in cells
const BADGE_FONT := 0.26
const BUTTON_RADIUS := 20

static var theme := "" ## active theme id; "" until init
static var numbers := false
static var motion := true ## ambient animation; White Sum has none yet, the option is stored for later
static var still := false ## true under --shot: nothing read or written, no ambient animation
static var _tex := {}
static var _box := StyleBoxFlat.new()
static var _bold: FontVariation


## Settings file (unless debug.shot), then --theme, --numbers and --no-motion.
static func init(debug: Dictionary) -> void:
	still = debug.has("shot")
	var s := WhiteSettings.defaults(ids()) if still else WhiteSettings.read(ids())
	theme = s.theme
	numbers = s.numbers
	motion = s.motion
	if THEMES.has(str(debug.get("theme", ""))):
		theme = str(debug.theme)
	if debug.has("numbers"):
		numbers = true
	if debug.has("no-motion"):
		motion = false
	_tex.clear()


static func ids() -> PackedStringArray:
	return PackedStringArray(THEMES.keys())


## Colour table of the active theme.
static func colors() -> Dictionary:
	return THEMES.get(theme if THEMES.has(theme) else ids()[0]).colors


static func color(key: String) -> Color:
	var th: Dictionary = THEMES.get(theme if THEMES.has(theme) else ids()[0])
	if not th.colors.has(key):
		push_error("Art: no colour '%s'" % key)
		return Color.MAGENTA
	return th.colors[key]


static func tex(name: String) -> Texture2D:
	var id := theme if THEMES.has(theme) else ids()[0]
	var key := id + "/" + name
	if not _tex.has(key):
		var path := "res://art/%s/%s.svg" % [id, name]
		if not ResourceLoader.exists(path):
			path = "res://art/shared/%s.svg" % name
		_tex[key] = load(path) if ResourceLoader.exists(path) else null
	return _tex[key]


static func theme_name(id: String) -> String:
	var names: Dictionary = THEMES.get(id, {}).get("name", {})
	return str(names.get(WhiteText.lang, names.get("en", id)))


static func set_theme(id: String) -> void:
	if not THEMES.has(id):
		return
	theme = id
	_save()


static func set_numbers(on: bool) -> void:
	numbers = on
	_save()


static func set_motion(on: bool) -> void:
	motion = on
	_save()


static func _save() -> void:
	if still:
		return
	var s := WhiteSettings.read(ids())
	s.theme = theme
	s.numbers = numbers
	s.motion = motion
	WhiteSettings.write(s, ids())


## Shadow and side face of a rounded piece in rect (design 16.4); returns the top-face rect.
static func draw_depth(ci: CanvasItem, rect: Rect2, radius: float, cell: float, lifted: bool,
		alpha: float = 1.0) -> Rect2:
	var r := rect
	var dy := SHADOW_DY * cell
	if lifted:
		r.position.y -= LIFT * cell
		dy *= 2.0
	_box.set_corner_radius_all(int(radius))
	# soft edge: outline 3 % larger at half alpha, then the shadow itself
	_box.bg_color = color("shadow")
	_box.bg_color.a *= 0.5 * alpha
	ci.draw_style_box(_box, Rect2(r.position + Vector2(0, dy), r.size).grow(r.size.x * 0.015))
	_box.bg_color = color("shadow")
	_box.bg_color.a *= alpha
	ci.draw_style_box(_box, Rect2(r.position + Vector2(0, dy), r.size))
	_box.bg_color = color("side")
	_box.bg_color.a *= alpha
	ci.draw_style_box(_box, r)
	return Rect2(r.position, r.size - Vector2(0, SIDE * cell))


## Value as a numeral in a badge at the bottom-right of the top face (numbers option, 16.6).
static func draw_badge(ci: CanvasItem, rect: Rect2, value: int, cell: float) -> void:
	var d := BADGE * cell
	var c := rect.end - Vector2(d, d) * 0.5 - Vector2(cell, cell) * 0.02
	ci.draw_circle(c, d / 2.0, color("badge"))
	var font := _bold_font()
	var fs := maxi(int(BADGE_FONT * cell), 1)
	var txt := str(value)
	var s := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var at := Vector2(c.x - s.x / 2.0, c.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0)
	ci.draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color("badge_text"))


static func _bold_font() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.8
	return _bold


static func style_button(b: Button) -> void:
	var fill := {"normal": color("button"), "hover": color("button").lightened(0.15),
		"pressed": color("button_pressed"), "hover_pressed": color("button_pressed"),
		"disabled": Color(color("button"), 0.35)}
	for state in fill:
		var box := StyleBoxFlat.new()
		box.bg_color = fill[state]
		box.set_corner_radius_all(BUTTON_RADIUS)
		box.content_margin_left = WhiteTheme.BUTTON_PADDING
		box.content_margin_right = WhiteTheme.BUTTON_PADDING
		if state != "disabled":
			box.shadow_color = color("shadow")
			box.shadow_size = 4
			box.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(state, box)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, color("button_text"))
	b.add_theme_color_override("font_disabled_color", Color(color("button_text"), 0.55))


## Level tab: dark tray when not chosen, ivory stone when chosen.
static func style_tab(b: Button) -> void:
	style_button(b)
	for state in ["normal", "hover"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color("tray")
		box.border_color = color("frame")
		box.set_border_width_all(1)
		box.set_corner_radius_all(BUTTON_RADIUS)
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override("font_color", color("dim"))
	b.add_theme_color_override("font_hover_color", color("text"))


## Font colour from color(key); dark outline keeps light text readable under the lamp glow (16.6 contrast).
static func style_label(l: Label, key: String) -> void:
	l.add_theme_color_override("font_color", color(key))
	l.add_theme_color_override("font_outline_color", Color(color("badge"), 0.85))
	l.add_theme_constant_override("outline_size", 6)
