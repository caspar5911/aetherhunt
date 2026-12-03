extends Node
## Local presentation preferences. Never stored in progression or sent as gameplay authority.
signal changed(values: Dictionary)
const Store := preload("res://client/settings/preferences_store.gd")
var settings_path := ""
var values: Dictionary=Store.DEFAULTS.duplicate()
var last_error: Error=OK
var load_error: Error=OK
var _dirty := false

func _ready() -> void:
	if settings_path.is_empty():settings_path=OS.get_environment("AETHERHUNT_PREFERENCES_PATH")
	if settings_path.is_empty():settings_path="user://presentation-preferences.cfg"
	var loaded: Dictionary=Store.load_file(settings_path)
	values=loaded.values
	load_error=loaded.error if FileAccess.file_exists(settings_path) else OK
	last_error=load_error
	_apply_audio()

func set_option(key: String, value: Variant, persist: bool=true) -> Error:
	if not Store.DEFAULTS.has(key):return ERR_INVALID_PARAMETER
	return update_values({key:value},persist)

func update_values(incoming: Dictionary, persist: bool=true) -> Error:
	var candidate := values.duplicate()
	for key in Store.DEFAULTS:
		if incoming.has(key):candidate[key]=incoming[key]
	values=Store.sanitize(candidate)
	_apply_audio()
	_dirty=true
	changed.emit(values.duplicate())
	return flush() if persist else OK

func has_unsaved_changes() -> bool:
	return _dirty

func flush() -> Error:
	if not _dirty:return OK
	last_error=Store.save_file(settings_path,values)
	if last_error==OK:
		_dirty=false
		load_error=OK
	return last_error

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED and not settings_path.is_empty():flush()

func _exit_tree() -> void:
	if not settings_path.is_empty():flush()

func _apply_audio() -> void:
	var bank := get_node_or_null("/root/SoundBank")
	if bank!=null:bank.set_volume(float(values.volume))
