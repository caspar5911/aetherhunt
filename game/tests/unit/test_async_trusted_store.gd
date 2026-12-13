extends "res://tests/test_case.gd"
## RPG-10: the authority's trusted saves never block its tick. A worker thread serves the service; callers retry the
## identical request and collect its answer, so nothing is sent twice and a single-use ticket is redeemed once.
const Async := preload("res://network/async_trusted_store.gd")
const Session := preload("res://network/authority_session.gd")
const Rules := preload("res://simulation/progression_rules.gd")

## The trusted service in memory, with an optional reply delay. Thread-safe: the worker calls it.
class FakeService extends RefCounted:
	var port := 40000
	var token := "x".repeat(40)
	var deadline_ms := 0
	var delay_ms := 0
	var profiles := {}
	var calls: Array = []
	var redeemed := {}
	var mutex := Mutex.new()
	func request(method: String, args: Dictionary) -> Dictionary:
		mutex.lock();calls.append([method, args.duplicate(true)]);var wait := delay_ms;mutex.unlock()
		if wait > 0: OS.delay_msec(wait)
		mutex.lock()
		var reply: Dictionary
		match method:
			"profile": reply = {ok = true, profile = profiles[args.owner].duplicate(true) if profiles.has(args.owner) else null}
			"commit":
				profiles[args.owner] = args.profile.duplicate(true)
				reply = {ok = true, receipt = args.receipt.duplicate(true)}
			"redeem":
				if redeemed.has(args.ticket): reply = Rules.fail("trusted_request_rejected")
				else:
					redeemed[args.ticket] = true
					reply = {ok = true, owner = "owner-" + String(args.ticket)}
		mutex.unlock()
		return reply
	func count(method: String) -> int:
		mutex.lock();var n := calls.filter(func(c): return c[0] == method).size();mutex.unlock()
		return n

## Polls the identical request until it is answered (bounded); each poll is what an authority tick does.
func settle(call: Callable, limit_ms: int = 3000) -> Dictionary:
	var deadline := Time.get_ticks_msec() + limit_ms
	var r: Dictionary = call.call()
	while not r.ok and r.reason == Async.PENDING and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
		r = call.call()
	return r

func test_a_request_is_answered_later_and_sent_once() -> void:
	var service := FakeService.new();service.delay_ms = 30
	var store := Async.new(service)
	var started := Time.get_ticks_msec()
	var first: Dictionary = store.request("redeem", {ticket = "t1", scope = "s"}, "peer-1")
	check(not first.ok and first.reason == Async.PENDING, "a slow answer is not waited for")
	check(Time.get_ticks_msec() - started < Async.JOIN_WAIT_MS + 10, "a join-time call blocks at most the short join wait")
	var done := settle(func(): return store.request("redeem", {ticket = "t1", scope = "s"}, "peer-1"))
	check(done.ok and done.owner == "owner-t1", "the identical retry collects the answer")
	check(service.count("redeem") == 1, "a single-use ticket is redeemed once however often the caller polls")
	check(service.deadline_ms == Async.DEADLINE_MS, "the worker's waits use the long deadline")
	store.stop()

func test_a_healthy_service_answers_a_join_in_the_same_call() -> void:
	var service := FakeService.new()
	var store := Async.new(service)
	var answer: Dictionary = store.request("redeem", {ticket = "t9", scope = "s"}, "peer-9")
	check(answer.ok and answer.owner == "owner-t9", "no client round trip when the service is fast")
	var p := Rules.fresh("combat-owner")
	var started := Time.get_ticks_msec()
	service.delay_ms = 40
	var save: Dictionary = store.request("commit", {owner = "combat-owner", op = "o", type = "field_kill", payload = {}, expected = 0, profile = p, receipt = {}})
	check(not save.ok and save.reason == Async.PENDING and Time.get_ticks_msec() - started < 10, "a combat save never waits")
	store.stop()

