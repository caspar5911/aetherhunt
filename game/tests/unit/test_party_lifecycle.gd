extends "res://tests/test_case.gd"
const Session:=preload("res://network/authority_session.gd")
const Protocol:=preload("res://network/protocol.gd")
const Client:=preload("res://network/authority_client.gd")

func _supported(session:RefCounted)->bool:
	var supported:bool=session.has_method("set_ready") and session.has_method("suspend_actor")
	check(supported,"authority exposes readiness and temporary reservation")
	return supported

func _wire(state:Dictionary)->Dictionary:return JSON.parse_string(JSON.stringify(state))

func test_expected_members_must_all_ready_before_combat()->void:
	var s:=Session.new({mode="field",party_size=2})
	s.join("a");s.join("b")
	check_eq(s.snapshot().phase,"waiting","admission alone cannot start combat")
	check(not s.join("third").ok,"waiting party cannot exceed its configured size")
	if not _supported(s):return
	check(not s.set_ready(1,"true").ok,"readiness is a boolean intent")
	check(s.set_ready(1,true).ok,"first player readies")
	check(s.set_ready(1,true).ok,"repeated readiness is idempotent")
	for frame in 12:s.step()
	check_eq(s.sim.tick,0,"combat waits for the last ready player")
	check(not s.submit(1,{seq=1,move=[0,1],aim=[0,0],action="attack",guard=false,attack_held=true}).ok,"waiting input cannot queue a strike")
	check(s.set_ready(2,true).ok,"last player readies")
	check_eq(s.snapshot().phase,"active","all-ready starts the field")
	check(s.set_ready(2,true).ok,"duplicate final readiness remains idempotent after start")
	s.step()
	check_eq(s.sim.tick,1,"combat advances after readiness")
	check(not s.set_ready(1,false).ok,"running combat cannot be paused by unready")
	var state:=_wire(s.snapshot())
	check(Protocol.valid_snapshot(state),"ready metadata validates on the real wire")
	var bad:=state.duplicate(true);bad.members[0].id=99
	check(not Protocol.valid_snapshot(bad),"member metadata must match actual hunters")
	bad=state.duplicate(true);bad.members[0].connected=false;bad.members[0].reserved_until=bad.tick
	check(not Protocol.valid_snapshot(bad),"expired reservation deadline refused")

func test_transport_loss_rebinds_the_same_vulnerable_actor_without_reset()->void:
	var s:=Session.new({mode="field",party_size=1})
	s.join("owner")
	if not _supported(s):return
	s.set_ready(1,true)
	var h:RefCounted=s.sim.hunters[1]
	h.hp=37;h.aether=12;h.cleave_cd.remaining=9
	s.submit(1,{seq=7,move=[0,1],aim=[0,0],action="attack",guard=true,attack_held=true})
	s.members[1].knockback=Vector2(10,0);s.members[1].dodge_until=100
	s.suspend_actor(1)
	check(s.sim.hunters[1]==h,"transport loss retains the same actor")
	check(not s.members[1].connected,"actor is visibly disconnected")
	check_eq(s.members[1].actions.size(),0,"queued actions cleared")
	check_eq(s.members[1].input.attack_held,false,"held attack cleared")
	check_eq(s.members[1].input.guard,false,"held guard cleared")
	check_eq(s.members[1].dodge_until,0,"transport dodge motion cleared")
	check_eq(s.members[1].knockback,Vector2.ZERO,"transport knockback cleared")
	check(not s.submit(1,{seq=8,move=[0,0],aim=[0,0],action="attack",guard=false,attack_held=false}).ok,"disconnected actor cannot accept commands")
	var hit:Dictionary=h.receive_hit({attack=&"fixture",damage=5,knockback=0},h.pos+Vector2.UP,s.sim.tick)
	check_eq(hit.type,&"hit","reserved actor remains vulnerable")
	check_near(h.hp,32,.001,"disconnect does not grant protection or healing")
	for frame in 2:s.step()
	var hp:float=h.hp;var cd:float=h.cleave_cd.remaining
	var rebound:=s.join("owner","aether_staff")
	check(rebound.ok and rebound.resumed,"fresh trusted owner rebinds its reservation")
	check_eq(rebound.actor_id,1,"actor identity preserved")
	check_eq(rebound.next_seq,8,"sequence continues rather than resetting")
	check(s.sim.hunters[1]==h,"same combat instance survives rebind")
	check_near(h.hp,hp,.001,"no reconnect heal")
	check_near(h.cleave_cd.remaining,cd,.001,"no reconnect cooldown reset")
	check_eq(h.kit.id,&"sword_and_shield","reconnect cannot change kit")
	check(not s.join("owner").ok,"second live connection refused")
	check(Protocol.valid_snapshot(_wire(s.snapshot())),"resumed state validates")

