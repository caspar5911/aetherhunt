extends SceneTree

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)

func _initialize() -> void:
	var session_script = load("res://network/authority_session.gd")
	if session_script == null:
		print("FAIL authority unavailable")
		quit(1)
		return
	var complete := exercise(session_script)
	print("network authority failures ", failures)
	quit(0 if complete and failures == 0 else 1)

func exercise(script: Script) -> bool:
	var s = script.new()
	s.sim.monster.paused = true
	var id: int = s.join("a").actor_id
	var cmd := {"seq":1, "move":[1,0], "guard":false, "attack_held":false, "action":"", "aim":[0,0]}
	for field in ["actor_id","damage","position","reward","gear"]:
		var forged := cmd.duplicate()
		forged[field] = 2
		check(not s.submit(id, forged).ok, "forged " + field)
	for vector in [[NAN,0], [1,1], ["1",0], [0,0,0]]:
		var bad := cmd.duplicate()
		bad.move = vector
		check(not s.submit(id,bad).ok, "invalid vector")
	check(not s.submit(999,cmd).ok, "unknown actor")
	check(s.submit(id,cmd).ok and not s.submit(id,cmd).ok, "sequence replay")
	var start: Vector2 = s.sim.hunters[id].pos
	for i in 15:
		s.step()
	var end: Vector2 = s.sim.hunters[id].pos
	check(start.distance_to(end) <= 5.5 * 0.25 + 0.001 and end != start, "bounded movement")
	s.step()
	check(end == s.sim.hunters[id].pos, "stale movement")
	cmd.seq = 2
	cmd.action = "skill_1"
	check(s.submit(id, cmd).ok, "skill")
	s.step()
	check(not s.submit(id, cmd).ok, "replayed skill")
	var cooldown: float = s.sim.hunters[id].cleave_cd.remaining
	check(cooldown > 0, "skill consumed cooldown")
	for i in 120:
		if s.sim.hunters[id].state == &"idle":
			break
		s.step()
	check(s.sim.hunters[id].state == &"idle" and not s.sim.hunters[id].cleave_cd.ready(), "idle with cooldown remaining")
	cmd.seq = 3
	check(s.submit(id,cmd).ok, "second intent received")
	var recast: Array = s.step()
	check(recast.any(func(e): return e.type == &"refused" and e.get("reason") == &"cooldown"), "cooldown refused idle recast")
	var other: int = s.join("b").actor_id
	var held := cmd.duplicate()
	held.merge({"seq":1,"guard":true,"attack_held":true,"move":[0,0],"action":""},true)
	check(s.submit(other,held).ok, "held intent")
	for i in 15:
		s.step()
	check(s.sim.hunters[other].guarding, "guard lasts through tick fifteen")
	s.step()
	check(not s.sim.hunters[other].guarding and not s.members[other].input.attack_held,"stale held input released")
	var responses := []
	for seq in range(2,19):
		held.seq = seq
		responses.append(s.submit(other,held).ok)
	check(responses.slice(0,16).all(func(accepted):return accepted) and not responses[16],"bounded delayed burst with per-actor rate limit")
	var stable_snapshot: Dictionary = s.snapshot()
	s.step()
	check(stable_snapshot.tick < s.snapshot().tick,"snapshot independent of later step")
	var world = load("res://simulation/world_rules.gd")
	var stop: Vector2 = world.sweep(Vector2.ZERO, Vector2(10,0), 0.5, 20,[{"centre":Vector2(4,0),"radius":1}])
	check(stop.x <= 2.501 and stop.x > 2.49, "swept obstacle")
	check(world.sweep(Vector2.ZERO,Vector2(100,0),0.5,20,[]).length() <= 19.501,"boundary")
	var rim: Vector2 = world.sweep(Vector2(0,8),Vector2(20,0),0.5,10,[])
	check(is_equal_approx(rim.y,8) and rim.x > 5.0,"boundary sweep preserves travel direction")
	s.disconnect_actor(id)
	check(not s.submit(id,cmd).ok, "disconnected")
	id = s.join("a").actor_id
	cmd.seq = 1
	check(s.submit(id,cmd).ok, "fresh connection sequence")
	return moving_body_cases(script)

