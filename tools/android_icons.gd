extends SceneTree
## Android launcher icons from icon.svg: godot --headless --path . -s res://tools/android_icons.gd
## Main icon 192 px as the iOS icons (opaque square). Adaptive icon 432 px: plain #1B1F26 background and a
## transparent foreground with the svg at 256 px in the middle, so the frame corners stay inside the 264 px safe circle.

const IosIcons := preload("res://tools/ios_icons.gd")
const DIR := "res://export/android/icons"
const MAIN := "res://export/android/icons/icon_192.png"
const FOREGROUND := "res://export/android/icons/adaptive_foreground_432.png"
const BACKGROUND := "res://export/android/icons/adaptive_background_432.png"
const MAIN_SIZE := 192
const ADAPTIVE_SIZE := 432
const ART_SIZE := 256


static func main_icon() -> Image:
	return IosIcons.render(MAIN_SIZE)


static func foreground() -> Image:
	var svg := FileAccess.get_file_as_string("res://icon.svg")
	var src := Image.new()
	src.load_svg_from_string(svg, ART_SIZE / 128.0)
	src.convert(Image.FORMAT_RGBA8)
	var img := Image.create(ADAPTIVE_SIZE, ADAPTIVE_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var at := (ADAPTIVE_SIZE - ART_SIZE) / 2
	img.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(at, at))
	return img


static func background() -> Image:
	var img := Image.create(ADAPTIVE_SIZE, ADAPTIVE_SIZE, false, Image.FORMAT_RGB8)
	img.fill(IosIcons.BG)
	return img


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var out := {MAIN: main_icon(), FOREGROUND: foreground(), BACKGROUND: background()}
	var rc := 0
	for path: String in out:
		var err: Error = (out[path] as Image).save_png(path)
		print("%s %s" % [path, "ok" if err == OK else "error %d" % err])
		if err != OK:
			rc = 1
	quit(rc)
