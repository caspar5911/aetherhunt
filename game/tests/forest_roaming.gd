extends SceneTree
## The roaming forest (client/hunt/roamers.gd) in the real hunt scene: other monsters wander only in real forest
## hunts, only unlocked species, never solid or targetable, they keep away during a fight, and after a win NEXT
## starts a new saved hunt against the nearest one where it stands, carrying the rest over.

const Local := preload("res://network/local_progression_store.gd")
const Roamers := preload("res://client/hunt/roamers.gd")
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


func physics(count: int) -> void:
	for i in count:
		await physics_frame


func make_hunt(path: String, world := "emerald_forest", practice := false) -> Node:
	var hunt: Node = load("res://client/main.tscn").instantiate()
	hunt.progress_path = path
	hunt.world_id = world
	hunt.training = practice
	hunt.seed_value = 7
	root.add_child(hunt)
	await frames(2)
	return hunt


func of_script(path: String) -> Array:
	return root.get_children().filter(func(n): return n.get_script() == load(path))


## Win the real simulation on the spot (the monster set beside the hunter at 1 HP), then let the loot fly in.
func win(hunt: Node) -> bool:
	hunt.controller.set_physics_process(false)
	var sim: RefCounted = hunt.controller.sim
	hunt.hunter.global_position = Vector3(2, 0.2, 22) # (out of the safe camp: no attacks from inside it)
	var me := Vector2(2, 22)
	sim.monster.pos = me + Vector2(0, -2.2)
	sim.monster.paused = true
	sim.monster.hp = 1
	for tick in 180:
		for event in sim.step({1: {pos = me, facing = Vector2(0, -1), actions = [&"attack"] if tick == 0 else [], guard = false, attack_held = true}}):
			hunt._on_sim_event(event)
		if sim.result != &"":
			break
	hunt._process(0)
	hunt.hud.won_screen_delay_ms = 0
	hunt.hud._process(0)
	hunt.loot._process(2.0)
	await create_timer(0.5).timeout
	hunt._process(0)
	hunt.hud._process(0)
	await frames()
	return sim.result == &"won"


func clean(path: String) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root, Vector2i(1280, 720))
	# no roaming in practice or the clearing
	var path := "/tmp/aetherhunt-roam-" + Crypto.new().generate_random_bytes(8).hex_encode() + ".json"
	var practice: Node = await make_hunt(path, "emerald_forest", true)
	check(practice.roamers == null, "practice in the forest has no roamers")
	practice.queue_free()
	await frames()
	var clearing: Node = await make_hunt(path, "clearing")
	check(clearing.roamers == null, "the clearing has no roamers")
	clearing.return_to_selection()
	await frames(4)
	for n in of_script("res://client/town/town.gd"):
		n.queue_free()
	await frames()
	# a real forest hunt: the monster grazes near camp, two roamers wander
	var hunt: Node = await make_hunt(path)
	check(hunt.roamers != null and hunt.roamers.roamers.size() == Roamers.COUNT, "a forest hunt has %d roamers" % Roamers.COUNT)
	check(hunt.controller.sim.monster.pos.distance_to(hunt.MEADOW_START) < 0.5, "a fresh visit's monster grazes in the meadow near camp")
	for r in hunt.roamers.roamers:
		check(r.species == "bristleback", "a new hunter only meets unlocked species (%s)" % r.species)
		check(r.view.collision_layer == 0 and r.view.collision_mask == 0, "roamers are not solid")
		check(not r.view.is_in_group(&"lockable"), "roamers are not targets")
		check((r.sim.pos as Vector2).distance_to(hunt.controller.sim.monster.pos) > 10.0, "roamers start away from the hunt's monster")
	var with_wins := {"wins": 5}
	check(Roamers.unlocked(with_wins).size() == 6, "five wins unlock every species to roam")
	# keep-away: a roamer next to the hunter during the fight wanders off
	var r0: Dictionary = hunt.roamers.roamers[0]
	var me := Vector2(hunt.hunter.global_position.x, hunt.hunter.global_position.z)
	r0.sim.pos = me + Vector2(4, 0)
	await physics(45)
	var far: Vector2 = r0.sim.roam_to
	check(r0.sim.state == &"roam" and far.distance_to(me) > 30.0, "a roamer near the fight wanders off to a far area")
	# win: the debrief offers NEXT, after the loot is in
	check(await win(hunt), "the hunt is won")
	check(not hunt.roamers.fight_on, "the fight is over for the roamers")
	var debrief: Control = hunt.hud.debrief
	check(debrief.next_button.visible and debrief.next_button.text.begins_with("NEXT: "), "the debrief offers the next monster")
	check(not debrief.next_button.disabled, "NEXT works once the rewards are saved and collected")
	var me2 := Vector2(hunt.hunter.global_position.x, hunt.hunter.global_position.z)
	var target: Dictionary = hunt.roamers.nearest(me2)
	var target_pos: Vector2 = target.sim.pos
	var target_species: String = target.species
	var first_hunt: String = hunt.progression.hunt
	debrief.next_button.pressed.emit()
	await frames(4)
	var hunts := of_script("res://client/main.gd")
	check(hunts.size() == 1 and hunts[0] != hunt, "NEXT starts a new hunt scene")
	if hunts.size() == 1:
		var next: Node = hunts[0]
		check(next.species_id == target_species and next.chain == 1, "against the roamer's species, chain 1")
		check(next.controller.sim.monster.pos.distance_to(target_pos) < 0.5, "the monster is where it was roaming")
		check(not next.controller.sim.monster.aware, "still unaware: the hunter walks up to it")
		var here := Vector2(next.hunter.global_position.x, next.hunter.global_position.z)
		check(here.distance_to(me2) < 0.5, "the hunter stays where it stood")
		check(next.roamers != null and next.roamers.roamers.size() == Roamers.COUNT, "the other roamer carried over and one more wandered in")
		check(next.progression.hunt != first_hunt and next.progression.profile.active == next.progression.hunt, "a new hunt record is open")
		var saved: Dictionary = Local.new(path).load_profile()
		check(saved.ok and int(saved.profile.wins) == 1, "the previous win is saved once")
		check(saved.ok and bool(saved.profile.hunts[first_hunt].carved), "and its carve bonus was claimed once")
		next.return_to_selection()
		await frames(4)
	for n in of_script("res://client/town/town.gd") + of_script("res://client/main.gd"):
		n.queue_free()
	await frames()
	clean(path)
	root.get_node("Controls").release_all()
	print("Forest roaming: %d failed" % failed)
	quit(0 if failed == 0 else 1)
