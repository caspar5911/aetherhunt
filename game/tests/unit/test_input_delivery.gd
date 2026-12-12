extends "res://tests/test_case.gd"
const Session:=preload("res://network/authority_session.gd")

func _journal(sequence:int=1)->RefCounted:
	if not ResourceLoader.exists("res://network/input_delivery.gd"):
		check(false,"ordered input delivery exists")
		return null
	return load("res://network/input_delivery.gd").new(sequence)

func _command(sequence:int,action:String="",aim:Array=[0,0])->Dictionary:
	return {seq=sequence,move=[0,0],aim=aim,action=action,guard=false,attack_held=false,revive=false}

func _accept_at(tick:int,observed:Array=[])->Callable:
	return func(command:Dictionary)->Dictionary:
		observed.append(command.duplicate(true))
		return {ok=true,seq=command.seq,tick=tick}

func test_newer_movement_waits_for_missing_aimed_skill()->void:
	var delivery:=_journal()
	if delivery==null:return
	var seen:Array=[]
	var later:=_command(2);later.move=[0,1]
	check_eq(delivery.push(later,0).get("status"),"queued","later movement waits")
	check_eq(delivery.consume(_accept_at(0,seen),0).get("applied"),false,"a gap cannot submit newer state")
	check_eq(seen.size(),0,"no authority call before the missing edge")
	check_eq(delivery.push(_command(1,"skill_1",[1,0]),0).get("status"),"queued","missing skill admitted")
	check(delivery.consume(_accept_at(1,seen),1).get("applied",false),"contiguous first skill submits")
	check(delivery.consume(_accept_at(2,seen),2).get("applied",false),"movement submits next")
	check_eq(seen.map(func(c):return c.seq),[1,2],"delivery order is command order")
	check_eq(seen[0].action,"skill_1","movement cannot consume a skill edge")
	check_eq(seen[0].aim,[1,0],"original aimed direction retained")
	check_eq(delivery.next_seq,3,"next sequence follows contiguous consumption")

func test_duplicate_pending_and_cached_reply_are_idempotent()->void:
	var delivery:=_journal()
	if delivery==null:return
	var seen:Array=[]
	var command:=_command(1,"skill_1",[0,-1])
	for repeat in 10:check_eq(delivery.push(command,0).get("status"),"queued","identical pending retry")
	check_eq(delivery.pending_count(),1,"retries retain one intent")
	check_eq(delivery.reply_count(),0,"queued intent has no premature receipt")
	var consumed:Dictionary=delivery.consume(_accept_at(0,seen),0)
	check(consumed.get("applied",false),"real admission produces a reply")
	consumed.reply.tick=999;consumed.command.aim[0]=.8
	var replay:Dictionary=delivery.push(command,9)
	check_eq(replay.get("status"),"replay","lost reply retry receives cached admission")
	check_eq(replay.get("reply",{}).get("tick"),0,"original reply clock cannot be rewritten")
	replay.reply.seq=50
	check_eq(delivery.push(command,10).get("reply",{}).get("seq"),1,"caller cannot mutate cached replies")
	check_eq(seen.size(),1,"replay never calls authority again")
	check_eq(delivery.pending_count(),0,"consumed edge is not requeued")

func test_changed_intent_cannot_reuse_pending_or_consumed_sequence()->void:
	for consumed in [false,true]:
		var delivery:=_journal()
		if delivery==null:return
		delivery.push(_command(1,"skill_1",[0,-1]),0)
		if consumed:delivery.consume(_accept_at(0),0)
		check_eq(delivery.push(_command(1,"skill_1",[1,0]),1).get("reason"),"conflicting_sequence","same id with another aim refused")
		check_eq(delivery.next_seq,2 if consumed else 1,"conflict cannot consume or rewind sequence")

func test_pending_dictionary_is_immutable_from_caller_and_submitter()->void:
	var delivery:=_journal()
	if delivery==null:return
	var command:=_command(1,"skill_1",[0,-1])
	delivery.push(command,0)
	command.aim[0]=1;command.action="ultimate"
	var seen:Array=[]
	var apply:=func(c:Dictionary)->Dictionary:
		seen.append(c.duplicate(true));c.aim[0]=.5
		return {ok=true,seq=c.seq,tick=0}
	var consumed:Dictionary=delivery.consume(apply,0)
	check_eq(seen[0].aim,[0,-1],"queued nested values are detached from caller")
	check_eq(consumed.get("command",{}).get("action"),"skill_1","action retained")
	check_eq(consumed.get("command",{}).get("aim"),[0,-1],"authority callback cannot rewrite journal identity")
	check_eq(delivery.push(_command(1,"skill_1",[0,-1]),1).get("status"),"replay","original payload still matches cache")

