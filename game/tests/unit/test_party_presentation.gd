extends "res://tests/test_case.gd"
const Session:=preload("res://network/authority_session.gd")
const Protocol:=preload("res://network/protocol.gd")

func _script(path:String)->Variant:
	check(ResourceLoader.exists(path),"party presentation component exists: "+path)
	return load(path) if ResourceLoader.exists(path) else null

func _session()->RefCounted:
	var s:=Session.new({mode="field",party_size=1})
	s.join("a");s.set_ready(1,true)
	return s

func _wire(s:RefCounted)->Dictionary:return JSON.parse_string(JSON.stringify(s.snapshot()))

func test_wire_carries_real_motion_resources_and_awareness()->void:
	var s:RefCounted=_session()
	var h:RefCounted=s.sim.hunters[1]
	h.resolve=2;h.shield_hp=18;h.shield_until=90;h.state_until=20
	var state:=_wire(s)
	check(state.hunters[0].has("motion"),"wire carries motion phase and guarded resources")
	if not state.hunters[0].has("motion"):return
	check_eq(state.hunters[0].motion.resolve,2,"Resolve is authoritative")
	check_eq(state.hunters[0].motion.until,20,"move phase deadline is authoritative")
	check_eq(state.hunters[0].motion.shield_until,90,"shield deadline is authoritative")
	check(state.creatures[0].monster.has("aware"),"creature awareness is transmitted")
	check(Protocol.valid_snapshot(state),"presentation metadata validates")
	var bad:=state.duplicate(true);bad.hunters[0].motion.facing=[2,0]
	check(not Protocol.valid_snapshot(bad),"malformed motion orientation refused")
	bad=state.duplicate(true);bad.creatures[0].monster.state="teleporting_unicorn"
	check(not Protocol.valid_snapshot(bad),"unsupported field creature state refused before presentation")

func test_read_model_copies_authority_without_advancing_combat_or_rewinding()->void:
	var script:Variant=_script("res://client/party/party_state.gd")
	if script==null:return
	var model:RefCounted=script.new()
	var s:RefCounted=_session()
	s.sim.hunters[1].hp=37;s.sim.hunters[1].resolve=2
	s.sim.creatures[1].hp=30
	var first:=_wire(s)
	check(model.apply_snapshot(first,1),"field wire accepted by read model")
	check_eq(model.creatures.size(),6,"all six creatures present")
	check_near(model.hunters[1].hp,37,.001,"server health displayed exactly")
	check_eq(model.hunters[1].resolve,2,"server Resolve displayed exactly")
	check(not model.events.any(func(e):return e.type==&"part_hit"),"initial/rejoin state never replays historical damage")
	check(not model.has_method("step"),"presentation exposes no combat step")
	var original:RefCounted=model.creatures[1]
	s.step();s.sim.generations[1]=2
	var next:=_wire(s)
	check(model.apply_snapshot(next,1),"new authoritative generation accepted")
	check(model.creatures[1]!=original,"respawn replaces presentation identity")
	check(not model.apply_snapshot(first,1),"old frame rejected")
	check_eq(model.authority_tick,next.tick,"accepted clock never rewinds")
	var invalid:=next.duplicate(true);invalid.tick+=1;invalid.creatures[0].spawn=99
	check(not model.apply_snapshot(invalid,1),"invalid frame cannot partially mutate presentation")
	check_eq(model.creatures.size(),6,"invalid frame keeps the prior roster")

func test_read_model_interpolates_remote_pose_and_predicts_only_legal_movement()->void:
	var script:Variant=_script("res://client/party/party_state.gd")
	if script==null:return
	var model:RefCounted=script.new()
	var s:RefCounted=_session()
	s.sim.hunters[1].pos=Vector2(4,25)
	s.sim.creatures[1].pos=Vector2(4,19)
	model.apply_snapshot(_wire(s),1)
	var predicted:=Vector2(4,25)
	for frame in 120:predicted=model.predict_move(1,predicted,Vector2.UP)
	check(predicted.distance_to(Vector2(4,19))>=1.275-.001,"predicted movement stays outside a live body")
	check(model.world.inside(predicted,.45),"prediction stays inside the world")
	check_eq(model.hunters[1].pos,Vector2(4,25),"prediction cannot overwrite the authoritative pose")
	s.tick+=3;s.sim.hunters[1].pos=Vector2(5,25)
	model.apply_snapshot(_wire(s),1)
	check(model.sample_hunter(1,.5).distance_to(Vector2(4.5,25))<.001,"remote pose interpolates between accepted states")
	check_eq(model.hunters[1].pos,Vector2(5,25),"interpolation cannot alter authoritative state")

func test_invite_requires_bounded_ticket_and_protected_remote_endpoint()->void:
	var script:Variant=_script("res://client/party/party_invite.gd")
	if script==null:return
	var invite:String=script.create("ws://127.0.0.1:43210","loopback-test-0")
	var parsed:Dictionary=script.parse(invite)
	check(parsed.ok and parsed.endpoint=="ws://127.0.0.1:43210" and parsed.ticket=="loopback-test-0","loopback development invite round-trips")
	check(script.parse(script.create("wss://party.example.test/hunt","secret-ticket")).ok,"protected remote invite accepted")
	check(script.create("ws://party.example.test:1234","secret-ticket").is_empty(),"remote plaintext invitation refused")
	check(script.create("wss://user:pass@party.example.test/hunt","secret-ticket").is_empty(),"embedded URL credentials refused")
	check(not script.parse("aetherhunt://party/"+"x".repeat(3000)).ok,"oversized invitation refused before decode")
	check(not script.parse("not-an-invite").ok,"malformed invitation is actionable")
	check(not script.parse("aetherhunt://party/////").ok,"invalid encoded bytes are rejected without decoding as text")

func test_client_exposes_pending_reward_ack_without_inventing_progress()->void:
	var client:=preload("res://network/authority_client.gd").new()
	var rules:=preload("res://simulation/progression_rules.gd")
	var view:Dictionary=rules.view(rules.fresh("owner"))
	check(client.receive_message({type="progress",view=view,saving=true}),"pending reward state is strictly accepted")
	if client.get("progress_saving")==null:return
	check(client.progress_saving,"pending save is visible without an XP grant")
	check_eq(client.profile_view.adventure.xp,0,"pending status never invents XP")
	check(client.receive_message({type="progress",view=view,saving=false}),"same-revision acknowledgement status may settle")
	check(not client.progress_saving,"settled save clears pending status")
