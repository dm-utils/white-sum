class_name ArtOptions
extends PanelContainer
## Options panel (kit design 16.5): theme (when more than one) and the numbers option, applied at once.
## open() puts it centred on a dimmer that blocks the board until closed.

signal changed()

var _buttons: Array[Button] = []
var _theme_btn: Button
var _numbers_btn: Button


## Dimmer with the panel on top, added to host; returns the panel.
static func open(host: Control) -> ArtOptions:
	var dim := ColorRect.new()
	dim.name = "ArtOptionsDimmer"
	dim.color = Color(0, 0, 0, 0.4)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var p := ArtOptions.new()
	center.add_child(p)
	host.add_child(dim)
	p._buttons[0].grab_focus()
	return p


func _init() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Art.color("bg_bottom")
	box.border_color = Art.color("frame")
	box.set_border_width_all(2)
	box.set_corner_radius_all(Art.BUTTON_RADIUS)
	box.set_content_margin_all(28)
	box.shadow_color = Art.color("shadow")
	box.shadow_size = 12
	add_theme_stylebox_override("panel", box)
	custom_minimum_size = Vector2(420, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", WhiteTheme.SPACING)
	add_child(col)
	var head := WhiteUi.label(WhiteText.t("options"), WhiteTheme.FONT_SUBTITLE, Art.color("text"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	if Art.ids().size() > 1:
		_theme_btn = WhiteUi.button("", _next_theme)
		_buttons.append(_theme_btn)
	_numbers_btn = WhiteUi.button("", _toggle_numbers)
	_buttons.append(_numbers_btn)
	_buttons.append(WhiteUi.button(WhiteText.t("close"), close))
	for b in _buttons:
		b.focus_mode = Control.FOCUS_ALL
		Art.style_button(b)
		col.add_child(b)
	_texts()


func _texts() -> void:
	if _theme_btn != null:
		_theme_btn.text = WhiteText.t("theme") % Art.theme_name(Art.theme)
	_numbers_btn.text = WhiteText.t("numbers_on") if Art.numbers else WhiteText.t("numbers_off")


func _next_theme() -> void:
	var ids := Art.ids()
	Art.set_theme(ids[(ids.find(Art.theme) + 1) % ids.size()])
	_texts()
	changed.emit()


func _toggle_numbers() -> void:
	Art.set_numbers(not Art.numbers)
	_texts()
	changed.emit()


func close() -> void:
	var dim := get_parent().get_parent()
	dim.get_parent().remove_child(dim)
	dim.queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Keys the focused button did not take never reach the board.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