func test_another_holder_never_collects_the_answer() -> void:
	var service := FakeService.new();service.delay_ms = 20
	var store := Async.new(service)
	store.request("redeem", {ticket = "t2", scope = "s"}, "peer-1")
	var thief := settle(func(): return store.request("redeem", {ticket = "t2", scope = "s"}, "peer-2"))
	var owner := settle(func(): return store.request("redeem", {ticket = "t2", scope = "s"}, "peer-1"))
	check(owner.ok, "the connection that asked first gets the owner")
	check(not thief.ok, "a second connection with the same ticket is refused as a replay")
	store.stop()

func test_requests_are_served_in_order() -> void:
	var service := FakeService.new();service.delay_ms = Async.JOIN_WAIT_MS + 10
	var store := Async.new(service)
	for i in 5: store.request("profile", {owner = "o%d" % i})
	settle(func(): return store.request("profile", {owner = "o4"}))
	var owners: Array = service.calls.slice(0, 5).map(func(c): return c[1].owner)
	check(owners == ["o0", "o1", "o2", "o3", "o4"], "one worker serves requests oldest first: " + str(owners))
	store.stop()

func make_field(service: FakeService) -> RefCounted:
	return Session.new({mode = "field", party_size = 2, hunt_id = "async-hunt-1", progression_store = Async.new(service)})

func join_until_settled(session: RefCounted, owner: String) -> Array:
	var answers: Array = []
	var deadline := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline:
		var r: Dictionary = session.join(owner)
		answers.append(r.get("reason", "joined") if not r.ok else "joined")
		if r.ok or r.reason != "progression_busy": break
		session.step();OS.delay_msec(1)
	return answers

func test_a_join_answers_busy_until_its_saves_land() -> void:
	var service := FakeService.new();service.delay_ms = 25
	var session := make_field(service)
	var answers := join_until_settled(session, "async-a")
	check(answers[-1] == "joined", "the member is admitted once the profile and begin saves land: " + str(answers))
	check(answers.size() > 1 and answers.slice(0, -1).all(func(a): return a == "progression_busy"), "until then the answer is busy")
	check(service.count("profile") == 1 and service.count("commit") == 1, "the profile is loaded once and the hunt begins once")
	check(service.profiles["async-a"].active == "async-hunt-1", "the begin save is durable")
	session.progression_store.stop()

func test_a_joiner_that_never_returns_has_its_scope_closed() -> void:
	var service := FakeService.new();service.delay_ms = Async.JOIN_WAIT_MS + 10 # (so the begin is still in flight)
	var session := make_field(service)
	var r: Dictionary = session.join("async-b")
	var deadline := Time.get_ticks_msec() + 3000
	while (r.ok or r.reason == "progression_busy") and not session.joining.has("async-b") and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1);r = session.join("async-b")
	check(session.joining.has("async-b"), "a begin in flight is remembered for the next attempt")
	while service.count("commit") < 1 and Time.get_ticks_msec() < deadline: OS.delay_msec(1)
	for t in Session.JOINING_TICKS + 2: session.step()
	check(not session.joining.has("async-b"), "the abandoned join is given up")
	deadline = Time.get_ticks_msec() + 3000
	while service.profiles.get("async-b", {}).get("active", "x") != "" and Time.get_ticks_msec() < deadline:
		session.step();OS.delay_msec(1)
	check(service.profiles["async-b"].active == "", "its begun scope is closed through the retired-save drain")
	check(not service.profiles["async-b"].hunts.get("async-hunt-1", {}).is_empty(), "the visit stays recorded, so it cannot be replayed")
	session.progression_store.stop()

