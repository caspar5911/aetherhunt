extends SceneTree
var failed := 0
var Controls: Node

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL " + label)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func run() -> void:
	Controls = root.get_node("Controls")
	var main: Node = load("res://client/main.tscn").instantiate()
	if not main.get_property_list().any(func(p): return p.name == "weapon_id"):
		check(false,"playable weapon selection unavailable")
		main.free()
		quit(1)
		return
	main.weapon_id = "aether_staff"
	main.species_id = "moss_golem"
	main.seed_value = 7
	root.add_child(main)
	await frames(3)
	main.controller.sim.monster.paused = true
	check(main.hunter.combat.kit.id == &"aether_staff","selected Staff")
	check(main.controller.sim.monster.data.id == &"moss_golem","selected Golem")
	check(main.touch.label_for(&"skill_1") == "Frost Field","definition-driven button")
	check(not main.touch.action_visible(&"guard"),"Staff guard hidden")
	main.hunter.global_position = Vector3(0,0.2,0)
	await frames(40)
	var head_on_screen: Vector2 = main.camera.unproject_position(main.monster_view.global_position + Vector3(0,4.4,0))
	check(head_on_screen.y > 90 and head_on_screen.y < root.get_visible_rect().size.y - 90,"tall monster head clears HUD")
	check(main.controller.in_reach(),"ranged reach prevents melee walk-in")
	main.touch._touch_down(8,Vector2(50,125))
	check(main.touch._stick_finger == -1,"loadout button excluded from joystick")
	var before: Vector3 = main.hunter.global_position
	Controls.touch_move = Vector2(1,0)
	Controls.press(&"dodge")
	await frames(2)
	Controls.release_all()
	check(main.hunter.global_position.distance_to(before) > 3.0,"Blink teleports")
	check(main.hunter.global_position.distance_to(before) < 3.8,"Blink bounded")
	await frames(20)
	main.hunter.global_position = Vector3(0,0.2,0)
	main.hunter.combat.pos = Vector2.ZERO
	main.hunter.combat.facing = Vector2(0,-1)
	main.hunter.rotation.y = 0
	main.hunter.velocity = Vector3.ZERO
	Controls.press(&"attack")
	await frames(12)
	Controls.release_all()
	check(main.controller.sim.effects.any(func(f): return f.strike.family == &"projectile"),"basic projectile exists")
	await process_frame
	check(main.ability_view.get_child_count() > 0,"projectile visible")
	await frames(45)
	Controls.cast(&"skill_1",Vector2.ZERO)
	await frames(22)
	check(main.controller.sim.effects.any(func(f): return f.strike.family == &"field"),"field exists")
	await frames(25)
	main.hunter.combat.gain_aether(100)
	var spot: Vector2 = main.controller.ultimate_landing(Vector2.ZERO)
	check(spot.distance_to(main.controller.sim.monster.pos) < 2,"Starfall assists target")
	before = main.hunter.global_position
	Controls.cast(&"ultimate",Vector2.ZERO)
	await frames(2)
	check(main.controller.sim.effects.any(func(f): return f.strike.family == &"delayed"),"Starfall mark exists")
	check(main.hunter.global_position.distance_to(before) < 0.2,"Starfall does not leap")
	await frames(80)
	check(main.controller.sim.effects.any(func(f): return f.strike.family == &"delayed"),"Starfall keeps 1.5s delay")
	await frames(12)
	check(not main.controller.sim.effects.any(func(f): return f.strike.family == &"delayed"),"Starfall resolves")
	var aiming := main.touch._button_rect(2)[0] as Vector2
	main.touch._touch_down(5,aiming)
	check(not Controls.aiming.is_empty(),"aim begins")
	main.touch._touch_up(5,aiming,true)
	check(Controls.aiming.is_empty(),"OS cancel clears aim")
	Controls.aiming = {action=&"skill_2",dir=Vector2(1,0),cancel=false}
	await frames(2)
	check(main.aim._area.mesh != null,"Arc Bolt preview supports piercing geometry")
	Controls.release_all()
	Controls.cast(&"skill_2",Vector2(1,0))
	await frames(26)
	check(main.hunter.combat.charge_cd.remaining > 0,"Arc Bolt executes in scene")
	Controls.release_all()
	check(main.controller._pending.is_empty(),"focus reset clears actions")
	main.restart()
	await frames(4)
	main = root.get_children().filter(func(n): return n.get_script() == load("res://client/main.gd"))[0]
	check(main.weapon_id == "aether_staff" and main.species_id == "moss_golem","restart preserves selection")
	main.queue_free()
	await frames(2)
	var launcher: Node = load("res://client/launcher.tscn").instantiate()
	launcher.profile_path = "/tmp/aetherhunt-playable-readonly-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	root.add_child(launcher)
	await frames(3)
	check(root.gui_get_focus_owner() != null,"launcher focus")
	launcher.queue_free()
	await frames(2)
	main = load("res://client/main.tscn").instantiate()
	root.add_child(main)
	await frames(2)
	check(main.hunter.combat.kit.id == &"sword_and_shield","default SnS preserved")
	check(main.controller.sim.monster.data.id == &"bristleback","default Bristleback preserved")
	main.queue_free()
	await frames(2)
	print("Playable content: %d failed" % failed)
	quit(0 if failed == 0 else 1)
