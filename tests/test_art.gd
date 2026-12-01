extends RefCounted
## Art layer (kit design 16.9): assets per theme, SVG cleaning rules, icon, colour keys, settings file, init,
## pip patterns, count row and the screen's layer order.

const BANNED := ["<filter", "filter=", "<use", "href=", "<text", "<style", "class=", "<image"]
const TEST_FILE := "user://white_sum_test_settings.json"

var _check: Callable
var _node: Node


func run(check: Callable, node: Node) -> void:
	_check = check
	_node = node
	_assets()
	_svg_rules()
	_colours()
	_settings()
	_init_args()
	_pips()
	await _screen()
	Art.init({"shot": "1"})


func _assets() -> void:
	for id in Art.ids():
		var ok := true
		for name: String in Art.THEMES[id].assets:
			var path := "res://art/%s/%s.svg" % [id, name]
			if not ResourceLoader.exists(path):
				path = "res://art/shared/%s.svg" % name
			var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
			var fits := t != null and t.get_width() > 0 and t.get_height() > 0
			fits = fits and t.get_width() <= 2048 and t.get_height() <= 2048
			if not fits:
				print("art asset missing or too large: %s/%s" % [id, name])
			ok = ok and fits
		_check.call(ok, "theme %s: every asset loads as a texture of 1 to 2048 px" % id)


func _svg_files(dir: String, out: PackedStringArray) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".svg"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		_svg_files(dir.path_join(sub), out)


func _svg_rules() -> void:
	var files := PackedStringArray(["res://icon.svg"])
	_svg_files("res://art", files)
	var bad := 0
	for f in files:
		var text := FileAccess.get_file_as_string(f)
		for b in BANNED:
			if text.contains(b):
				print("%s contains %s" % [f, b])
				bad += 1
	_check.call(files.size() > 1 and bad == 0, "no art SVG or icon.svg uses filters, use, href, text, style, class or image")
	var icon := FileAccess.get_file_as_string("res://icon.svg")
	_check.call(icon.contains('viewBox="0 0 128 128"'), "icon.svg has a 128 x 128 viewBox")


func _colours() -> void:
	var first: Dictionary = Art.THEMES[Art.ids()[0]].colors
	var ok := true
	for id in Art.ids():
		for k in first:
			ok = ok and Art.THEMES[id].colors.has(k)
	_check.call(ok, "every theme has every colour key of the default theme")


func _settings() -> void:
	var ids := Art.ids()
	var d := WhiteSettings.defaults(ids)
	var all_default := true
	for bad: Variant in [null, "x", [], {"theme": 3}, {"theme": "nope"}, {"numbers": "yes"}, {"motion": "x"}]:
		var s := WhiteSettings.sanitize(bad, ids)
		all_default = all_default and s.theme == d.theme and s.numbers == false and s.motion == true
	_check.call(all_default and d.theme == ids[0], "settings: missing or damaged values give the defaults")
	var last := ids[ids.size() - 1]
	var kept := WhiteSettings.sanitize({"theme": last, "numbers": true, "k": 1}, ids)
	_check.call(kept.theme == last and kept.numbers == true and kept.k == 1, "settings: valid values and unknown keys are kept")
	var wrote := WhiteSettings.write({"theme": last, "numbers": true, "k": 1}, ids, TEST_FILE)
	var back := WhiteSettings.read(ids, TEST_FILE)
	_check.call(wrote and back.theme == last and back.numbers == true and int(back.k) == 1, "settings: write and read round-trip")
	var f := FileAccess.open(TEST_FILE, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	_check.call(WhiteSettings.read(ids, TEST_FILE).theme == d.theme, "settings: a damaged file reads as the defaults")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE))
	_check.call(WhiteSettings.read(ids, TEST_FILE).numbers == false, "settings: a missing file reads as the defaults")


func _init_args() -> void:
	var last := Art.ids()[Art.ids().size() - 1]
	Art.init({"theme": last, "shot": "x"})
	_check.call(Art.theme == last and Art.still and not Art.numbers, "init: --theme selects a theme under --shot")
	Art.init({"theme": "nope", "shot": "x", "numbers": "1", "no-motion": "1"})
	_check.call(not Art.motion, "init: --no-motion turns motion off")
	_check.call(Art.theme == Art.ids()[0] and Art.numbers, "init: an unknown theme gives the default; --numbers turns numbers on")
	_check.call(Art.color("no_such_key") == Color.MAGENTA, "colour: a missing key is magenta")
	_check.call(Art.tex("piece_stone") != null and Art.theme_name(Art.ids()[0]) != "", "texture and theme name of the default")


func _pips() -> void:
	var ok := true
	for v in range(1, 10):
		var spots := SumBoardView.pip_spots(v)
		var seen := {}
		for p in spots:
			seen[p] = true
			ok = ok and p.x > 0.0 and p.x < 1.0 and p.y > 0.0 and p.y < 1.0
		ok = ok and spots.size() == v and seen.size() == v
	_check.call(ok, "pips: value n has n distinct spots inside the stone, 1 to 9")
	_check.call(SumBoardView.pip_spots(1) == [Vector2(0.5, 0.5)], "pips: one pip in the centre")


func _screen() -> void:
	Art.init({"shot": "1"})
	var scene: PackedScene = load("res://ui/main.tscn")
	var m: WhiteDayScreen = scene.instantiate()
	_node.add_child(m)
	await _node.get_tree().process_frame
	Art.still = true # never write the real settings file from a test
	var bd: Node = m.get("backdrop")
	_check.call(bd is ArtBackdrop and bd.get_index() < m.margin.get_index() and bd.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"screen: the backdrop is behind the board and takes no input")
	var row: SumCountRow = m.get("count_row")
	_check.call(row != null and row.get_index() == m.view.get_index() - 1 and row.totals() == Vector2i(-1, -1),
			"screen: the count row is right above the board, empty without a selection")
	var v: SumBoardView = m.view
	var sel := -1
	var st := v.shown()
	for i in st.size():
		if st[i] != 0:
			sel = i
			break
	v.debug_select(sel)
	var marks := v.selection_marks()
	_check.call(row.totals() == Vector2i(marks.col_total, marks.row_total), "screen: the count row shows the column and row totals")
	var opts_btn: Button = m.get("options_btn")
	_check.call(opts_btn != null and opts_btn.get_parent() == m.lang_btn.get_parent(), "screen: Options sits next to the language button")
	var was := Art.numbers
	m.call("_open_options")
	var p: WhiteOptionsPanel = null
	for c in m.get_children():
		if c is WhiteOptionsPanel:
			p = c
	var dim: ColorRect = p.dimmer if p != null else null
	_check.call(dim != null and dim.mouse_filter == Control.MOUSE_FILTER_STOP, "options: a dimmer blocks the board")
	if p != null:
		p.numbers_btn.pressed.emit()
		var want: String = WhiteText.t("numbers_on") if Art.numbers else WhiteText.t("numbers_off")
		_check.call(Art.numbers != was and p.numbers_btn.text == want, "options: Numbers toggles at once")
		_check.call(not p.motion_btn.visible, "options: no Motion row, White Sum has no ambient animation")
		p.close()
	await _node.get_tree().process_frame
	_check.call(not is_instance_valid(dim), "options: Close removes panel and dimmer")
	m.queue_free()
	await _node.get_tree().process_frame