func test_waiting_departure_frees_slot_and_expired_running_reservation_does_not()->void:
	var s:=Session.new({mode="field",party_size=2})
	s.join("a");s.join("b")
	if not _supported(s):return
	s.set_ready(1,true);s.suspend_actor(2)
	check(s.members.has(2),"waiting transport loss also reserves the admitted owner")
	if not s.members.has(2):return
	check(not s.members[2].ready,"waiting transport loss clears readiness")
	check(Protocol.valid_snapshot(_wire(s.snapshot())),"waiting reservation validates")
	var waiting_rejoin:=s.join("b")
	check(waiting_rejoin.ok and waiting_rejoin.resumed and waiting_rejoin.actor_id==2,"waiting owner rebinds the same scope and actor")
	check_eq(s.snapshot().phase,"waiting","waiting rejoin does not auto-ready")
	s.disconnect_actor(2)
	check(not s.members.has(2),"explicit waiting departure frees its slot")
	var replacement:=s.join("c")
	check(replacement.ok,"waiting slot can be refilled before any generation advances")
	check_eq(s.snapshot().phase,"waiting","replacement must ready explicitly")
	s.set_ready(replacement.actor_id,true)
	s.suspend_actor(1)
	var deadline:int=s.members[1].reserved_until
	for frame in deadline-s.tick-1:s.step()
	check(s.members.has(1),"reservation survives until its actual deadline")
	s.step()
	check(not s.members.has(1),"deadline expires the actor")
	check(not s.join("a").ok,"expired owner cannot restart a missed field scope")
	s.disconnect_actor(replacement.actor_id)
	check(s.members.is_empty(),"explicit leave removes immediately")

func test_client_cannot_rewind_ack_snapshot_or_progress()->void:
	var s:=Session.new({mode="field",party_size=1})
	s.join("a")
	if not _supported(s):return
	s.set_ready(1,true)
	var client:=Client.new()
	check(client.receive_message({type="joined",ok=true,actor_id=1,next_seq=8,resumed=true}),"joined authoritative sequence accepted")
	check_eq(client.last_ack,7,"resumed sequence seeds client acknowledgements")
	check(client.receive_message({type="ack",ok=true,seq=10,tick=10}),"new acknowledgement accepted")
	check(not client.receive_message({type="ack",ok=true,seq=8,tick=9}),"old acknowledgement ignored")
	check_eq(client.last_ack,10,"ack never moves backward")
	s.step();var older:=_wire(s.snapshot());s.step();var newer:=_wire(s.snapshot())
	check(client.receive_message({type="snapshot",state=newer}),"new snapshot accepted")
	check(not client.receive_message({type="snapshot",state=older}),"old snapshot ignored")
	check_eq(client.latest_snapshot.tick,newer.tick,"rendered clock cannot rewind")

func test_client_cannot_rewind_trusted_progress_view()->void:
	var rules:=preload("res://simulation/progression_rules.gd")
	var profile:Dictionary=rules.fresh("owner")
	var older:Dictionary=rules.view(profile)
	profile.revision=4
	var newer:Dictionary=rules.view(profile)
	var client:=Client.new()
	check(client.receive_message({type="progress",view=newer,saving=false}),"new trusted progress view accepted")
	check(not client.receive_message({type="progress",view=older,saving=false}),"old trusted progress view ignored")
	check_eq(client.profile_view.revision,4,"visible saved revision never moves backward")

func test_delayed_native_input_burst_is_bounded_without_advancing_combat()->void:
	var session:=Session.new({mode="field",party_size=1})
	session.join("delayed-owner");session.set_ready(1,true)
	var start:Vector2=session.sim.hunters[1].pos
	# Native20Hz plus action edges can arrive together after TCP retransmission.
	for sequence in range(1,17):
		var reply:=session.submit(1,{seq=sequence,move=[0,1],aim=[0,0],action="skill_1" if sequence==5 else "",guard=false,attack_held=true})
		check(reply.ok,"bounded legitimate delayed input %d is admitted" % sequence)
	check_eq(session.sim.tick,0,"a delivery burst cannot advance simulation time")
	check_eq(session.sim.hunters[1].pos,start,"packets alone cannot move the character")
	var excess:={seq=17,move=[0,1],aim=[0,0],action="",guard=false,attack_held=true}
	check_eq(session.submit(1,excess).get("reason"),"rate","flood beyond the bounded burst is still rejected")
	check_eq(session.members[1].seq,16,"rate rejection cannot consume the next sequence")
	check_eq(session.members[1].actions.size(),1,"only the actual action edge is queued once")
	session.step()
	check(session.submit(1,excess).ok,"one authority tick replenishes one admission token")
	check(not session.submit(1,excess).ok,"retrying a consumed sequence cannot duplicate an action")
