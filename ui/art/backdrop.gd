class_name ArtBackdrop
extends Control
## Walnut table under a reading lamp (design Ivoor en jade): gradient, wood grain and lamp glow, all in code.
## Never takes input.

## Grain curves in design units (360 x 720 phone): start, then cubic control points and end per segment.
const GRAIN := [
	[Vector2(-10, 60), Vector2(80, 40), Vector2(200, 90), Vector2(380, 55)],
	[Vector2(-10, 130), Vector2(90, 150), Vector2(240, 105), Vector2(380, 135)],
	[Vector2(-10, 215), Vector2(120, 190), Vector2(220, 240), Vector2(380, 205)],
	[Vector2(-10, 300), Vector2(100, 320), Vector2(260, 280), Vector2(380, 310)],
	[Vector2(-10, 390), Vector2(90, 370), Vector2(230, 410), Vector2(380, 380)],
	[Vector2(-10, 470), Vector2(140, 490), Vector2(250, 450), Vector2(380, 480)],
	[Vector2(-10, 560), Vector2(100, 540), Vector2(240, 585), Vector2(380, 555)],
	[Vector2(-10, 650), Vector2(120, 670), Vector2(260, 630), Vector2(380, 660)],
]
const KNOT := [Vector2(120, 250), Vector2(150, 238), Vector2(190, 240), Vector2(205, 255),
	Vector2(185, 268), Vector2(145, 268), Vector2(120, 250)]
const DESIGN := Vector2(360, 720)

var _lamp := GradientTexture2D.new()
var _lines: Array[PackedVector2Array] = []
var _knot := PackedVector2Array()


func _init() -> void:
	name = "ArtBackdrop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for g in GRAIN:
		_lines.append(_bezier(g))
	_knot = _bezier(KNOT)
	_lamp.fill = GradientTexture2D.FILL_RADIAL
	_lamp.fill_from = Vector2(0.5, 0.1)
	_lamp.fill_to = Vector2(1.4, 0.1)
	_lamp.width = 256
	_lamp.height = 256
	resized.connect(queue_redraw)
	refresh()


## Rebuilds colours of the active theme.
func refresh() -> void:
	var g := Gradient.new()
	var lamp := Art.color("lamp")
	g.set_color(0, lamp)
	g.set_color(1, Color(lamp, 0.0))
	_lamp.gradient = g
	queue_redraw()


static func _bezier(pts: Array) -> PackedVector2Array:
	var c := Curve2D.new()
	c.add_point(pts[0])
	for i in range(1, pts.size(), 3):
		c.set_point_out(c.point_count - 1, pts[i] - pts[i - 1])
		c.add_point(pts[i + 2], pts[i + 1] - pts[i + 2])
	return c.tessellate(4, 3.0)


func _draw() -> void:
	var s := size
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
			PackedColorArray([Art.color("bg_top"), Art.color("bg_top"), Art.color("bg_bottom"), Art.color("bg_bottom")]))
	# grain stretched to the screen, line width in design units
	var col := Art.color("grain")
	draw_set_transform(Vector2.ZERO, 0.0, s / DESIGN)
	for line in _lines:
		draw_polyline(line, col, 1.2, true)
	draw_polyline(_knot, Color(col, col.a * 0.7), 1.2, true)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(_lamp, Rect2(Vector2.ZERO, s), false)
