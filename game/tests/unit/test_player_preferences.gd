extends "res://tests/test_case.gd"
const Store := preload("res://client/settings/preferences_store.gd")

func test_preferences_validate_and_clamp_untrusted_values() -> void:
	var values: Dictionary=Store.sanitize({"volume":2.5,"shake":-2,"reduce_flashes":true,"unknown":"discard"})
	check_eq(values.volume,1.0,"Volume clamps to maximum")
	check_eq(values.shake,0.0,"Shake can be completely disabled")
	check_eq(values.reduce_flashes,true,"Reduced flashes remains a boolean")
	check_eq(values.size(),3,"Unknown preferences do not enter stored values")
	var malformed: Dictionary=Store.sanitize({"volume":"loud","shake":NAN,"reduce_flashes":"yes"})
	check_eq(malformed,Store.DEFAULTS,"Bad types and non-finite values use safe defaults")

func test_preferences_round_trip_without_touching_progression() -> void:
	var path := "user://test-presentation-preferences.cfg"
	var error: int=Store.save_file(path,{"volume":.25,"shake":.4,"reduce_flashes":true})
	check_eq(error,OK,"Settings write succeeds")
	var loaded: Dictionary=Store.load_file(path)
	check(loaded.ok,"Stored preferences reload")
	check_eq(loaded.values,{"volume":.25,"shake":.4,"reduce_flashes":true},"Preferences survive relaunch-style load")
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_missing_and_corrupt_preferences_fall_back_without_rewriting() -> void:
	var path := "user://test-presentation-preferences-bad.cfg"
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var missing: Dictionary=Store.load_file(path)
	check_eq(missing.values,Store.DEFAULTS,"Fresh install gets defaults")
	check(not FileAccess.file_exists(path),"Reading never creates a settings file")
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string("[broken\nnot valid config")
	file.close()
	# ConfigFile reports a parser diagnostic for this intentionally malformed fixture.
	var previous_logging := Engine.print_error_messages
	Engine.print_error_messages=false
	var corrupt: Dictionary=Store.load_file(path)
	Engine.print_error_messages=previous_logging
	check(not corrupt.ok,"Corruption is reported")
	check_eq(corrupt.values,Store.DEFAULTS,"Corruption still gives playable defaults")
	check_eq(FileAccess.get_file_as_string(path),"[broken\nnot valid config","Reading never overwrites a corrupt file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