func moving_body_cases(script: Script) -> bool:
	var s = script.new({"obstacles":[]})
	var id: int = s.join("contact").actor_id
	var h = s.sim.hunters[id]
	var m = s.sim.monster
	h.pos = Vector2(0,1.96)
	m.aware = true
	m.state = &"approach"
	s.step()
	check(m.pos.distance_to(h.pos) >= 1.94999,"moving monster respects stationary hunter")

	m.paused = true
	h.pos = Vector2(-3,0)
	m.pos = Vector2.ZERO
	h.aether = h.kit.ultimate.aether_max
	var cmd := {"seq":1,"action":"ultimate","aim":[1,0],"move":[0,0],"guard":false,"attack_held":false}
	s.submit(id,cmd)
	s.step()
	m.paused = false
	m.aware = true
	m.attack = &"charge"
	m.attack_data = m.data.attacks.charge.duplicate()
	m.attack_data.speed = 7.0
	m.facing = Vector2.RIGHT
	m.state = &"active"
	m.state_until = 1000
	var crossed := false
	for i in 26:
		s.step()
		crossed = crossed or h.pos.distance_to(m.pos) < 0.3
	check(crossed,"vault crosses monster during flight")
	check(m.pos.distance_to(h.ult_target) < 0.2, "charging monster reached the planned landing")
	var impact: Array = s.step()
	check(impact.any(func(e): return e.type == &"strike"),"landing occurs on actual strike tick")
	check(h.pos.distance_to(m.pos) >= 1.94999,"moving monster cannot occupy actual landing")
	for event in impact:
		if event.type == &"strike":
			check(event.shape.centre.is_equal_approx(h.pos),"strike uses corrected landing")
	var world = load("res://simulation/world_rules.gd")
	var trapped := Vector2(1.8,0)
	var wall := [{"centre":Vector2(2.85,0),"radius":0.55}]
	var corrected: Vector2 = world.landing_contact(trapped,{"centre":Vector2.ZERO,"radius":1.5},
		0.45,24.0,wall,Vector2.RIGHT)
	check(corrected.length() >= 1.95 and corrected.distance_to(wall[0].centre) >= 1.0,
		"landing correction around scenery")

	var d = script.new({"obstacles":[]})
	var who: int = d.join("edge").actor_id
	d.sim.monster.paused = true
	cmd.merge({"seq":1,"action":"dodge","move":[1,0],"aim":[0,0]},true)
	d.submit(who,cmd)
	cmd.merge({"seq":2,"action":"","move":[-1,0]},true)
	d.submit(who,cmd)
	d.step()
	var before: Vector2 = d.sim.hunters[who].pos
	d.step()
	check(d.sim.hunters[who].pos.x > before.x, "dodge follows original edge direction")
	for downed in [false,true]:
		if not charge_contacts(script,downed):
			return false
	return true

func charge_contacts(script: Script, downed: bool) -> bool:
	var s = script.new({"obstacles":[{"centre":Vector2(11,0),"radius":1.0}]})
	var front = s.sim.hunters[s.join("front").actor_id]
	var rear = s.sim.hunters[s.join("rear").actor_id]
	front.pos = Vector2(2.1,0)
	rear.pos = Vector2(7,0)
	if downed:
		front.state = &"downed"
		front.downed_until = 1000
	var monster = s.sim.monster
	monster.aware = true
	monster.attack = &"charge"
	monster.attack_data = monster.data.attacks.charge.duplicate()
	monster.state = &"active"
	monster.state_until = 1000
	monster.facing = Vector2.RIGHT
	s.step()
	check(monster.state == &"active","front body cannot end active charge (downed=%s)" % downed)
	var separated := true
	for i in 50:
		s.step()
		for h in [front,rear]:
			separated = separated and monster.pos.distance_to(h.pos) >= 1.94999
		if monster.state != &"active":
			break
	check(separated,"charge maintains grounded separation")
	check(rear.hp < rear.max_hp,"charge reaches teammate behind front hunter")
	check(front.hp == front.max_hp if downed else front.hp < front.max_hp,"only living front hunter takes damage")
	check(monster.state == &"recover" and absf(monster.pos.x - 8.5) < 0.001,"terrain ends charge")
	return true
