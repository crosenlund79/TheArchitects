class_name GameSettings
extends RefCounted
## M001: player settings in user://settings.cfg (static, no Autoload):
## volumes, graphics quality, fullscreen, FPS display. apply() pushes them
## to the audio buses and the window; quality is read by the game scene.

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"master": 0.9, "ambient": 0.9, "effects": 0.9, "quality": "high", "fullscreen": false, "show_fps": false,
	"visual_style": "experimental",
}
## quality -> what it changes (never anything that decides what can be seen in play)
const QUALITY := {
	"low": {"scale": 0.75, "msaa": Viewport.MSAA_DISABLED, "practical_shadows": false, "ssao": false, "glow": false, "grass": false},
	"medium": {"scale": 1.0, "msaa": Viewport.MSAA_DISABLED, "practical_shadows": true, "ssao": false, "glow": true, "grass": true},
	"high": {"scale": 1.0, "msaa": Viewport.MSAA_2X, "practical_shadows": true, "ssao": true, "glow": true, "grass": true},
}

static var _values := {}
static var _loaded := false


static func load_settings() -> void:
	_values = DEFAULTS.duplicate()
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for k in DEFAULTS:
			_values[k] = cf.get_value("settings", k, DEFAULTS[k])
	_loaded = true


static func get_value(k: String) -> Variant:
	if not _loaded:
		load_settings()
	return _values.get(k, DEFAULTS.get(k))


static func set_value(k: String, v: Variant) -> void:
	if not _loaded:
		load_settings()
	_values[k] = v
	var cf := ConfigFile.new()
	for key in _values:
		cf.set_value("settings", key, _values[key])
	cf.save(PATH)
	apply()


static func quality() -> Dictionary:
	var q := str(get_value("quality"))
	return QUALITY.get(q, QUALITY["high"])


static func apply() -> void:
	for pair in [["Master", "master"], ["Ambient", "ambient"], ["SFX", "effects"], ["Music", "ambient"]]:
		var bi := AudioServer.get_bus_index(pair[0])
		if bi >= 0:
			AudioServer.set_bus_volume_db(bi, linear_to_db(maxf(float(get_value(pair[1])), 0.0001)))
	var fs := bool(get_value("fullscreen"))
	var mode := DisplayServer.window_get_mode()
	if fs and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fs and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
