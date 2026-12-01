class_name SumCountRow
extends Control
## Count row above the board (design 10.1): ten pip places per run of the selected tile, filled up to its total,
## with "n/10" beside it. Upper lane the column run (amber, as its stones), lower lane the row run (jade).
## Empty places when nothing is selected. Replaces the total pills; never takes input.

const SLOTS := 10
const HEIGHT := 112.0
const PAD := 14.0
const GLYPH_W := 40.0
const TEXT_W := 96.0
const PIP := 0.52 ## pip diameter, part of the slot pitch (design 12 of 24)

var view: SumBoardView
var _shown := Vector2i(-1, -1)


func _init(board_view: SumBoardView = null) -> void:
	view = board_view
	name = "SumCountRow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(0, HEIGHT)


## Column and row totals of the selection, (-1, -1) when nothing is selected.
func totals() -> Vector2i:
	var m := view.selection_marks() if view != null else {}
	return Vector2i(-1, -1) if m.is_empty() else Vector2i(int(m.col_total), int(m.row_total))


func _process(_delta: float) -> void:
	var t := totals()
	if t != _shown:
		_shown = t
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(28)
	box.bg_color = Art.color("tray")
	box.border_color = Art.color("frame")
	box.set_border_width_all(1)
	draw_style_box(box, r)
	var t := totals()
	var lane_h := (size.y - PAD * 2.0) / 2.0
	_lane(Rect2(PAD, PAD, size.x - PAD * 2.0, lane_h), t.x, true)
	_lane(Rect2(PAD, PAD + lane_h, size.x - PAD * 2.0, lane_h), t.y, false)


func _lane(r: Rect2, total: int, column: bool) -> void:
	var cy := r.get_center().y
	var dim := Art.color("dim")
	# glyph: three small squares stacked (column) or side by side (row)
	var q := 9.0
	for k in 3:
		var off := Vector2(0, (k - 1) * (q + 2)) if column else Vector2((k - 1) * (q + 2), 0)
		var c := Vector2(r.position.x + GLYPH_W / 2.0, cy) + off
		draw_rect(Rect2(c - Vector2(q, q) / 2.0, Vector2(q, q)), dim)
	var x0 := r.position.x + GLYPH_W
	var pitch := (r.size.x - GLYPH_W - TEXT_W) / SLOTS
	var d := minf(pitch * PIP, r.size.y * 0.62)
	var pip := Art.tex("piece_pip_amber" if column else "piece_pip_jade")
	var ring := Art.color("accent") if column else Art.color("dim")
	for i in SLOTS:
		var c := Vector2(x0 + (i + 0.5) * pitch, cy)
		if i < total:
			draw_texture_rect(pip, Rect2(c - Vector2(d, d) / 2.0, Vector2(d, d)), false)
		else:
			_dashed_ring(c, d / 2.0, Color(ring, 0.8 if total >= 0 else 0.45))
	if total < 0:
		return
	var font := get_theme_default_font()
	var fs := WhiteTheme.FONT_INFO
	var txt := "%d/%d" % [total, SumBoard.TARGET]
	var s := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var at := Vector2(r.end.x - s.x, cy + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0)
	draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Art.color("text"))


func _dashed_ring(c: Vector2, radius: float, col: Color) -> void:
	var n := 10
	for k in n:
		var a := TAU * k / n
		draw_arc(c, radius, a, a + TAU / n * 0.5, 4, col, 2.0, true)
