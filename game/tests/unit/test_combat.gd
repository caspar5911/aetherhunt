extends "res://tests/test_case.gd"
## The combat rules: geometry, the Bristleback's data, the Sword and Shield kit, and whole-hunt behaviour.

const Geo := preload("res://simulation/geometry.gd")
const Bristleback := preload("res://content/bristleback.gd")
const SnS := preload("res://content/sword_and_shield.gd")
const HunterCombat := preload("res://simulation/hunter_combat.gd")
const MonsterSim := preload("res://simulation/monster_sim.gd")
const HuntSim := preload("res://simulation/hunt_sim.gd")


func test_geometry_shapes() -> void:
	var c := Geo.circle(Vector2.ZERO, 2.0)
	check(Geo.touches(c, Vector2(2.4, 0), 0.5), "circle touches a circle at its edge")
	check(not Geo.touches(c, Vector2(3.0, 0), 0.5), "circle misses a far circle")
	var s := Geo.sector(Vector2.ZERO, Vector2(0, -1), 3.0, deg_to_rad(45.0))
	check(Geo.touches(s, Vector2(0, -2.5), 0.3), "sector hits straight ahead")
	check(Geo.touches(s, Vector2(1.5, -1.6), 0.3), "sector hits inside its angle")
	check(not Geo.touches(s, Vector2(0, 2.0), 0.3), "sector misses behind")
	check(not Geo.touches(s, Vector2(2.5, 0.0), 0.3), "sector misses to the side")
	var l := Geo.lane(Vector2.ZERO, Vector2(1, 0), 10.0, 1.2)
	check(Geo.touches(l, Vector2(5, 1.0), 0.45), "lane hits inside its width")
	check(not Geo.touches(l, Vector2(5, 2.0), 0.45), "a step to the side is out of the lane")
	check(not Geo.touches(l, Vector2(-2, 0), 0.45), "lane misses behind its start")
	check(Geo.to_world(Vector2(1, 1), Vector2(0, -1), Vector2(1, 2)).distance_to(Vector2(2, -1)) < 0.001, "local to world (right +x, forward -z)")


func test_content_is_fair_and_complete() -> void:
	check_eq(Bristleback.problems(), [] as Array[String], "Bristleback data problems")
	var charge: Dictionary = Bristleback.DATA.attacks.charge
	# (the charge must be dodgeable sideways: a dodge moves 4 m, clearing half the lane plus the hunter's body)
	var dodge_distance := 4.0
	check(dodge_distance > float(charge.half_width) + HuntSim.HUNTER_RADIUS + 0.5, "a sideways dodge clears the charge lane")
	# (and you can run out of it before it starts: half lane + body at run speed within the wind-up)
	check((float(charge.half_width) + HuntSim.HUNTER_RADIUS) / 5.5 < float(charge.windup) / float(Bristleback.DATA.rage_speed),
		"running sideways also escapes the charge, even in rage")


func test_basic_chain_strikes_in_order_and_resets() -> void:
	var h := HunterCombat.new(SnS.DATA, 1)
	var strikes: Array = []
	var t := 0
	for i in 3:
		var acts: Array = [&"attack"]
		for k in 25: # (the next press comes inside the chain window, as a player would tap)
			t += 1
			for e in h.step(t, acts if k == 0 else [], false):
				if e.type == &"strike":
					strikes.append(e)
			acts = []
	check_eq(strikes.size(), 3, "three strikes")
	if strikes.size() == 3:
		check(strikes[2].damage > strikes[0].damage, "the third hit is the strongest")
	# after a long pause the chain starts again from the first hit
	t += 120
	var again: Array = []
	for k in 30:
		t += 1
		for e in h.step(t, [&"attack"] if k == 0 else [], false):
			if e.type == &"strike":
				again.append(e)
	check(not again.is_empty() and is_equal_approx(again[0].damage, strikes[0].damage), "the chain resets after a pause")


func test_skills_have_cooldowns() -> void:
	var h := HunterCombat.new(SnS.DATA, 1)
	var refused := 0
	var strikes := 0
	for t in range(1, 120):
		for e in h.step(t, [&"skill_1"] if t == 1 or t == 60 else [], false):
			refused += 1 if e.type == &"refused" else 0
			strikes += 1 if e.type == &"strike" else 0
	check_eq(strikes, 1, "one Cleave")
	check_eq(refused, 1, "the second Cleave is refused while on cooldown")


