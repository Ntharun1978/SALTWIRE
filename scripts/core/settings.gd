extends Node
## Preferences, saved apart from the game slots. Options live in data/settings.json.

var path: String = "user://settings.cfg"
var _values: Dictionary = {}
var _defaults: Dictionary = {}


func _ready() -> void:
	for entry: Dictionary in Data.file("settings"):
		_defaults[entry["id"]] = entry["default"]
	load_file()


func load_file() -> void:
	_values.clear()
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for key: String in cfg.get_section_keys("prefs") if cfg.has_section("prefs") else PackedStringArray():
		if _defaults.has(key) and typeof(cfg.get_value("prefs", key)) == typeof(_defaults[key]):
			_values[key] = cfg.get_value("prefs", key)


func is_first_launch() -> bool:
	return not get_value("setup_done")


func get_value(key: String) -> Variant:
	if not _defaults.has(key):
		push_error("Unknown setting " + key)
		return null
	return _values.get(key, _defaults[key])


func set_value(key: String, value: Variant) -> void:
	if not _defaults.has(key):
		push_error("Unknown setting " + key)
		return
	_values[key] = value
	_save()
	Events.settings_changed.emit(key)


func reset(keys: Array = []) -> void:
	for key: String in keys if not keys.is_empty() else _defaults.keys():
		_values.erase(key)
		Events.settings_changed.emit(key)
	_save()


func _save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	for key: String in _values:
		cfg.set_value("prefs", key, _values[key])
	var tmp: String = path + ".tmp"
	if cfg.save(tmp) == OK:
		DirAccess.rename_absolute(tmp, path)
