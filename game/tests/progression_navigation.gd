extends SceneTree
const Rules := preload("res://simulation/progression_rules.gd")
const Local := preload("res://network/local_progression_store.gd")
class FailingStore extends RefCounted:
	var inner: RefCounted
	var blocked := false
	func _init(store: RefCounted) -> void: inner = store
	func transact(p: Dictionary, op: String, type: String, payload: Dictionary) -> Dictionary:
		if blocked and type == "finish":
			# Exercise the real JSON adapter's failed file write, not a fabricated transaction reply.
			var original: String = inner.path
			inner.path = original+"/missing/profile.json"
			var result: Dictionary = inner.transact(p,op,type,payload)
			inner.path = original
			return result
		return inner.transact(p,op,type,payload)
var failed := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL "+label)
func _initialize() -> void:
	run.call_deferred()
func frames(count: int) -> void:
	for i in count: await process_frame
func run() -> void:
	for action in ["return_to_selection","restart","next_monster"]:
		var path := "/tmp/aetherhunt-navigation-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
		var main: Node = load("res://client/main.tscn").instantiate()
		main.progress_path = path
		main.seed_value = 7
		if action == "next_monster": main.world_id = "emerald_forest" # (NEXT exists only in the roaming forest)
		root.add_child(main)
		await frames(2)
		main.controller.set_physics_process(false)
		var failing := FailingStore.new(main.progression.store)
		main.progression.store = failing
		failing.blocked = true
		main.controller.sim.monster.paused = true
		if action == "next_monster": main.controller.sim.monster.pos = Vector2(0,-8.2)
		main.controller.sim.monster.hp = 1
		var sim: RefCounted = main.controller.sim
		for tick in 90:
			for event in sim.step({1:{"pos":Vector2(0,-6),"facing":Vector2(0,-1),"actions":[&"attack"] if tick == 0 else [],"guard":false,"attack_held":true}}):
				main._on_sim_event(event)
			if sim.result != &"": break
		check(sim.result == &"won" and main.progression.pending.size() == 1,"actual victory is pending during write failure")
		main.call(action)
		main.call(action)
		check(main.progression.pending.size() == 1,"navigation retains one immutable victory operation: "+action)
		failing.blocked = false
		main.call(action)
		await frames(4)
		var loaded: Dictionary = Local.new(path).load_profile()
		check(loaded.ok and loaded.profile.wins == 1,"recovered victory saved exactly once: "+action)
		var launchers := root.get_children().filter(func(node): return node.get_script() == load("res://client/town/town.gd"))
		var hunts := root.get_children().filter(func(node): return node.get_script() == load("res://client/main.gd"))
		check(not launchers.is_empty() if action == "return_to_selection" else (hunts.size() == 1 and hunts[0] != main),"navigation succeeds after write recovery: "+action)
		for node in launchers+hunts: node.queue_free()
		await frames(2)
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	var local_path := "/tmp/aetherhunt-abandon-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var failing := FailingStore.new(Local.new(local_path))
	var adapter := preload("res://network/hunt_progression.gd").new(failing,Rules.fresh("fixture-abandon"))
	adapter.begin("h","bristleback","sword_and_shield")
	failing.blocked = true
	adapter.abandon(10)
	adapter.abandon(20)
	failing.blocked = false
	adapter.abandon(30)
	check(adapter.retry() and adapter.profile.active == "" and adapter.profile.wins == 0,"repeated failed abandon preserves original terminal ticks")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(local_path+suffix): DirAccess.remove_absolute(local_path+suffix)
	print("Progression navigation/retry: %d failed" % failed)
	quit(0 if failed == 0 else 1)
