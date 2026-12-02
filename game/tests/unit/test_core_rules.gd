extends "res://tests/test_case.gd"
## Rules that every later system leans on: dodge charges, cooldowns, stick steering.

const DodgeCharges := preload("res://simulation/dodge_charges.gd")
const Cooldown := preload("res://simulation/cooldown.gd")
const Steering := preload("res://simulation/steering.gd")


func test_dodge_charges_spend_and_refill_one_at_a_time() -> void:
	var d := DodgeCharges.new(2, 1.2)
	check(d.try_use(), "first dodge")
	check(d.try_use(), "second dodge")
	check(not d.try_use(), "no third dodge while both recharge")
	d.tick(1.0)
	check_eq(d.charges, 0, "still recharging at 1.0 s")
	d.tick(0.3)
	check_eq(d.charges, 1, "one back after 1.2 s")
	d.tick(1.2)
	check_eq(d.charges, 2, "both back after 2.4 s")
	d.tick(5.0)
	check_eq(d.charges, 2, "never more than the maximum")
	check_near(d.refill_progress(), 1.0, 0.0001, "full shows as complete")


func test_dodge_big_time_step_refills_several() -> void:
	var d := DodgeCharges.new(2, 1.2)
	d.try_use()
	d.try_use()
	d.tick(10.0) # (a long hitch must not lose or over-give charges)
	check_eq(d.charges, 2)


func test_cooldown() -> void:
	var c := Cooldown.new(5.0)
	check(c.try_use(), "ready at start")
	check(not c.try_use(), "not ready right after use")
	c.tick(4.9)
	check(not c.ready(), "not ready at 4.9 s")
	c.tick(0.2)
	check(c.ready(), "ready at 5.1 s")
	check_near(c.progress(), 1.0)


func test_steering_follows_the_camera() -> void:
	# camera looking down -Z (yaw 0): stick up = -Z, stick right = +X
	var up := Steering.world_direction(Vector2(0, -1), 0.0)
	check(up.distance_to(Vector3(0, 0, -1)) < 0.001, "up is forward (%s)" % up)
	var right := Steering.world_direction(Vector2(1, 0), 0.0)
	check(right.distance_to(Vector3(1, 0, 0)) < 0.001, "right is +X (%s)" % right)
	# camera turned 90 degrees left (yaw +PI/2, looking down -X): stick up = -X
	var turned := Steering.world_direction(Vector2(0, -1), PI / 2.0)
	check(turned.distance_to(Vector3(-1, 0, 0)) < 0.001, "turned camera (%s)" % turned)
	check_eq(Steering.world_direction(Vector2.ZERO, 1.0), Vector3.ZERO, "no stick, no move")
	check_near(Steering.world_direction(Vector2(3, 4), 0.3).length(), 1.0, 0.001, "never faster than full tilt")


func test_dead_zone_and_combine() -> void:
	check_eq(Steering.dead_zone(Vector2(0.1, 0.0)), Vector2.ZERO, "drift ignored")
	check_near(Steering.dead_zone(Vector2(1.0, 0.0)).length(), 1.0, 0.001, "full tilt stays full")
	check_near(Steering.combine(Vector2(0.3, 0), Vector2(0, 0.9)).length(), 0.9, 0.001, "stronger source wins")
	check_near(Steering.combine(Vector2(2, 0), Vector2.ZERO).length(), 1.0, 0.001, "clamped")


func test_the_stick_curve_is_dead_then_smooth_then_full() -> void:
	# (feel study docs/FEEL_STUDY.md 2.1: a dead zone, then a smooth ramp with no speed pop, full speed by ~85%)
	check_eq(Steering.dead_zone(Vector2(0.13, 0.0)), Vector2.ZERO, "drift ignored")
	check_near(Steering.dead_zone(Vector2(0.14, 0.0)).length(), 0.0, 0.001, "at the zone's edge still nothing")
	var just_out := Steering.dead_zone(Vector2(0.17, 0.0)).length()
	check(just_out > 0.0 and just_out < 0.05, "just outside the zone the speed is tiny (%.3f)" % just_out)
	check_near(Steering.dead_zone(Vector2(0.85, 0.0)).length(), 1.0, 0.01, "full speed well before the rim")
	check_near(Steering.dead_zone(Vector2(1.0, 0.0)).length(), 1.0, 0.001, "full tilt stays full")
	var prev := 0.0
	for i in range(1, 21):
		var k := Steering.dead_zone(Vector2(0.05 * i, 0.0)).length()
		check(k >= prev - 0.0001, "the response never dips or jumps (%.2f -> %.3f)" % [0.05 * i, k])
		prev = k