func test_a_combat_save_lands_on_the_tick_after_its_reply() -> void:
	var service := FakeService.new()
	var session := make_field(service)
	var answers := join_until_settled(session, "async-c")
	check(answers[-1] == "joined", "member admitted")
	if answers[-1] != "joined": return
	var member: Dictionary = session.members.values()[0]
	# (a real field defeat save: it must not wait for the 120-tick retry)
	var spawn: Dictionary = preload("res://content/field_content.gd").spawn(1)
	member.progression.enqueue("kill:1:1","field_kill",{hunt="async-hunt-1",spawn=1,generation=1,species=String(spawn.species)})
	var start: int = session.tick
	var deadline := Time.get_ticks_msec() + 3000
	while not member.progression.pending.is_empty() and Time.get_ticks_msec() < deadline:
		session.step();OS.delay_msec(1)
	check(member.progression.pending.is_empty(), "the save settles")
	check(session.tick - start < 120, "within a few ticks, not the old 120-tick cadence (%d ticks)" % (session.tick - start))
	session.progression_store.stop()

func test_a_pending_request_is_waited_for_only_once() -> void:
	var service := FakeService.new();service.delay_ms = 200
	var store := Async.new(service)
	var p := Rules.fresh("slow-begin")
	var args := {owner = "slow-begin", op = "b", type = "begin", payload = {}, expected = 0, profile = p, receipt = {}}
	store.request("commit", args) # (queues it and spends at most the join wait)
	var started := Time.get_ticks_usec()
	for i in 10: store.request("commit", args)
	check(Time.get_ticks_usec() - started < 2000, "re-polls of a pending begin return at once (%d us for 10)" % (Time.get_ticks_usec() - started))
	store.stop()

func test_join_waits_in_one_frame_share_one_budget() -> void:
	var service := FakeService.new();service.delay_ms = 200
	var store := Async.new(service)
	var started := Time.get_ticks_msec()
	for i in 4: store.request("redeem", {ticket = "frame-%d" % i, scope = "s"}, "peer-%d" % i)
	check(Time.get_ticks_msec() - started <= Async.JOIN_WAIT_MS + 5, "four joins in one frame block at most one join wait (%d ms)" % (Time.get_ticks_msec() - started))
	store.stop()

func test_the_queue_is_bounded() -> void:
	var service := FakeService.new();service.delay_ms = 300
	var store := Async.new(service)
	for i in Async.MAX_QUEUE + 20: store.request("commit", {owner = "o", op = "q%d" % i, type = "field_kill", payload = {}, expected = 0, profile = {}, receipt = {}})
	check(store.backlog() <= Async.MAX_QUEUE + 1, "no more than MAX_QUEUE requests are queued (%d)" % store.backlog())
	store.stop()

func test_draining_a_retired_joiner_never_blocks_a_tick() -> void:
	var service := FakeService.new();service.delay_ms = Async.JOIN_WAIT_MS + 10
	var session := make_field(service)
	var deadline := Time.get_ticks_msec() + 3000
	while not session.joining.has("async-d") and Time.get_ticks_msec() < deadline:
		session.join("async-d");OS.delay_msec(1)
	check(session.joining.has("async-d"), "a begin is in flight")
	service.delay_ms = 400 # (the store turns slow while the joiner is away)
	session.joining["async-d"].tick = session.tick - Session.JOINING_TICKS - 1
	var worst := 0
	for t in 30:
		var at := Time.get_ticks_usec();session.step();worst = maxi(worst, Time.get_ticks_usec() - at)
	check(session.retired_progression.has("async-d") or service.profiles.get("async-d", {}).get("active", "x") == "", "the joiner was retired")
	check(worst < 5000, "no tick waits on the store while it drains (worst %d us)" % worst)
	session.progression_store.stop()

class RefusingAdapter extends RefCounted:
	var error := "trusted_request_rejected"
	var pending := [{}]
	var profile := {active = "x"}
	func abandon(_tick: int) -> void: pass
	func retry() -> bool: return false

func test_a_refused_closing_save_is_not_reported_as_busy() -> void:
	var session := make_field(FakeService.new())
	session.retired_progression["async-e"] = {adapter = RefusingAdapter.new(), tick = 0}
	var r: Dictionary = session.join("async-e")
	check(not r.ok and r.reason == "progression_pending", "a save the service refused needs an operator, not endless retries: " + str(r))
	session.progression_store.stop()
