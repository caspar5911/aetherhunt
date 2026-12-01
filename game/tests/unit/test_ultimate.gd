extends "res://tests/test_case.gd"

const HuntSim := preload("res://simulation/hunt_sim.gd")
const SnS := preload("res://content/sword_and_shield.gd")
const Bristleback := preload("res://content/bristleback.gd")


func test_slam_shields_living_allies_in_landing_circle_for_five_seconds() -> void:
	var hunt := HuntSim.new(Bristleback.DATA, SnS.DATA, [1, 2, 3, 4], 7, Vector2(0, -20))
	hunt.monster.paused = true
	hunt.hunters[1].gain_aether(100.0)
	hunt.hunters[4].state = &"downed"
	hunt.hunters[4].downed_until = 1000
	var inputs := {
		1: {pos = Vector2.ZERO, actions = [{action = &"ultimate", aim = Vector2(0.5, 0)}]},
		2: {pos = Vector2(3, 2)},
		3: {pos = Vector2(3, 4)},
		4: {pos = Vector2(3, 1)},
	}
	var shielded: Array = []
	var landed := -1
	for t in 40:
		# The local adapter supplies the body's completed movement just as the scene does.
		if t > 0:
			inputs[1] = {pos = Vector2(3, 0)}
		for e in hunt.step(inputs):
			if e.type == &"shielded":
				shielded.append(e.hunter)
				landed = hunt.tick
	check_eq(shielded, [1, 2], "only the caster and living ally within 3.4 m receive the shield")
	check_near(hunt.hunters[2].shield_hp, 45.0, 0.001, "the nearby ally receives the shield")
	check_eq(hunt.hunters[1].shield_until, landed + 300, "shield lasts five seconds at 60 Hz")
	check_eq(hunt.hunters[2].shield_until, landed + 300, "ally shield expires with the caster's")


func test_slam_part_break_does_not_refill_its_own_gauge() -> void:
	var data: Dictionary = Bristleback.DATA.duplicate(true)
	data.parts = [{id = &"tusks", local = Vector2.ZERO, radius = 1.0, mult = 1.0, break_damage = 1.0}]
	var hunt := HuntSim.new(data, SnS.DATA, [1], 7, Vector2.ZERO)
	hunt.monster.paused = true
	hunt.hunters[1].gain_aether(100.0)
	var broke := false
	for t in 40:
		var actions: Array = [&"ultimate"] if t == 0 else []
		for e in hunt.step({1: {pos = Vector2.ZERO, actions = actions}}):
			broke = broke or e.type == &"part_broken"
	check(broke, "the slam breaks the fragile part")
	check_near(hunt.hunters[1].aether, 0.0, 0.001, "an ultimate does not charge itself from damage or breaks")


func test_shield_overflow_and_expiry_do_not_hide_health_damage() -> void:
	var hunt := HuntSim.new(Bristleback.DATA, SnS.DATA, [1], 7, Vector2(0, -20))
	hunt.monster.paused = true
	var h = hunt.hunters[1]
	h.gain_aether(100.0)
	for t in 40:
		hunt.step({1: {pos = Vector2.ZERO, actions = [&"ultimate"] if t == 0 else []}})
	var before: float = h.hp
	h.receive_hit({attack = &"stomp", damage = 60.0, knockback = 0.0}, Vector2(0, -3), hunt.tick)
	check_near(h.hp, before - 15.0, 0.001, "45 shield absorbs only the first 45 of a 60 damage hit")
	h.shield_hp = 45.0
	h.receive_hit({attack = &"stomp", damage = 10.0, knockback = 0.0}, Vector2(0, -3), h.shield_until)
	check_near(h.hp, before - 25.0, 0.001, "the shield no longer absorbs on its expiry tick")
