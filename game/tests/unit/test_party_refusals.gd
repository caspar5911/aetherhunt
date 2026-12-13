extends "res://tests/test_case.gd"
## Party play shows refused presses as solo play does: the authority counts each member's refusals in the snapshot
## (protocol 8) and the member's screen shakes that button red when the count rises.
const Session:=preload("res://network/authority_session.gd")
const Protocol:=preload("res://network/protocol.gd")

func wire(session:RefCounted)->Dictionary:return JSON.parse_string(JSON.stringify(session.snapshot()))

func active_field()->RefCounted:
	var session:=Session.new({mode="field",party_size=1})
	var joined:Dictionary=session.join("refusal-a")
	session.set_ready(int(joined.actor_id),true)
	session.step()
	return session

func mine(state:Dictionary)->Dictionary:return state.hunters.filter(func(h):return int(h.id)==1)[0]

func test_a_press_refused_in_camp_reaches_the_snapshot()->void:
	var session:=active_field()
	var before:Dictionary=mine(wire(session)).denied
	check(int(before.n)==0 and before.action=="" and before.reason=="","no refusals yet: "+str(before))
	check(session.submit(1,{seq=1,move=[0,0],aim=[0,0],guard=false,attack_held=false,action="skill_1"}).ok,"the press is accepted as input")
	session.step()
	var state:=wire(session)
	var denied:Dictionary=mine(state).denied
	check(int(denied.n)==1 and denied.action=="skill_1" and denied.reason=="camp","the camp refusal is counted with its action and reason: "+str(denied))
	check(Protocol.valid_snapshot(state),"a snapshot with refusals validates")

func test_malformed_refusals_are_refused()->void:
	var state:=wire(active_field())
	for bad in [{"n":-1,"action":"","reason":""},{"n":0,"action":""},{"n":0,"action":"","reason":"","extra":1},"skill_1"]:
		var copy:Dictionary=state.duplicate(true)
		copy.hunters[0].denied=bad
		check(not Protocol.valid_snapshot(copy),"refused: "+str(bad))
	var missing:Dictionary=state.duplicate(true)
	missing.hunters[0].erase("denied")
	check(not Protocol.valid_snapshot(missing),"a hunter without the refusal record is refused (protocol 8)")
	check_eq(Protocol.VERSION,"8","the protocol version says hunters carry refusals")

func test_only_new_refusals_of_this_member_are_shown()->void:
	var Feedback:=preload("res://client/party/refusal_feedback.gd")
	var state:={hunters=[{id=1,denied={n=4,action="skill_1",reason="camp"}}]}
	var shown:Array=Feedback.newly_denied(state,1,-1)
	check_eq(shown,["",4],"the first snapshot sets the baseline: an old refusal is not replayed")
	check_eq(Feedback.newly_denied(state,1,4),["",4],"the same count shows nothing")
	state.hunters[0].denied={n=5,action="dodge",reason="no_charges"}
	check_eq(Feedback.newly_denied(state,1,4),["dodge",5],"a new refusal names its button")
	state.hunters.append({id=2,denied={n=9,action="skill_2",reason="cooldown"}})
	check_eq(Feedback.newly_denied(state,1,5),["",5],"another member's refusals are not shown")
	check_eq(Feedback.newly_denied({hunters=[]},1,5),["",5],"no entry for this member: nothing")