func test_a_tap_during_a_windup_queues_the_next_swing() -> void:
	# (feel study docs/FEEL_STUDY.md 2.5: mashing attack never drops a tap that lands mid-swing)
	var h := HunterCombat.new(SnS.DATA, 1)
	var strikes: Array = []
	var t := 0
	t += 1
	for e in h.step(t, [&"attack"], false):
		if e.type == &"strike":
			strikes.append(e)
	t += 1 # (the second tap lands while the first swing is still winding up)
	for e in h.step(t, [&"attack"], false):
		if e.type == &"strike":
			strikes.append(e)
	for k in 120:
		t += 1
		for e in h.step(t, [], false):
			if e.type == &"strike":
				strikes.append(e)
	check_eq(strikes.size(), 2, "the mashed tap during the wind-up still plays the next swing")
	if strikes.size() == 2:
		check(strikes[1].tick - strikes[0].tick <= h.ticks(0.12) + h.ticks(0.22) + 2,
			"the queued swing follows the first without a dead gap (%d ticks apart)" % (strikes[1].tick - strikes[0].tick))


func test_a_queued_swing_expires() -> void:
	# (a buffered press can never linger and fire much later: the buffer is 0.5 s)
	var h := HunterCombat.new(SnS.DATA, 1)
	var t := 100
	h.state = &"recover"
	h.move = {name = &"chain", recovery = 10.0}
	h.state_until = t + 600
	h.queued = &"attack"
	h.queued_at = t - 31
	var strikes := 0
	for k in 700:
		t += 1
		for e in h.step(t, [], false):
			strikes += 1 if e.type == &"strike" else 0
	check_eq(strikes, 0, "a queued swing older than the buffer never fires")


func test_a_skill_tapped_during_a_swing_plays_next() -> void:
	# (a skill tap that lands mid-swing used to vanish without any event; it now plays when the swing ends)
	var h := HunterCombat.new(SnS.DATA, 1)
	var events: Array = []
	var t := 1
	events.append_array(h.step(t, [&"attack"], false))
	t += 1 # (the skill tap lands during the basic swing's wind-up)
	events.append_array(h.step(t, [&"skill_1"], false))
	check_eq(h.queued, &"skill_1", "the skill waits for the swing")
	for k in 120:
		t += 1
		events.append_array(h.step(t, [], false))
	var started := events.filter(func(e): return e.type == &"move_started" and e.move != &"chain")
	check_eq(started.size(), 1, "the buffered skill starts exactly once")
	check(not h.cleave_cd.ready(), "the buffered skill really spent its cooldown")


func test_a_buffered_skill_keeps_the_aim_it_was_pressed_with() -> void:
	var h := HunterCombat.new(SnS.DATA, 1)
	h.facing = Vector2.UP
	var t := 1
	h.step(t, [&"attack"], false)
	t += 1
	h.press_facing = Vector2.RIGHT # (aimed right while the swing faces up)
	h.step(t, [&"skill_1"], false)
	h.press_facing = Vector2.ZERO
	var started: Array = []
	for k in 120:
		t += 1
		for e in h.step(t, [], false):
			if e.type == &"move_started" and e.move != &"chain":
				started.append(e)
				check_eq(h.move.facing, Vector2.RIGHT, "the buffered skill fires the way it was aimed")
	check_eq(started.size(), 1, "the aimed skill plays once")


func test_a_second_skill_press_supersedes_the_first_with_an_event() -> void:
	var h := HunterCombat.new(SnS.DATA, 1)
	var t := 1
	h.step(t, [&"attack"], false)
	t += 1
	var events: Array = h.step(t, [&"skill_1"], false)
	t += 1
	events.append_array(h.step(t, [&"skill_2"], false))
	t += 1
	events.append_array(h.step(t, [&"attack"], false)) # (a mashed swing never displaces the buffered skill)
	check_eq(h.queued, &"skill_2", "the latest skill press is the one buffered")
	check_eq(events.filter(func(e): return e.type == &"refused" and e.action == &"skill_1" and e.reason == &"superseded").size(), 1,
		"the displaced skill reports a superseded refusal")
	check(events.filter(func(e): return e.type == &"refused" and e.action == &"skill_2").is_empty(), "the kept skill is not refused")