func test_queue_and_sequence_lookahead_are_bounded()->void:
	var delivery:=_journal()
	if delivery==null:return
	for sequence in range(1,33):check(delivery.push(_command(sequence),0).get("ok",false),"bounded pending input accepted")
	check_eq(delivery.pending_count(),32,"maximum queued intents")
	check_eq(delivery.push(_command(33),0).get("reason"),"delivery_window","sequence outside window refused")
	check_eq(delivery.pending_count(),32,"rejection cannot grow storage")
	check_eq(delivery.push(_command(32),0).get("status"),"queued","duplicate at capacity remains idempotent")
	check(delivery.consume(_accept_at(0),0).get("applied",false),"oldest consumes")
	check(delivery.push(_command(33),1).get("ok",false),"window advances with actual consumption")
	check_eq(delivery.pending_count(),32,"sliding window retains its bound")

func test_replay_cache_eviction_is_bounded_and_never_resubmits_old_edges()->void:
	var delivery:=_journal()
	if delivery==null:return
	var seen:Array=[]
	for sequence in range(1,133):
		delivery.push(_command(sequence),sequence-1)
		check(delivery.consume(_accept_at(sequence-1,seen),sequence-1).get("applied",false),"contiguous intent applied")
	check_eq(delivery.reply_count(),128,"finite replay cache")
	check_eq(delivery.next_seq,133,"cache eviction cannot rewind sequence")
	check_eq(delivery.push(_command(1),132).get("reason"),"old_sequence","evicted edge cannot execute again")
	check_eq(delivery.push(_command(5),132).get("reply",{}).get("tick"),4,"oldest retained reply remains exact")
	check_eq(seen.size(),132,"replay lookup cannot call authority")

func test_packet_burst_cannot_consume_more_than_once_per_authority_tick()->void:
	var delivery:=_journal()
	if delivery==null:return
	var seen:Array=[]
	delivery.push(_command(1),0);delivery.push(_command(2),0)
	check(delivery.consume(_accept_at(0,seen),0).get("applied",false),"one tick consumes one")
	for retry in 10:check_eq(delivery.consume(_accept_at(0,seen),0).get("applied"),false,"repeated drain cannot advance input")
	check_eq(seen.size(),1,"no packet-driven simulation burst")
	check(delivery.consume(_accept_at(1,seen),1).get("applied",false),"next authority tick consumes next")

func test_duplicate_retry_cannot_refresh_missing_input_age()->void:
	var delivery:=_journal()
	if delivery==null:return
	delivery.push(_command(2,"skill_1"),0)
	for tick in [5,10,15]:check(delivery.push(_command(2,"skill_1"),tick).get("ok",false),"retry through age15")
	check_eq(delivery.consume(_accept_at(15),15).get("applied"),false,"still waits for actual missing predecessor")
	check_eq(delivery.consume(_accept_at(16),16).get("reason"),"delivery_expired","gap expires on tick16")
	check_eq(delivery.pending_count(),0,"expired skill discarded")
	check_eq(delivery.push(_command(1),16).get("reason"),"delivery_expired","late repair cannot resurrect stale skill")

func test_age15_command_is_valid_but_age16_backlog_fails_closed()->void:
	for age in [15,16]:
		var delivery:=_journal()
		if delivery==null:return
		delivery.push(_command(1,"skill_1"),0)
		var seen:Array=[]
		var result:Dictionary=delivery.consume(_accept_at(age,seen),age)
		check_eq(result.get("applied",false),age==15,"exact stale-input boundary")
		check_eq(seen.size(),1 if age==15 else 0,"expired skill never reaches authority")

