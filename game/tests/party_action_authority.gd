extends "res://network/authority_enet_server.gd"
## Measurement fixture: the exact applied action, its original aim, the wall time
## the authority applied it and the authored outcome of that real Session.step.
func _command_applied(actor:int,command:Dictionary,events:Array)->void:
	if String(command.action)=="":return
	var outcome:Array=[]
	for event:Dictionary in events:
		if int(event.get("hunter",-1))==actor and String(event.get("type","")) in ["move_started","dodged_start","refused","mark_placed","strike"]:
			outcome.append(String(event.type)+("" if not event.has("reason") else ":"+String(event.reason)))
	# A press during a swing is authored input buffering: it plays on a later step.
	var hunter:RefCounted=session.sim.hunters.get(actor)
	if outcome.is_empty() and hunter!=null and String(hunter.queued)==String(command.action):outcome.append("queued")
	# Authored rule (hunter_combat.gd): a skill pressed during another move's wind-up/dash is ignored without an event.
	if outcome.is_empty() and hunter!=null and String(hunter.state)!="idle":outcome.append("ignored_busy")
	print("ACTION ",JSON.stringify({actor=actor,seq=int(command.seq),action=String(command.action),aim=command.aim,
		at=Time.get_unix_time_from_system(),outcome=outcome}))