func test_a_buffered_skill_survives_a_flinch() -> void:
	var h := HunterCombat.new(SnS.DATA, 1)
	var t := 1
	h.step(t, [&"attack"], false)
	t += 1
	h.step(t, [&"skill_1"], false)
	var r: Dictionary = h.receive_hit({attack = &"gore", damage = 5.0, knockback = 0.0}, Vector2(0, -3), t)
	check_eq(r.type, &"hit", "the hunter is hit mid-swing")
	check_eq(h.queued, &"skill_1", "the buffered skill survives the flinch")
	var events: Array = []
	for k in 120:
		t += 1
		events.append_array(h.step(t, [], false))
	check_eq(events.filter(func(e): return e.type == &"move_started" and e.move != &"chain").size(), 1, "it plays after the flinch")


func test_a_dodge_cancel_reports_the_buffered_skill() -> void:
	var h := HunterCombat.new(SnS.DATA, 1)
	var t := 100
	h.state = &"recover"
	h.move = {name = &"cleave", recovery = 10.0}
	h.state_until = t + 600
	var events: Array = h.step(t, [&"skill_2"], false)
	t += 1
	events.append_array(h.step(t, [&"dodge"], false))
	check_eq(h.queued, &"", "the dodge cancel clears the buffer")
	check_eq(events.filter(func(e): return e.type == &"refused" and e.action == &"skill_2" and e.reason == &"superseded").size(), 1,
		"the cancelled skill reports a superseded refusal")


func test_a_buffered_skill_that_cannot_play_says_so() -> void:
	var h := HunterCombat.new(SnS.DATA, 1)
	var t := 100
	h.state = &"recover"
	h.move = {name = &"cleave", recovery = 10.0}
	h.state_until = t + 600
	var events: Array = h.step(t, [&"skill_2"], false)
	check_eq(h.queued, &"skill_2", "a skill tapped in another move's recovery is buffered")
	for k in 120:
		t += 1
		events.append_array(h.step(t, [], false))
	check_eq(h.queued, &"", "the buffer expires")
	check_eq(events.filter(func(e): return e.type == &"refused" and e.action == &"skill_2" and e.reason == &"busy").size(), 1,
		"an expired skill reports one busy refusal instead of vanishing")
	check(events.filter(func(e): return e.type == &"move_started").is_empty(), "an expired skill never fires late")


func test_dodge_i_frames_and_perfect_dodge() -> void:
	var h := HunterCombat.new(SnS.DATA, 1)
	var hit := {name = &"tusk_sweep", damage = 26.0, knockback = 4.0}
	h.step(100, [&"dodge"], false)
	var r: Dictionary = h.receive_hit(hit, Vector2(0, -3), 103)
	check_eq(r.type, &"perfect_dodge", "a hit right after the dodge starts is a perfect dodge")
	check_eq(h.hp, h.max_hp, "no damage")
	var h2 := HunterCombat.new(SnS.DATA, 2)
	var r2: Dictionary = h2.receive_hit(hit, Vector2(0, -3), 50)
	check_eq(r2.type, &"hit", "without a dodge it hits")
	check_near(h2.hp, h2.max_hp - 26.0, 0.01, "full damage")


func test_guard_and_perfect_guard_build_resolve() -> void:
	var h := HunterCombat.new(SnS.DATA, 1)
	h.facing = Vector2(0, -1)
	h.pos = Vector2.ZERO
	h.step(10, [], true) # (guard starts at tick 10)
	var hit := {name = &"tusk_sweep", damage = 40.0, knockback = 4.0}
	var r: Dictionary = h.receive_hit(hit, Vector2(0, -3), 12)
	check_eq(r.type, &"perfect_guard", "a guard raised just before the hit is perfect")
	check_eq(h.resolve, 1, "a perfect guard gives Resolve")
	for t in range(11, 40):
		h.step(t, [], true)
	var r2: Dictionary = h.receive_hit(hit, Vector2(0, -3), 40)
	check_eq(r2.type, &"guarded", "a held guard blocks")
	check_near(h.hp, h.max_hp - 40.0 * 0.25, 0.01, "a block takes a quarter")
	var r3: Dictionary = h.receive_hit(hit, Vector2(0, 3), 41)
	check_eq(r3.type, &"hit", "a guard does not cover the back")


