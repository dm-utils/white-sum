extends RefCounted
## Android export preset and launcher icons (Google Play route of ios-release, design-android 4).

const AndroidIcons := preload("res://tools/android_icons.gd")
const BG := Color("#1B1F26")
const ICON_DIR := "res://export/android/icons/"
const PACKAGE := "nl.steefbeest.whitesum"
# no network api in the game, so the preset asks for no INTERNET permission
const NET_API := ["HTTPRequest", "HTTPClient", "WebSocketPeer", "StreamPeerTCP", "TCPServer", "PacketPeerUDP",
		"UDPServer", "ENetConnection", "WebRTCPeerConnection"]
const CODE_DIRS := ["res://sim", "res://ui", "res://addons/white_kit"]

var _check: Callable


func run(check: Callable, _node: Node) -> void:
	_check = check
	var cfg := ConfigFile.new()
	_check.call(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg loads for the Android tests")
	_preset_tests(cfg)
	_icon_tests()
	_check.call(ProjectSettings.get_setting("display/window/handheld/orientation") == 1,
			"handheld orientation is portrait (the Android activity follows it)")
	var hits := _net_hits()
	if not hits.is_empty():
		print("network api in game code: ", hits)
	_check.call(hits.is_empty(), "game code uses no network api, so the Android preset needs no INTERNET permission")


func _section(cfg: ConfigFile, platform: String) -> Array[String]:
	var out: Array[String] = []
	for s in cfg.get_sections():
		if s.begins_with("preset.") and not s.ends_with(".options") and cfg.get_value(s, "platform", "") == platform:
			out.append(s)
	return out


func _preset_tests(cfg: ConfigFile) -> void:
	var android := _section(cfg, "Android")
	_check.call(android.size() == 1, "exactly one Android preset")
	if android.size() != 1:
		return
	var p := android[0]
	var o := p + ".options"
	var ios := _section(cfg, "iOS")
	_check.call(cfg.get_value(p, "name") == "Android", "Android preset is named Android (ANDROID_PRESET in ios-release)")
	_check.call(cfg.get_value(p, "export_path") == "build/android/white-sum.aab",
			"Android export path is build/android/white-sum.aab (kit design 16.2)")
	_check.call(cfg.get_value(p, "runnable") == true, "Android preset is runnable")
	_check.call(cfg.get_value(o, "package/name") == "White Sum", "Android launcher label is White Sum")
	_check.call(ios.size() == 1 and cfg.get_value(p, "include_filter") == cfg.get_value(ios[0], "include_filter")
			and cfg.get_value(p, "exclude_filter") == cfg.get_value(ios[0], "exclude_filter")
			and cfg.get_value(p, "export_filter") == cfg.get_value(ios[0], "export_filter"),
			"Android filters equal the iOS ones")
	_check.call(cfg.get_value(p, "encrypt_pck") == false, "Android pck is not encrypted")
	_check.call(cfg.get_value(o, "gradle_build/use_gradle_build") == true, "Android uses the gradle build")
	_check.call(cfg.get_value(o, "gradle_build/export_format") == 1, "Android exports an AAB")
	_check.call(cfg.get_value(o, "gradle_build/target_sdk") == "36", "Android target SDK is 36")
	_check.call(cfg.get_value(o, "package/unique_name") == PACKAGE, "Android package is nl.steefbeest.whitesum")
	_check.call(cfg.get_value(o, "package/signed") == false, "Android export is unsigned (signed by the release tools)")
	_check.call(cfg.get_value(o, "architectures/arm64-v8a") == true and cfg.get_value(o, "architectures/armeabi-v7a") == true
			and cfg.get_value(o, "architectures/x86", false) == false and cfg.get_value(o, "architectures/x86_64", false) == false,
			"Android architectures are arm64 and armv7 only")
	_check.call(cfg.get_value(o, "version/code") == 1, "Android version code stays 1 in git")
	_check.call(cfg.get_value(o, "version/name") == "", "no hand-written Android version name in git")
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	_check.call(not text.contains("com.st33f.") and not text.contains('.debug"'),
			"no com.st33f package and no committed debug package in the presets")
	var keys_empty := true
	for key in ["keystore/debug", "keystore/debug_user", "keystore/debug_password", "keystore/release",
			"keystore/release_user", "keystore/release_password"]:
		keys_empty = keys_empty and str(cfg.get_value(o, key, "")) == ""
	_check.call(keys_empty, "no keystore path, user or password in the Android preset")
	var perms: Array[String] = []
	for key in cfg.get_section_keys(o):
		if key.begins_with("permissions/") and key != "permissions/custom_permissions" and cfg.get_value(o, key) == true:
			perms.append(key)
	var custom: PackedStringArray = cfg.get_value(o, "permissions/custom_permissions", PackedStringArray())
	_check.call(perms.is_empty() and custom.is_empty(), "Android preset requests no permissions")
	var icons_ok := true
	for key in ["launcher_icons/main_192x192", "launcher_icons/adaptive_foreground_432x432",
			"launcher_icons/adaptive_background_432x432"]:
		var path := str(cfg.get_value(o, key, ""))
		icons_ok = icons_ok and path.begins_with(ICON_DIR) and FileAccess.file_exists(path)
	_check.call(icons_ok, "main and adaptive launcher icons point to existing files below export/android/icons")


func _icon_tests() -> void:
	var main := Image.load_from_file(AndroidIcons.MAIN)
	_check.call(main != null and main.get_width() == 192 and main.get_height() == 192
			and main.detect_alpha() == Image.ALPHA_NONE and _near(main.get_pixel(0, 0), BG),
			"Android main icon is an opaque 192 px square with #1B1F26 corners")
	var bg := Image.load_from_file(AndroidIcons.BACKGROUND)
	_check.call(bg != null and bg.get_width() == 432 and bg.get_height() == 432 and bg.detect_alpha() == Image.ALPHA_NONE
			and _near(bg.get_pixel(0, 0), BG) and _near(bg.get_pixel(216, 216), BG),
			"Android adaptive background is an opaque 432 px #1B1F26 square")
	var fg := Image.load_from_file(AndroidIcons.FOREGROUND)
	_check.call(fg != null and fg.get_width() == 432 and fg.get_height() == 432 and fg.get_pixel(0, 0).a == 0.0
			and fg.get_pixel(431, 431).a == 0.0 and fg.get_pixel(216, 216).a == 1.0,
			"Android adaptive foreground is 432 px, transparent outside the safe zone, opaque in the middle")
	_check.call(main != null and main.get_data() == AndroidIcons.main_icon().get_data()
			and bg != null and bg.get_data() == AndroidIcons.background().get_data()
			and fg != null and fg.get_data() == AndroidIcons.foreground().get_data(),
			"Android icons are up to date with icon.svg")


func _net_hits() -> Array[String]:
	var hits: Array[String] = []
	for dir in CODE_DIRS:
		_scan(dir, hits)
	return hits


func _scan(dir: String, hits: Array[String]) -> void:
	for sub in DirAccess.get_directories_at(dir):
		if sub in ["tests", "tools"] or sub.begins_with("."):
			continue
		_scan(dir.path_join(sub), hits)
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string(dir.path_join(f))
		for api in NET_API:
			if text.contains(api):
				hits.append("%s: %s" % [dir.path_join(f), api])


func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) <= 1.5 / 255.0 and absf(a.g - b.g) <= 1.5 / 255.0 and absf(a.b - b.b) <= 1.5 / 255.0
