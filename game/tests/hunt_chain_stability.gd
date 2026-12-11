extends SceneTree
## Successful navigation is one transition even if multiple buttons fire before deferred scene removal.
const Local := preload("res://network/local_progression_store.gd")
var failed := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL " + label)


func _initialize() -> void:
	run.call_deferred()


func frames(count: int = 3) -> void:
	for i in count:
		await process_frame


func scenes(script_path: String) -> Array:
	return root.get_children().filter(func(node): return node.get_script() == load(script_path))


func victory(hunt: Node) -> void:
	hunt.controller.set_physics_process(false)
	hunt.hunter.set_physics_process(false)
	hunt.hunter.global_position = Vector3(2, 0.2, 22)
	var sim: RefCounted = hunt.controller.sim
	sim.monster.pos = Vector2(2, 19.8)
	sim.monster.paused = true
	sim.monster.hp = 1.0
	for tick in 180:
		for event in sim.step({1: {pos = Vector2(2, 22), facing = Vector2.UP,
				actions = [&"attack"] if tick == 0 else [], attack_held = true, guard = false}}):
			hunt._on_sim_event(event)
		if sim.result != &"":
			break
	check(sim.result == &"won", "navigation fixture wins through the actual combat rules")


func run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root, Vector2i(1280, 720))
	var actions := ["next_monster", "restart", "return_to_selection"]
	for first in actions:
		for second in actions:
			var label: String = first + " then " + second
			var path := "/tmp/aetherhunt-chain-navigation-" + Crypto.new().generate_random_bytes(8).hex_encode() + ".json"
			var hunt: Node = load("res://client/main.tscn").instantiate()
			hunt.progress_path = path
			hunt.world_id = "emerald_forest"
			hunt.seed_value = 7
			root.add_child(hunt)
			await frames(2)
			victory(hunt)
			var completed: String = hunt.progression.hunt
			hunt.call(first)
			hunt.call(second)
			await frames(4)
			var hunts := scenes("res://client/main.gd")
			var towns := scenes("res://client/town/town.gd")
			check(hunts.size() + towns.size() == 1, "exactly one destination scene: " + label)
			check(towns.size() == 1 if first == "return_to_selection" else hunts.size() == 1,
					"the first successful action chooses the destination: " + label)
			for next in hunts:
				check(next.progression.error.is_empty() and next.progression.pending.is_empty(),
						"no destination has a permanently refused begin: " + label)
				check(next.progression.profile.active == next.progression.hunt,
						"the destination owns the sole saved active hunt: " + label)
			var loaded: Dictionary = Local.new(path).load_profile()
			check(loaded.ok and int(loaded.profile.wins) == 1, "victory is saved exactly once: " + label)
			check(loaded.ok and bool(loaded.profile.hunts[completed].carved), "carve is saved exactly once: " + label)
			for node in hunts + towns:
				node.queue_free()
			await frames()
			for suffix in ["", ".bak", ".tmp"]:
				if FileAccess.file_exists(path + suffix):
					DirAccess.remove_absolute(path + suffix)
	root.get_node("Controls").release_all()
	print("Hunt chain navigation: %d failed" % failed)
	quit(0 if failed == 0 else 1)