func test_strikes_land_on_the_closest_part_and_break_it() -> void:
	var m := MonsterSim.new(Bristleback.DATA, 1, Vector2.ZERO)
	m.facing = Vector2(0, 1) # (facing +z: the tusks are at +z)
	var at_tusks := Geo.sector(Vector2(0, 5.5), Vector2(0, -1), 2.5, deg_to_rad(40.0))
	var broke := false
	for i in 30:
		for e in m.take_strike({hunter = 1, shape = at_tusks, damage = 40.0, stagger = 0.0}, i):
			if e.type == &"part_hit":
				check_eq(e.part, &"tusks", "a strike from the front lands on the tusks")
			if e.type == &"part_broken":
				broke = true
				check_eq(e.part, &"tusks")
		if broke:
			break
	check(broke, "enough damage breaks the tusks")
	check(m.attack_shape(&"tusk_sweep").radius < float(Bristleback.DATA.attacks.tusk_sweep.radius), "broken tusks shorten the sweep")
	var from_behind := Geo.sector(Vector2(0, -4.5), Vector2(0, 1), 2.5, deg_to_rad(40.0))
	var parts: Array = []
	for e in m.take_strike({hunter = 1, shape = from_behind, damage = 10.0, stagger = 0.0}, 100):
		if e.type == &"part_hit":
			parts.append(e.part)
	check_eq(parts, [&"tail"], "a strike from behind lands on the tail")


func test_stagger_rage_and_death() -> void:
	var m := MonsterSim.new(Bristleback.DATA, 1, Vector2.ZERO)
	var shape := Geo.circle(Vector2(0, 2.0), 1.0)
	var kinds := {}
	for i in 400:
		for e in m.take_strike({hunter = 1, shape = shape, damage = 30.0, stagger = 40.0}, i):
			kinds[e.type] = kinds.get(e.type, 0) + 1
		m.step(i, [])
		if m.state == &"dead":
			break
	check(kinds.has(&"staggered"), "stagger damage staggers it")
	check(kinds.has(&"enraged"), "damage enrages it")
	check(kinds.has(&"monster_dead"), "enough damage defeats it")
	check(kinds.get(&"monster_dead", 0) == 1, "it dies once")


func test_monster_attacks_a_hunter_in_reach_with_a_telegraph_first() -> void:
	var m := MonsterSim.new(Bristleback.DATA, 3, Vector2.ZERO)
	var hunter := [{id = 1, pos = Vector2(0, 3.0), radius = 0.45, alive = true}]
	var first_telegraph := -1
	var first_hit := -1
	for t in range(1, 600):
		for e in m.step(t, hunter):
			if e.type == &"telegraph" and first_telegraph < 0:
				first_telegraph = t
			if e.type == &"monster_hits" and first_hit < 0:
				first_hit = t
		if first_hit > 0:
			break
	check(first_telegraph > 0 and first_hit > first_telegraph, "it telegraphs before it hits")
	check(first_hit - first_telegraph >= 30, "at least half a second of warning (%d ticks)" % (first_hit - first_telegraph))


func test_the_charge_does_not_home() -> void:
	var m := MonsterSim.new(Bristleback.DATA, 5, Vector2.ZERO)
	m.facing = Vector2(0, 1)
	m.aware = true
	var events: Array = []
	m._begin(0, &"charge", 0.95, events)
	var t := 0
	while m.state == &"windup":
		t += 1
		m.step(t, [{id = 1, pos = Vector2(0, 12), radius = 0.45, alive = true}])
	var locked := m.facing
	for k in 20:
		t += 1
		m.step(t, [{id = 1, pos = Vector2(8, 12), radius = 0.45, alive = true}]) # (the hunter steps aside)
	check(m.facing.distance_to(locked) < 0.0001, "the charge keeps its direction once it starts")


func test_a_hunt_opens_calmly() -> void:
	var m := MonsterSim.new(Bristleback.DATA, 9, Vector2.ZERO)
	var far := [{id = 1, pos = Vector2(0, 16), radius = 0.45, alive = true}]
	var acted := false
	for t in range(1, 600):
		for e in m.step(t, far):
			acted = true
	check(not acted and not m.aware, "it grazes while the hunter stays away")
	var near := [{id = 1, pos = Vector2(0, 9), radius = 0.45, alive = true}]
	var noticed_at := -1
	var first_move := -1
	for t in range(600, 900):
		for e in m.step(t, near):
			if e.type == &"noticed" and noticed_at < 0:
				noticed_at = t
			if e.type == &"telegraph" and first_move < 0:
				first_move = t
	check(noticed_at > 0, "it notices a hunter who comes close")
	check(first_move - noticed_at >= 60, "and gives a moment before its first move (%d ticks)" % (first_move - noticed_at))
	var m2 := MonsterSim.new(Bristleback.DATA, 9, Vector2.ZERO)
	var woke := false
	for e in m2.take_strike({hunter = 1, shape = Geo.circle(Vector2(0, 2.2), 1.0), damage = 10.0, stagger = 0.0}, 5):
		woke = woke or e.type == &"noticed"
	check(woke and m2.aware, "a hit wakes a grazing monster")


