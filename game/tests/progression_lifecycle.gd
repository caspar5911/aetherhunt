extends SceneTree
const Rules := preload("res://simulation/progression_rules.gd")
const Session := preload("res://network/authority_session.gd")
class FailingStore extends RefCounted:
	var inner: RefCounted
	var blocked := false
	func _init(store: RefCounted) -> void: inner = store
	func load_owner(owner: String) -> Dictionary: return inner.load_owner(owner)
	func is_asynchronous() -> bool: return inner.has_method("is_asynchronous")
	func transact(p: Dictionary, op: String, type: String, payload: Dictionary) -> Dictionary:
		if blocked and type == "finish": return Rules.fail("fixture_write_failure")
		return inner.transact(p,op,type,payload)
var failed := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL "+label)
func fight(session: RefCounted, actor: int, until_win: bool) -> void:
	session.sim.monster.paused = true
	for tick in 18000:
		if session.sim.result != &"": return
		session.sim.hunters[actor].pos = Vector2(0,3)
		session.sim.hunters[actor].facing = Vector2(0,-1)
		session.submit(actor,{"seq":tick+1,"move":[0,0],"aim":[0,0],"guard":false,"attack_held":true,"action":"skill_1" if tick % 360 == 0 else ""})
		session.step()
		if not until_win and session.members[actor].progression.profile.inventory.get("bristleback_part",0) > 0: return
## Sessions use the asynchronous store, as the dedicated authority does; checks read the service directly.
func join(session: RefCounted, owner: String) -> Dictionary:
	var deadline := Time.get_ticks_msec()+10000
	var r: Dictionary = session.join(owner)
	while not r.ok and r.reason == "progression_busy" and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
		r = session.join(owner)
	return r
## Steps the session (each step collects finished saves) until the condition holds, at most 10 s.
func settle(session: RefCounted, done: Callable) -> void:
	var deadline := Time.get_ticks_msec()+10000
	while not done.call() and Time.get_ticks_msec() < deadline:
		session.step()
		OS.delay_msec(1)
func _initialize() -> void:
	var storage := preload("res://network/trusted_progression_store.gd").new()
	var service := preload("res://network/async_trusted_store.gd").new()
	var mode := OS.get_cmdline_user_args()[0]
	if mode == "disconnect":
		for victory in [false,true]:
			var owner := "fixture-disconnect-win" if victory else "fixture-disconnect-part"
			var failing := FailingStore.new(service)
			var session := Session.new({"progression_store":failing,"hunt_id":owner+"-hunt","obstacles":[]})
			var joined: Dictionary = join(session,owner)
			check(joined.ok,"disconnect fixture admitted")
			if not joined.ok: continue
			failing.blocked = true
			fight(session,int(joined.actor_id),victory)
			var before: Dictionary = storage.load_owner(owner).profile
			check(before.inventory.get("bristleback_part",0) > 0 and before.active != "","actual broken part committed before disconnect")
			session.disconnect_actor(int(joined.actor_id))
			check(not session.members.has(joined.actor_id),"disconnect removes combat actor")
			failing.blocked = false
			settle(session,func():return session.retired_progression.is_empty())
			var p: Dictionary = storage.load_owner(owner).profile
			check(p.active == "" and p.wins == (1 if victory else 0),"disconnected terminal queue retained and retried")
			check(p.inventory.get("bristleback_part",0) >= before.inventory.bristleback_part,"disconnect preserves committed parts")
			var next := Session.new({"progression_store":service,"hunt_id":owner+"-next","obstacles":[]})
			var rejoined: Dictionary = join(next,owner)
			check(rejoined.ok,"new scope admitted after disconnect closure")
			if rejoined.ok:
				next.disconnect_actor(int(rejoined.actor_id))
				settle(next,func():return next.retired_progression.is_empty())
		var ended := Session.new({"progression_store":service,"hunt_id":"ended-scope"})
		ended.sim.result = &"won"
		check(not join(ended,"fixture-late").ok,"terminal simulation rejects late join")
		check(storage.load_owner("fixture-late").profile.revision == 0,"late join commits no begin")
	elif mode == "crash":
		var session := Session.new({"progression_store":service,"hunt_id":"crashed-scope","obstacles":[]})
		var joined: Dictionary = join(session,"fixture-crash")
		check(joined.ok,"crash fixture admitted")
		if joined.ok:
			fight(session,int(joined.actor_id),false)
			var p: Dictionary = storage.load_owner("fixture-crash").profile
			check(p.active == "crashed-scope" and p.inventory.get("bristleback_part",0) > 0,"crash leaves committed begin and actual part")
		# Intentionally exit without disconnect: persisted active state outlives the authority process.
	elif mode == "blocked":
		var before: Dictionary = storage.load_owner("fixture-crash").profile
		var session := Session.new({"progression_store":service,"hunt_id":"new-scope","obstacles":[]})
		check(not join(session,"fixture-crash").ok,"new authority cannot silently close a different active scope")
		check(Rules.canonical(before) == Rules.canonical(storage.load_owner("fixture-crash").profile),"failed join leaves interrupted profile intact")
	elif mode == "admit":
		var p: Dictionary = storage.load_owner("fixture-crash").profile
		check(p.active == "" and p.wins == 0 and p.inventory.get("bristleback_part",0) > 0,"operator closure preserves committed parts without awarding win")
		var session := Session.new({"progression_store":service,"hunt_id":"new-scope","obstacles":[]})
		var joined: Dictionary = join(session,"fixture-crash")
		check(joined.ok,"new process/new scope admitted after explicit recovery (%s)" % str(joined.get("reason", "")))
		if joined.ok:
			session.disconnect_actor(int(joined.actor_id))
			settle(session,func():return session.retired_progression.is_empty())
	service.stop()
	print("Trusted progression lifecycle %s: %d failed" % [mode,failed])
	quit(0 if failed == 0 else 1)
