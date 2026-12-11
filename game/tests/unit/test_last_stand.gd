extends "res://tests/test_case.gd"

const Registry := preload("res://content/content_registry.gd")
const Monster := preload("res://simulation/monster_sim.gd")
const Worlds := preload("res://content/worlds.gd")
const Geo := preload("res://simulation/geometry.gd")


func test_last_stand_never_expires_while_the_monster_lives() -> void:
	var monster := Monster.new(Registry.monster("bristleback"), 7, Vector2(4, 16))
	monster.world = Worlds.make(&"emerald_forest")
	monster.hp = monster.max_hp * 0.31
	var trigger_tick := 60
	var events: Array = monster.take_strike({hunter = 1, shape = Geo.circle(monster.pos, 6.0),
			damage = monster.max_hp * 0.04, stagger = 0.0}, trigger_tick)
	check(events.any(func(e): return e.type == &"last_stand"), "an actual hit starts the last stand")
	# The original ten-minute sentinel expires before a generous twenty-minute hunt ends.
	var old_deadline := trigger_tick + Monster.ticks(600.0)
	check(monster.is_enraged(old_deadline), "last stand is still enraged at the old deadline")
	check(monster.is_enraged(old_deadline + Monster.ticks(600.0)), "last stand lasts through a long hunt")
	var later: Array = monster.step(old_deadline, [{id = 1, pos = Vector2(4, 20), radius = 0.45, alive = true}])
	check(not later.any(func(e): return e.type == &"calmed"), "last stand never announces that it has calmed")
	check_near(monster._speed(old_deadline), float(monster.data.rage_speed), 0.0001,
			"rage speed continues at the deadline")


func test_ordinary_rage_still_expires() -> void:
	var monster := Monster.new(Registry.monster("bristleback"), 7, Vector2.ZERO)
	monster.aware = true
	monster.enraged_until = 120
	check(monster.is_enraged(119), "ordinary rage is active before its deadline")
	check(not monster.is_enraged(120), "ordinary rage ends on its deadline")
	var events: Array = monster.step(120, [{id = 1, pos = Vector2(0, 5), radius = 0.45, alive = true}])
	check(events.any(func(e): return e.type == &"calmed"), "ordinary rage still emits its recovery event")