func test_hunts_are_deterministic() -> void:
	var a := _scripted_hunt(42)
	var b := _scripted_hunt(42)
	check_eq(a, b, "same seed and inputs give the same hunt")
	check(a != _scripted_hunt(43), "a different seed gives a different hunt")


func _scripted_hunt(seed_value: int) -> String:
	var hunt := HuntSim.new(Bristleback.DATA, SnS.DATA, [1], seed_value, Vector2(0, -6))
	var log := PackedStringArray()
	for t in 1200:
		var acts: Array = [&"attack"] if t % 20 == 0 else []
		if t % 90 == 45:
			acts.append(&"dodge")
		for e in hunt.step({1: {pos = Vector2(0, 2) + Vector2(sin(t * 0.01) * 3.0, 0), facing = Vector2(0, -1), actions = acts, guard = false}}):
			log.append("%d:%s" % [hunt.tick, e.type])
	return ",".join(log)


## MOBA controls: a skill dragged to aim lands where it was aimed, a tap turns to the monster, and holding attack
## swings only within reach (the client walks the hunter in; a swing at thin air never starts).
func test_aimed_skills_and_assisted_taps() -> void:
	var hunt := HuntSim.new(Bristleback.DATA, SnS.DATA, [1], 3, Vector2(0, -6))
	hunt.monster.paused = true
	var me := Vector2(0, -1.0) # (in front of its head)
	var aim := Vector2(1, 0) # (dragged to the right, away from the monster)
	var cleave: Dictionary = {}
	for t in 40:
		var acts: Array = [{action = &"skill_1", aim = aim}] if t == 0 else []
		for e in hunt.step({1: {pos = me, facing = Vector2(0, 1), actions = acts}}):
			if e.type == &"strike":
				cleave = e
	check(not cleave.is_empty() and (cleave.shape.facing as Vector2).dot(aim) > 0.99,
		"an aimed Cleave strikes along the aim, not the body's facing")
	var tap: Dictionary = {}
	for t in 40:
		var acts: Array = [&"attack"] if t == 0 else []
		for e in hunt.step({1: {pos = me, facing = Vector2(1, 0), actions = acts}}):
			if e.type == &"strike":
				tap = e
	var to_monster: Vector2 = (hunt.monster.pos - me).normalized()
	check(not tap.is_empty() and (tap.shape.facing as Vector2).dot(to_monster) > 0.99, "a tapped attack turns to the monster")


func test_holding_attack_swings_only_within_reach() -> void:
	var hunt := HuntSim.new(Bristleback.DATA, SnS.DATA, [1], 3, Vector2(0, -6))
	hunt.monster.paused = true
	var far := Vector2(0, 6)
	check(not hunt.in_reach(far), "12 m away is out of reach")
	var strikes := 0
	for t in 120:
		for e in hunt.step({1: {pos = far, facing = Vector2(0, -1), attack_held = true}}):
			strikes += 1 if e.type == &"strike" else 0
	check_eq(strikes, 0, "holding attack out of reach swings at nothing")
	var near := Vector2(0, -1.5)
	check(hunt.in_reach(near), "beside its head is within reach")
	var hp0: float = hunt.monster.hp
	for t in 120:
		for e in hunt.step({1: {pos = near, facing = Vector2(0, -1), attack_held = true}}):
			strikes += 1 if e.type == &"strike" else 0
	check(strikes >= 4, "holding attack within reach keeps swinging (%d strikes in 2 s)" % strikes)
	check(hunt.monster.hp < hp0, "and the swings land")
	var after := strikes
	for t in 60:
		for e in hunt.step({1: {pos = near, facing = Vector2(0, -1), attack_held = false}}):
			strikes += 1 if e.type == &"strike" else 0
	check(strikes - after <= 1, "letting go stops the swings (at most the swing already started lands)")


