extends "res://network/authority_enet_server.gd"
var retired_inputs_seen:=0
func _retired_packet(_peer:Dictionary,message:Dictionary)->void:
	if message.get("type")=="input":retired_inputs_seen+=1
func _observe_step(_events:Array)->void:
	if session.tick%3==0 and not session.members.is_empty():
		var active:bool=peers.any(func(p):return p.retired and p.connection.is_active() and p.connection.get_state()==ENetPacketPeer.STATE_CONNECTED)
		var audit:={tick=session.tick,peers=peers.size(),members={},retired_active=active,retired_inputs_seen=retired_inputs_seen}
		for actor in session.members:
			var m:Dictionary=session.members[actor]
			audit.members[str(actor)]={connected=m.connected,input=m.input,actions=m.actions.size(),seq=m.seq}
		print("AUDIT ",JSON.stringify(audit))
