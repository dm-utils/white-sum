class_name SumBoardView
extends WhiteTileView
## Draws the board and animates moves (design 10). Mechanics, input and animation come from WhiteTileView;
## this class holds the look (ivory stones with jade pips on a sunken tray, design 10.1 and 17), the run marks of
## the selected tile and the mapping of SumBoard.step_traced to view steps.

const SWAP_TIME := 0.12
const SLIDE_TIME := 0.10
const FALL_SPEED := 16.0 ## cells per second
const BAND_GROW := 0.04 ## band beyond the end tiles, in cells
const TOTAL_W := 0.74 ## total pill of run_marks anchors, in cells
const TOTAL_H := 0.44
const TRAY_GROW := 0.12 ## tray beyond the grid, in cells (inside the fit margin)
const TRAY_RADIUS := 0.25
const PIP := 0.222 ## pip diameter, part of the top face width (design 12 of 54)
const SPOT := [0.278, 0.5, 0.722] ## pip rows and columns, part of the top face (design 15, 27, 39 of 54)
const PIPS := { ## value -> pip spots as [column, row] indices into SPOT
	1: [Vector2i(1, 1)],
	2: [Vector2i(0, 0), Vector2i(2, 2)],
	3: [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2)],
	4: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)],
	5: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2), Vector2i(1, 1)],
	6: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(2, 2)],
	7: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(2, 2), Vector2i(1, 1)],
	8: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2),
		Vector2i(2, 2)],
	9: [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2),
		Vector2i(1, 2), Vector2i(2, 2)],
}

var board: SumBoard
var _lay := {} ## layout of the current draw, origin with nudge
var _chosen := {} ## cells of the selected column run, drawn with amber pips


func _init() -> void:
	board_color = Color.TRANSPARENT
	grid_color = Color.TRANSPARENT
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mark_color = Art.color("accent")
	mark_px = 5.0


# --- steps -------------------------------------------------------------------------------------------------------

## View steps for the steps of SumBoard.step_traced.
static func to_view_steps(traced: Array) -> Array:
	var out: Array = []
	for s in traced:
		match str(s.kind):
			"swap":
				out.append({"kind": "move", "moves": [[s.a, s.b], [s.b, s.a]], "time": SWAP_TIME, "ease": true})
			"slide":
				out.append({"kind": "move", "moves": [[s.from, s.to]], "time": SLIDE_TIME, "ease": true})
			"fall":
				out.append({"kind": "move", "moves": s.moves, "speed": FALL_SPEED})
			"vanish":
				out.append({"kind": "vanish", "cells": s.cells})
	return out


# --- run totals of the selected tile (design 10.1) --------------------------------------------------------------

## The row run and the column run through a cell with their totals, and where to put the total of each: the anchor is
## the centre of the pill in cell units (y up), in the empty cell beyond the run end, or on the seam of the end tile
## when the run touches the board edge. Empty dictionary for an empty cell.
static func run_marks(b: SumBoard, state: PackedByteArray, cell: int) -> Dictionary:
	var row := b.row_run_of(state, cell)
	var col := b.col_run_of(state, cell)
	if row.is_empty():
		return {}
	var first := row[0]
	var last := row[row.size() - 1]
	var y := first / b.w
	var row_anchor := Vector2(last % b.w + 1.0, y)
	if last % b.w + 1 >= b.w:
		row_anchor = Vector2(first % b.w - 1.0, y) if first % b.w > 0 else Vector2(last % b.w + 0.5, y)
	var top := col[col.size() - 1]
	var col_anchor := Vector2(top % b.w, top / b.w + 1.0)
	if top / b.w + 1 >= b.h:
		col_anchor = Vector2(top % b.w, top / b.w + 0.5)
	return {
		"row": row, "col": col,
		"row_total": b.run_total(state, row), "col_total": b.run_total(state, col),
		"row_anchor": row_anchor, "col_anchor": col_anchor,
	}


## Run marks of the selected tile (tap-tap selection or keyboard grab); empty when nothing is selected or while
## an animation runs.
func selection_marks() -> Dictionary:
	var sel := selected()
	if sel < 0 or busy() or board == null:
		return {}
	return run_marks(board, shown(), sel)


# --- state -------------------------------------------------------------------------------------------------------

## Shows the attempt's state at once (no animation).
func show_attempt(a: WhiteAttempt) -> void:
	board = a.rules as SumBoard
	show_cells(board.w, board.h, a.state)


func clear() -> void:
	board = null
	super.clear()


