extends SceneTree
const Rules := preload("res://simulation/progression_rules.gd")
var failed := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL "+label)

## The trusted store gives each request 100ms so the authority tick never blocks, then backs off for 2s.
## A real client retries the exact same operation; do the same here when (and only when) no ack arrived,
## so a slow shared CI runner cannot fail preparation checks the product would have retried.
func settled(call: Callable) -> Dictionary:
	var deadline := Time.get_ticks_msec()+15000
	var r: Dictionary = call.call()
	while not r.ok and String(r.get("reason","")) in ["trusted_service_no_ack","trusted_service_backoff"] and Time.get_ticks_msec() < deadline:
		print("RETRY ",r.reason)
		OS.delay_msec(250)
		r = call.call()
	return r

func _initialize() -> void:
	var storage := preload("res://network/trusted_progression_store.gd").new()
	var scope := OS.get_environment("AETHERHUNT_HUNT_SCOPE")
	var ticket := OS.get_environment("AETHERHUNT_FIXTURE_TICKET")
	var redeemed: Dictionary = storage.request("redeem",{"ticket":ticket,"scope":scope})
	check(redeemed.ok and redeemed.get("owner") == "fixture-alice","scoped identity redeemed over trusted channel")
	check(not storage.request("redeem",{"ticket":ticket,"scope":scope}).ok,"ticket replay rejected")
	if not redeemed.ok:
		quit(1)
		return
	var session := preload("res://network/authority_session.gd").new({"progression_store":storage,"hunt_id":scope,"obstacles":[]})
	var joined: Dictionary = session.join(redeemed.owner)
	if not joined.ok: print("Join rejection: ",joined)
	check(joined.ok,"trusted profile joined actual authority")
	if not joined.ok:
		quit(1)
		return
	var actor: int = joined.actor_id
	# Deterministic combat fixture: real kit strikes/part breaks/death, stationary paused enemy.
	session.sim.monster.paused = true
	var seq := 0
	for tick in 18000:
		if session.sim.result != &"": break
		session.sim.hunters[actor].pos = Vector2(0,3.0)
		session.sim.hunters[actor].facing = Vector2(0,-1)
		seq += 1
		session.submit(actor,{"seq":seq,"move":[0,0],"aim":[0,0],"guard":false,"attack_held":true,"action":"skill_1" if tick % 360 == 0 else ""})
		session.step()
	check(session.sim.result == &"won","actual authoritative strikes defeat monster")
	var progress: RefCounted = session.members[actor].progression
	# The live adapter deliberately times out quickly and retains an ordered retry queue.
	# Drive real authority retries after combat ends before entering preparation checks.
	# (the authority retries every 120 ticks for as long as the session runs; after a late ack the store client
	# backs off 2 s, so allow several real retries on a slow host)
	var settlement_deadline := Time.get_ticks_msec()+20000
	while not progress.pending.is_empty() and Time.get_ticks_msec()<settlement_deadline:
		session.step()
		OS.delay_msec(5)
	if progress.error != "":print("PERSISTENCE_DIAG ",JSON.stringify({"error":progress.error,"pending_types":progress.pending.map(func(a):return a.type),"wins":progress.profile.wins,"revision":progress.profile.revision}))
	check(progress.pending.is_empty() and progress.error == "" and progress.profile.wins == 1 and progress.profile.inventory.get("bristleback_common",0) == 3,"acknowledged hunt events settle before preparation")

	var r: Dictionary = settled(func():return storage.transact(progress.profile,"online-helm","craft",{"recipe":"bristleback_helm","source":""}))
	check(r.ok,"online craft with shared reducer")
	if r.ok:
		var crafted: Dictionary = r.profile
		r = settled(func():return storage.transact(crafted,"online-equip","equip",{"slot":"helm","item":"fixture-alice:online-helm"}))
		check(r.ok,"online owned equip")
		var loaded: Dictionary = settled(func():return storage.load_owner("fixture-alice"))
		check(loaded.ok and Rules.resolve(loaded.profile,"sword_and_shield").hunter_hp == 162,"online reload changes derived combat")
		var receipt: Dictionary = settled(func():return storage.request("commit",{"owner":"fixture-alice","op":"online-helm","type":"craft","payload":{"recipe":"bristleback_helm","source":""},"expected":0,"profile":{},"receipt":{}}))
		check(receipt.ok and receipt.receipt.operation == "online-helm","trusted exact retry returns original receipt despite stale CAS/derived")
	print("Trusted Godot authority progression: %d failed" % failed)
	quit(0 if failed == 0 else 1)