func test_rate_backpressure_retains_head_sequence_and_original_age()->void:
	var delivery:=_journal()
	if delivery==null:return
	delivery.push(_command(1,"skill_1"),0)
	var result:Dictionary=delivery.consume(func(_c):return {ok=false,reason="rate"},0)
	check(result.get("ok",false) and not result.get("applied",true),"rate is bounded backpressure")
	check_eq(delivery.next_seq,1,"rate rejection cannot skip a sequence")
	check_eq(delivery.reply_count(),0,"rate has no success receipt")
	check(delivery.consume(_accept_at(1),1).get("applied",false),"same head retries on next tick")
	var stalled:=_journal()
	stalled.push(_command(1,"skill_1"),0)
	stalled.consume(func(_c):return {ok=false,reason="rate"},0)
	check_eq(stalled.consume(_accept_at(16),16).get("reason"),"delivery_expired","backpressure cannot extend stale lifetime")

func test_strict_command_boundary_refuses_authority_claims_and_nonfinite_aim()->void:
	var delivery:=_journal()
	if delivery==null:return
	var forged:=_command(1);forged.reward=999
	var nan_aim:=_command(1);nan_aim.aim=[NAN,0]
	var fraction:=_command(1);fraction.seq=1.5
	for command in [forged,nan_aim,fraction,_command(0),_command(2147483648),_command(1,"heal")]:
		check_eq(delivery.push(command,0).get("reason"),"invalid_command","malformed/forged command refused")
	check_eq(delivery.pending_count(),0,"invalid input retains no state")
	check_eq(delivery.next_seq,1,"invalid command cannot consume sequence")

func test_resume_and_counter_exhaustion_never_restart_sequence()->void:
	var delivery:=_journal(8)
	if delivery==null:return
	check_eq(delivery.push(_command(7),0).get("reason"),"old_sequence","previous connection sequence refused")
	delivery.push(_command(9),0);delivery.push(_command(8),0)
	check_eq(delivery.consume(_accept_at(0),0).get("reply",{}).get("seq"),8,"resume begins at trusted next sequence")
	var last:=_journal(2147483647)
	last.push(_command(2147483647),0)
	check(last.consume(_accept_at(0),0).get("applied",false),"last valid sequence can consume")
	check_eq(last.next_seq,2147483648,"counter does not wrap to a usable old id")
	check_eq(last.push(_command(2147483648),1).get("reason"),"invalid_command","exhausted sequence cannot submit")
	for initial in [0,-1,2147483648]:check_eq(_journal(initial).push(_command(1),0).get("reason"),"invalid_delivery","invalid resume seed fails closed")

func test_retired_journal_cannot_reach_rebound_actor()->void:
	var delivery:=_journal()
	if delivery==null:return
	var session:=Session.new({mode="field",party_size=1})
	session.join("owner");session.set_ready(1,true)
	delivery.push(_command(1),session.tick)
	delivery.consume(func(c):return session.submit(1,c),session.tick);session.step()
	delivery.push(_command(2,"skill_1"),session.tick)
	delivery.retire();session.suspend_actor(1)
	var rebound:=session.join("owner")
	check(rebound.ok and rebound.resumed and rebound.next_seq==2,"same actor retains admitted sequence")
	check_eq(delivery.pending_count(),0,"retirement drops unconsumed action")
	check_eq(delivery.reply_count(),0,"retirement drops old socket receipts")
	check_eq(delivery.push(_command(2),session.tick).get("reason"),"connection_expired","old delivery rejects new binding input")
	check_eq(delivery.consume(func(c):return session.submit(1,c),session.tick).get("reason"),"connection_expired","old drain cannot operate on rebound actor")
	check(session.members[1].connected and session.members[1].seq==1,"rebound actor is untouched")
	var fresh:=_journal(rebound.next_seq)
	fresh.push(_command(2),session.tick)
	check(fresh.consume(func(c):return session.submit(1,c),session.tick).get("applied",false),"fresh binding accepts retained next sequence")

func test_authority_failure_or_invalid_receipt_never_creates_success_cache()->void:
	for invalid in [{ok=false,reason="invalid_command"},{ok=true,seq=2,tick=0},{ok=true,seq=1,tick=100}]:
		var delivery:=_journal()
		if delivery==null:return
		delivery.push(_command(1),0)
		check(not delivery.consume(func(_c):return invalid,0).get("ok",true),"failed or mismatched admission fails closed")
		check_eq(delivery.next_seq,1,"failure cannot consume journal sequence")
		check_eq(delivery.reply_count(),0,"no fabricated success receipt")