## After a move: animates it; after undo or restart: shows the state at once.
func update_attempt(a: WhiteAttempt) -> void:
	var rec := a.record
	var is_move := rec.length() >= 3 and rec.right(1).is_valid_int() and not a.history.is_empty()
	var code: Variant = board.decode_move(rec.right(3)) if is_move else null
	finish_animation()
	if code == null:
		show_values(a.state)
		return
	var before: PackedByteArray = a.history.back()
	if before != shown():
		show_values(before)
	play_move(code)


## Animates a canonical move from the shown state (also used by Best route).
func play_move(code: int) -> void:
	finish_animation()
	animate(to_view_steps(board.step_traced(shown(), code).steps))


func show_state(s: PackedByteArray) -> void:
	finish_animation()
	show_values(s)


func state() -> PackedByteArray:
	return shown()


# --- hooks -------------------------------------------------------------------------------------------------------

func _resolve_cell_move(cell: int, dir: int) -> int:
	return board.canonical(shown(), cell * 4 + dir)


## Tray (board surface and rim) first, then the kit draws tiles, bands and marks.
func _draw() -> void:
	_chosen.clear()
	if has_board():
		var lay := layout(size, grid_w, grid_h, fit)
		_lay = {"cell": lay.cell, "origin": lay.origin + _nudge_offset()}
		_draw_tray(_lay.origin, lay.cell)
		var marks := selection_marks()
		if not marks.is_empty():
			for c in marks.col:
				_chosen[c] = true
	super()


func _draw_tray(o: Vector2, cell: float) -> void:
	var r := Rect2(o, Vector2(grid_w, grid_h) * cell).grow(cell * TRAY_GROW)
	_box.set_corner_radius_all(int(cell * TRAY_RADIUS))
	_box.bg_color = Art.color("board")
	draw_style_box(_box, r)
	_box.draw_center = false
	_box.border_color = Art.color("frame")
	_box.set_border_width_all(2)
	draw_style_box(_box, r)
	_box.draw_center = true
	_box.set_border_width_all(0)


func _cell_of(rect: Rect2) -> int:
	return cell_at(rect.get_center(), _lay, grid_w, grid_h) if not _lay.is_empty() else -1


func _lifted(rect: Rect2) -> bool:
	return not busy() and selected() >= 0 and _cell_of(rect) == selected()


## Top face of a stone drawn in rect (design 16.4): moved up when lifted, side face below it.
func _top_face(rect: Rect2, lifted: bool) -> Rect2:
	var r := rect
	if lifted:
		r.position.y -= Art.LIFT * cell_px
	return Rect2(r.position, r.size - Vector2(0, Art.SIDE * cell_px))


## Shadow, side face and the ivory top of a stone.
func _draw_tile_body(rect: Rect2, _value: int, alpha: float) -> void:
	var top := Art.draw_depth(self, rect, cell_px * tile_radius, cell_px, _lifted(rect), alpha)
	draw_texture_rect(Art.tex("piece_stone"), top, false, Color(1, 1, 1, alpha))


## Pips in the dice pattern of the value: jade, amber in the chosen column; the numeral badge with the option.
func _draw_tile_face(rect: Rect2, value: int, alpha: float, _scale_f: float) -> void:
	var top := _top_face(rect, _lifted(rect))
	var pip := Art.tex("piece_pip_amber" if _chosen.has(_cell_of(rect)) else "piece_pip_jade")
	var d := top.size.x * PIP
	for p: Vector2 in pip_spots(value):
		var c := top.position + p * top.size
		draw_texture_rect(pip, Rect2(c - Vector2(d, d) / 2.0, Vector2(d, d)), false, Color(1, 1, 1, alpha))
	if Art.numbers:
		Art.draw_badge(self, top, value, cell_px)


## Pip centres as fractions of the top face; dice patterns, larger values in rows of three.
static func pip_spots(value: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p in PIPS.get(value, []):
		out.append(Vector2(SPOT[p.x], SPOT[p.y]))
	return out


## Bands over the runs through the selected tile; their totals are in the count row (SumCountRow).
func _draw_links(_tiles: Array) -> void:
	var marks := selection_marks()
	if marks.is_empty():
		return
	var lay := layout(size, grid_w, grid_h, fit)
	var o: Vector2 = lay.origin + _nudge_offset()
	for key in ["row", "col"]:
		var cells: PackedInt32Array = marks[key]
		var r := _cell_rect(cells[0], o, cell_px).merge(_cell_rect(cells[cells.size() - 1], o, cell_px))
		_box.bg_color = Art.color("band")
		_box.set_corner_radius_all(int(cell_px * tile_radius))
		draw_style_box(_box, r.grow(cell_px * BAND_GROW))