## Bulwark Slam: no mana; the Aether gauge fills by fighting (damage, perfects, breaks), the slam leaps where it is
## aimed (untouchable in the air), lands a big stagger, interrupts a wind-up and shields the hunter.
func test_bulwark_slam_and_aether() -> void:
	var hunt := HuntSim.new(Bristleback.DATA, SnS.DATA, [1], 3, Vector2(0, -6))
	hunt.monster.paused = true
	var h = hunt.hunters[1]
	var near := Vector2(0, -1.5)
	var refused := false
	for e in hunt.step({1: {pos = near, facing = Vector2(0, -1), actions = [&"ultimate"]}}):
		refused = refused or (e.type == &"refused" and e.action == &"ultimate")
	check(refused and h.aether == 0.0, "an empty gauge refuses the ultimate")
	for t in 240:
		hunt.step({1: {pos = near, facing = Vector2(0, -1), attack_held = true}})
	check(h.aether > 0.0 and h.aether < float(SnS.DATA.ultimate.aether_max),
		"landing hits fills the gauge, not all at once (%.0f after 4 s of attacking)" % h.aether)
	var g0: float = h.aether
	h.gain_aether(1000.0)
	check(h.aether_ready() and h.aether == float(SnS.DATA.ultimate.aether_max), "the gauge stops at full")
	# aimed: dragged straight left at half length → lands 3 m to the left
	var from := Vector2(0, 4.0)
	var ev: Array = []
	for t in 60:
		var acts: Array = [{action = &"ultimate", aim = Vector2(-0.5, 0)}] if t == 0 else []
		for e in hunt.step({1: {pos = from, facing = Vector2(0, -1), actions = acts}}):
			ev.append(e)
		if t == 2:
			check(h.is_invulnerable(hunt.tick), "untouchable during the leap")
			check(h.dash_velocity().normalized().dot(Vector2(-1, 0)) > 0.99, "it leaps the way it was aimed")
			check(is_equal_approx(h.dash_velocity().length() * float(SnS.DATA.ultimate.leap_time), 3.0),
				"half a drag = half the 6 m range (%.2f m)" % (h.dash_velocity().length() * float(SnS.DATA.ultimate.leap_time)))
	check(h.aether == 0.0, "the slam empties the gauge")
	check(ev.any(func(e): return e.type == &"strike" and e.move == &"bulwark_slam"), "it slams on landing")
	check(ev.any(func(e): return e.type == &"shielded"), "and shields the hunter")
	# the shield takes the next hit first
	var before: float = h.hp
	var res: Dictionary = h.receive_hit({attack = &"stomp", damage = 30.0, knockback = 1.0}, Vector2(0, -6), hunt.tick + 1)
	check(res.type == &"shield_absorbed" and h.hp == before, "the shield absorbs a 30 damage hit")
	# tapped near the monster, during a wind-up: big stagger damage and an interrupt
	var m = hunt.monster
	m.paused = false
	m.aware = true
	h.shield_hp = 0.0
	h.gain_aether(1000.0)
	h.state = &"idle"
	var wound_up := false
	var interrupted := false
	for t in 400:
		var acts: Array = []
		if m.state == &"windup" and not wound_up:
			wound_up = true
			acts = [&"ultimate"]
		var me: Vector2 = m.pos + Vector2(3.5, 0)
		for e in hunt.step({1: {pos = me, facing = Vector2(-1, 0), actions = acts}}):
			interrupted = interrupted or e.type == &"interrupted"
		if interrupted:
			break
	check(wound_up and interrupted, "a slam during the monster's wind-up interrupts it")


func test_a_buffered_skill_never_fires_inside_camp() -> void:
	var hunt := HuntSim.new(Bristleback.DATA, SnS.DATA, [1], 3, Vector2(0, -6))
	hunt.monster.paused = true
	var world = hunt.monster.world
	world.open = true
	world.camp = Vector2(0, 30)
	world.camp_radius = 6.0
	var events: Array = []
	events.append_array(hunt.step({1: {pos = Vector2(0, -3), facing = Vector2.UP, actions = [{action = &"attack"}]}}))
	events.append_array(hunt.step({1: {pos = Vector2(0, -3), facing = Vector2.UP, actions = [{action = &"skill_1"}]}}))
	check_eq(hunt.hunters[1].queued, &"skill_1", "the skill is buffered during the swing")
	for k in 120: # (the hunter steps into camp before the swing ends)
		events.append_array(hunt.step({1: {pos = Vector2(0, 30), facing = Vector2.UP}}))
	check(events.filter(func(e): return e.type == &"move_started" and e.move != &"chain").is_empty(), "no skill fires inside camp")
	check_eq(events.filter(func(e): return e.type == &"refused" and e.action == &"skill_1" and e.reason == &"camp").size(), 1,
		"the dropped skill reports a camp refusal")
