extends "res://network/authority_enet_server.gd"
## Measurement fixture: the exact applied action, its original aim, the wall time
## the authority applied it and the authored outcome of that real Session.step.
var _state_before:={}
var _in_camp_before:={}

func _physics_process(delta:float)->bool:
	_state_before={}
	for id in session.sim.hunters:
		_state_before[id]=String(session.sim.hunters[id].state)
		_in_camp_before[id]=session.world.in_camp(session.sim.hunters[id].pos)
	return super._physics_process(delta)

func _command_applied(actor:int,command:Dictionary,events:Array)->void:
	if String(command.action)=="":return
	var outcome:Array=[]
	for event:Dictionary in events:
		if int(event.get("hunter",-1))==actor and String(event.get("type","")) in ["move_started","dodged_start","refused","mark_placed","strike"]:
			outcome.append(String(event.type)+("" if not event.has("reason") else ":"+String(event.reason)))
	# A press during a swing is authored input buffering: it plays on a later step.
	var hunter:RefCounted=session.sim.hunters.get(actor)
	if outcome.is_empty() and hunter!=null and String(hunter.queued)==String(command.action):outcome.append("queued")
	# Authored rule (hunt_sim.gd): camp is a safe zone; only dodge acts there.
	if outcome.is_empty() and _in_camp_before.get(actor,false) and String(command.action)!="dodge":outcome.append("camp_safe")
	# Authored rule (hunter_combat.gd): a skill pressed during another move's wind-up/dash is ignored without an event.
	if outcome.is_empty() and hunter!=null and (String(hunter.state)!="idle" or _state_before.get(actor,"idle")!="idle"):
		outcome.append("ignored_busy:"+String(_state_before.get(actor,"")))
	var detail:={}
	if outcome.is_empty() and hunter!=null:
		detail={before=_state_before.get(actor,""),after=String(hunter.state),queued=String(hunter.queued),tick=session.tick,
			actor_events=events.filter(func(e):return int(e.get("hunter",-1))==actor).map(func(e):return String(e.type))}
	print("ACTION ",JSON.stringify({actor=actor,seq=int(command.seq),action=String(command.action),aim=command.aim,
		at=Time.get_unix_time_from_system(),outcome=outcome,detail=detail}))
