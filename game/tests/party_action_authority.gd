extends "res://network/authority_enet_server.gd"
## Measurement fixture: the exact applied action, its original aim, the wall time
## the authority applied it and the authored outcome of that real Session.step.
var _state_before:={}
var _in_camp_before:={}
## actor -> {seq, action, tick}: the skill press buffered for that actor, until it plays or is refused.
var _buffered:={}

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
		if int(event.get("hunter",-1))!=actor:continue
		# (a refusal names its own action: a superseded earlier press is not this command's outcome)
		if String(event.get("type",""))=="refused" and String(event.get("action",""))!=String(command.action):continue
		if String(event.get("type","")) in ["move_started","dodged_start","refused","mark_placed","strike"]:
			outcome.append(String(event.type)+("" if not event.has("reason") else ":"+String(event.reason)))
	# A press during a swing is authored input buffering: it plays on a later step.
	var hunter:RefCounted=session.sim.hunters.get(actor)
	if outcome.is_empty() and hunter!=null and String(hunter.queued)==String(command.action):
		outcome.append("queued")
		if String(command.action)!="attack":
			_resolve_buffered(actor,events,true)
			_buffered[actor]={seq=int(command.seq),action=String(command.action),tick=session.tick}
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
		at=Time.get_unix_time_from_system(),tick=session.tick,outcome=outcome,detail=detail}))

## Each buffered skill must later play or report a refusal; print how it resolved.
func _observe_step(events:Array)->void:
	super._observe_step(events)
	if session.tick%60==0:print("STEP ",session.tick)
	for actor in _buffered.keys():_resolve_buffered(actor,events,false)

## (superseded_only: the step that buffered a newer press, where only the older press's refusal counts)
func _resolve_buffered(actor:int,events:Array,superseded_only:bool)->void:
	if not _buffered.has(actor):return
	var entry:Dictionary=_buffered[actor]
	if not superseded_only and entry.tick==session.tick:return
	for event:Dictionary in events:
		if int(event.get("hunter",-1))!=actor:continue
		var kind:=String(event.get("type",""))
		if (kind=="move_started" and not superseded_only) or (kind=="refused" and String(event.get("action",""))==entry.action):
			print("RESOLVED ",JSON.stringify({actor=actor,seq=entry.seq,action=entry.action,tick=session.tick,
				outcome=kind+("" if not event.has("reason") else ":"+String(event.reason))}))
			_buffered.erase(actor)
			return
