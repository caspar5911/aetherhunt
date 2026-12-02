extends "res://tests/test_case.gd"
## The first-hunt coach: five hints that clear as the player does each thing.

const CoachScript := preload("res://client/ui/coach.gd")


func _coach() -> Control:
	var c: Control = CoachScript.new()
	c.step = 0
	c.done = false
	_pending.append(c) # (Controls are manual memory: freed by _sweep)
	return c

var _pending: Array = []


func _sweep() -> void:
	for c in _pending:
		if is_instance_valid(c):
			c.free()
	_pending.clear()


func test_the_steps_walk_through_in_order() -> void:
	var c := _coach()
	check(c.observe_motion(true), "moving clears the first hint")
	check(not c.observe_motion(true), "the first hint does not clear twice")
	check(c.on_event({type = &"strike", hunter = 1, move = "x"}, 1), "a strike clears the attack hint")
	check(c.on_event({type = &"dodged_start", hunter = 1}, 1), "a dodge clears the dodge hint")
	check(c.on_event({type = &"move_started", hunter = 1, move = {&"step": 0}}, 1), "a skill clears the skill hint")
	check(c.observe_loot(), "loot clears the last hint")
	check(c.done, "the coach is done after all five")
	_sweep()


func test_other_events_do_not_advance_it() -> void:
	var c := _coach()
	check(not c.on_event({type = &"strike", hunter = 2, move = "x"}, 1), "the monster's strikes do not count")
	check(not c.on_event({type = &"enraged"}, 1), "monster state changes do not count")
	check(not c.on_event({type = &"move_started", hunter = 1, move = {&"step": 1}}, 1), "a chain step is not a skill")
	check_eq(c.step, 0, "the coach still sits on the first hint")
	check(c.observe_motion(true), "moving still clears it")
	_sweep()


func test_chain_hits_count_as_attacks_but_skills_dont_confuse_it() -> void:
	var c := _coach()
	c.observe_motion(true)
	check(c.on_event({type = &"strike", hunter = 1, move = "chain"}, 1), "any hunter strike teaches attacking")
	c.on_event({type = &"dodged_start", hunter = 1}, 1)
	# (on the skill step, a chain move's step counter marks it as chain, not a skill)
	check(not c.on_event({type = &"move_started", hunter = 1, move = {&"step": 2}}, 1), "chain steps do not count as skills")
	check(c.on_event({type = &"move_started", hunter = 1, move = {&"step": 0}}, 1), "the aimed skill counts")
	_sweep()
