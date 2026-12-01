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
	var id: int = s.join("a").actor_id
	var cmd := {"seq":1, "move":[1,0], "guard":false, "attack_held":false, "action":"", "aim":[0,0]}
	for field in ["actor_id","damage","position","reward"]:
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
	cmd.seq = 3
	check(s.submit(id,cmd).ok, "second intent received")
	s.step()
	check(s.sim.hunters[id].cleave_cd.remaining < cooldown, "cooldown prevented repeat cast")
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
	for seq in range(2,7):
		held.seq = seq
		responses.append(s.submit(other,held).ok)
	check(responses == [true,true,true,true,false],"per-actor rate limit")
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
	return true
