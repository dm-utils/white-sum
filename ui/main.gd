extends WhiteDayScreen
## White Sum screen: the kit day screen in practice mode with the tile board and the best route.
## Debug (screenshots, nothing saved): -- --shot=<png> --practice [--level=N] [--keys=RB1zLD1] [--lang=en] [--best]
## [--sel=<cell index>] [--safe=l,t,r,b] [--numbers] [--theme=<id>]

var best_btn: Button
var options_btn: Button
var count_row: SumCountRow


func _game_id() -> String:
	return SumGame.GAME_ID


func _game_title() -> String:
	return "WHITE SUM"


func _first_day() -> String:
	return WhiteDaily.today() # kit needs a value; no daily puzzle in phase 1


func _texts() -> Dictionary:
	return SumStrings.TEXT


func _practice_only() -> bool:
	return true


func _load_practice(index: int) -> Array:
	return SumGame.store().practice_set(index)


func _practice_count() -> int:
	return SumGame.store().practice_count()


func _load_day(_d: String) -> Array:
	return []


func _count_mode(_is_practice: bool) -> int:
	return WhiteAttempt.CountMode.FINAL_ONLY


func _new_attempt(puzzle: Dictionary, mode: int) -> WhiteAttempt:
	return WhiteAttempt.new(puzzle.board, mode)


func _make_view() -> Control:
	var v := SumBoardView.new()
	v.move_chosen.connect(_on_move)
	v.finished.connect(_on_view_finished)
	return v


func _use_safe_area() -> bool:
	return true


func _max_content_width() -> int:
	return 720


func _view_show(a: WhiteAttempt) -> void:
	view.show_attempt(a)


func _view_clear() -> void:
	view.clear()


func _view_update(a: WhiteAttempt) -> void:
	view.update_attempt(a)


func _extra_buttons() -> Array[Button]:
	best_btn = WhiteUi.button("", _show_best)
	refreshed.connect(func() -> void: best_btn.text = WhiteText.t("best_route"))
	count_row = SumCountRow.new(view)
	view.get_parent().add_child(count_row)
	view.get_parent().move_child(count_row, view.get_index())
	options_btn = WhiteUi.button("", _open_options)
	lang_btn.get_parent().add_child(options_btn)
	refreshed.connect(func() -> void: options_btn.text = WhiteText.t("options"))
	return [best_btn]


# --- art layer (kit design 16.2) ---------------------------------------------------------------------------------

## Backdrop behind everything but the kit background (kit hook, runs before the controls are built).
func _make_backdrop() -> Control:
	Art.init(_debug)
	return ArtBackdrop.new()


## Colours and button styles of the active theme.
func _style_screen() -> void:
	(backdrop as ArtBackdrop).refresh()
	Art.style_label(title, "text")
	Art.style_label(subtitle, "dim")
	Art.style_label(counter, "text")
	Art.style_label(par_label, "dim")
	Art.style_label(clock_label, "dim")
	Art.style_label(message, "dim")
	for b in [mode_btn, lang_btn, options_btn, undo_btn, restart_btn, share_btn, next_btn, best_btn]:
		Art.style_button(b)
	for b in tabs:
		Art.style_tab(b)
	view.mark_color = Art.color("accent")
	count_row.queue_redraw()


func _open_options() -> void:
	if _replaying:
		return
	var state := {"themes": Art.ids(), "theme": Art.theme, "numbers": Art.numbers}
	var p := WhiteOptionsPanel.open(self, state, Art.colors(), Art.theme_name)
	for b in [p.theme_btn, p.numbers_btn, p.close_btn]:
		Art.style_button(b)
	p.changed.connect(_on_option)


func _on_option(key: String, value: Variant) -> void:
	match key:
		"theme":
			Art.set_theme(str(value))
		"numbers":
			Art.set_numbers(bool(value))
		"motion":
			Art.set_motion(bool(value))
	restyle()


func _hint_text() -> String:
	return WhiteText.t("hint")


## Dead end notice (design 2.8), shown when the animation is done.
func _play_message(a: WhiteAttempt) -> String:
	if view.busy():
		return ""
	var b := a.rules as SumBoard
	if a.moves_made > 0 and b.is_dead_end(a.state):
		return WhiteText.t("dead_end")
	return ""


func _key_move(event: InputEventKey) -> Variant:
	return view.key_move(event)


func _on_view_finished() -> void:
	if not puzzles.is_empty() and not _replaying:
		_refresh()


func _on_debug_extra() -> void:
	if _debug.has("sel"):
		view.debug_select(int(_debug.sel))
	if _debug.has("best"):
		for m in puzzles[level].path:
			_on_move(m)


## Plays the stored solution from the start; the attempt itself is not changed.
func _show_best() -> void:
	if _replaying:
		return
	_replaying = true
	view.input_enabled = false
	var p: Dictionary = puzzles[level]
	view.show_state((p.board as SumBoard).start)
	await get_tree().create_timer(0.6).timeout
	for m in p.path:
		if not _replaying:
			break
		view.play_move(m)
		while view.busy() and _replaying:
			await get_tree().process_frame
		await get_tree().create_timer(0.35).timeout
	view.input_enabled = true
	if _replaying:
		_replaying = false
		view.show_state(attempts[level].state)
