extends RefCounted
## Persistent presentation preferences (volume, shake, flash reduction).

const DEFAULTS: Dictionary = {"volume": 0.8, "shake": 0.7, "reduce_flashes": false}
const SECTION := "presentation"


static func sanitize(input: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	out["volume"] = _clamp01(input.get("volume", DEFAULTS["volume"]), DEFAULTS["volume"])
	out["shake"] = _clamp01(input.get("shake", DEFAULTS["shake"]), DEFAULTS["shake"])
	var flashes = input.get("reduce_flashes", DEFAULTS["reduce_flashes"])
	out["reduce_flashes"] = flashes if typeof(flashes) == TYPE_BOOL else DEFAULTS["reduce_flashes"]
	return out


static func _clamp01(value, fallback: float) -> float:
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return fallback
	var f: float = float(value)
	if not is_finite(f):
		return fallback
	return clampf(f, 0.0, 1.0)


static func load_file(path: String) -> Dictionary:
	var result: Dictionary = {"ok": false, "values": DEFAULTS.duplicate(), "error": OK}
	var config := ConfigFile.new()
	var err: Error = config.load(path)
	if err != OK:
		result["error"] = err
		return result
	var raw: Dictionary = {}
	for key in DEFAULTS.keys():
		raw[key] = config.get_value(SECTION, key, DEFAULTS[key])
	result["values"] = sanitize(raw)
	result["ok"] = true
	return result


static func save_file(path: String, values: Dictionary) -> Error:
	var clean: Dictionary = sanitize(values)
	var config := ConfigFile.new()
	for key in clean.keys():
		config.set_value(SECTION, key, clean[key])
	return config.save(path)
