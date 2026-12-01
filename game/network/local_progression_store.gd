extends RefCounted
const Rules := preload("res://simulation/progression_rules.gd")
var path: String

func _init(save_path: String = "user://development-profile.json") -> void:
	path = save_path

func read_at(file_path: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(file_path)) != OK: return Rules.fail("corrupt_save")
	return Rules.migrate(parser.data)

func load_profile() -> Dictionary:
	if not FileAccess.file_exists(path):
		if FileAccess.file_exists(path+".bak"): return Rules.fail("backup_recovery_required")
		return {"ok":true,"profile":Rules.fresh("solo-development")}
	var result := read_at(path)
	if not result.ok and result.reason != "newer_schema" and FileAccess.file_exists(path+".bak"):
		if read_at(path+".bak").ok: return Rules.fail("backup_recovery_required")
	return result

func recover_backup() -> Dictionary:
	if FileAccess.file_exists(path):
		var current := read_at(path)
		if current.get("reason") == "newer_schema": return current
	if not FileAccess.file_exists(path+".bak"): return Rules.fail("no_backup")
	var result := read_at(path+".bak")
	if not result.ok: return result
	# Preserve the damaged primary for inspection; never silently overwrite it.
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path,path+".corrupt") != OK: return Rules.fail("recovery_write_failed")
	if save_profile(result.profile) != OK: return Rules.fail("recovery_write_failed")
	return result

func save_profile(p: Dictionary) -> Error:
	if not Rules.valid(p): return ERR_INVALID_DATA
	var f := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f == null: return FileAccess.get_open_error()
	if not f.store_string(JSON.stringify(p)):
		f.close()
		return ERR_FILE_CANT_WRITE
	f.close()
	if FileAccess.file_exists(path):
		var backup_error := DirAccess.rename_absolute(path,path+".bak")
		if backup_error != OK: return backup_error
	return DirAccess.rename_absolute(path+".tmp",path)

func transact(profile: Dictionary, op: String, type: String, payload: Dictionary) -> Dictionary:
	var result := Rules.apply(profile,op,type,payload)
	if not result.ok: return result
	if result.retry: return result
	if save_profile(result.profile) != OK: return Rules.fail("save_failed_retry_required")
	return result
