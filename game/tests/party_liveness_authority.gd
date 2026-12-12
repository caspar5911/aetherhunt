extends "res://network/authority_server.gd"

func _physics_process(delta:float)->bool:
	var result:=super._physics_process(delta)
	if session.tick%3==0 and not session.members.is_empty():
		var audit:={tick=session.tick,peers=peers.size(),members={}}
		for actor in session.members:
			var m:Dictionary=session.members[actor]
			audit.members[str(actor)]={connected=m.connected,input=m.input,actions=m.actions.size(),seq=m.seq}
		print("AUDIT ",JSON.stringify(audit))
	return result
