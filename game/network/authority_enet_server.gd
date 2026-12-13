extends "res://network/authority_server.gd"
## Same trusted dispatch/session, protected peer bindings and ordered datagram input.
const Link:=preload("res://network/dtls_link.gd")
const Delivery:=preload("res://network/input_delivery.gd")
var link:=Link.new()

func _listen(port:int)->Error:
	var certificate_path:=OS.get_environment("AETHERHUNT_DTLS_CERTIFICATE")
	var key_path:=OS.get_environment("AETHERHUNT_DTLS_KEY")
	var args:=OS.get_cmdline_user_args()
	if args.has("--fixtures"):
		for argument in args:
			if argument.begins_with("--certificate="):certificate_path=argument.trim_prefix("--certificate=")
			if argument.begins_with("--key="):key_path=argument.trim_prefix("--key=")
	if not FileAccess.file_exists(certificate_path) or not FileAccess.file_exists(key_path):
		printerr("Protected authority needs certificate and private key paths")
		return ERR_INVALID_PARAMETER
	var certificate:=X509Certificate.new()
	var key:=CryptoKey.new()
	if certificate.load(certificate_path)!=OK or key.load(key_path)!=OK:return ERR_INVALID_PARAMETER
	return link.listen(port,certificate,key)

func _local_port()->int:return link.get_local_port()

func _binding(connection:ENetPacketPeer)->Dictionary:
	for binding:Dictionary in peers:
		if binding.connection==connection:return binding
	return {}

func _retire_peer(peer:Dictionary)->void:
	if peer.retired:return
	var actor:=int(peer.actor)
	peer.actor=0;peer.retired=true;peer.close_deadline=Time.get_ticks_msec()+CLOSE_GRACE_MS
	if peer.journal!=null:peer.journal.retire();peer.journal=null
	if actor:session.suspend_actor(actor)

func _send_reply(peer:Dictionary,reply:Dictionary,channel:int=0)->void:
	if link.send(peer.connection,reply,channel)!=OK:_retire_peer(peer)

func _process(_delta:float)->bool:
	for event:Dictionary in link.poll():
		if event.type=="connected":
			peers.append({connection=event.peer,actor=0,deadline=Time.get_ticks_msec()+5000,last_seen=Time.get_ticks_msec(),
				retired=false,close_deadline=0,journal=null,peer_closed=false})
			continue
		if event.type=="error":
			for peer:Dictionary in peers:peer.peer_closed=true;_retire_peer(peer)
			continue
		var peer:=_binding(event.peer)
		if peer.is_empty():continue
		if event.type=="disconnected":peer.peer_closed=true;_retire_peer(peer);continue
		if event.type!="packet":continue
		if peer.retired:_retired_packet(peer,event.message);continue
		var data:Dictionary=event.message
		var input:bool=data.get("type")=="input"
		if int(event.channel)!=(1 if input else 0):
			_send_reply(peer,Protocol.reject("invalid_channel"));_retire_peer(peer);continue
		if input and peer.actor!=0 and not peer.get("left",false):
			if not Protocol.keys_exact(data,["type","command"]) or not data.command is Dictionary:
				_send_reply(peer,Protocol.reject("schema"));_retire_peer(peer);continue
			var offered:Dictionary=peer.journal.push(data.command,session.tick)
			if not offered.ok:_send_reply(peer,offered);_retire_peer(peer)
			elif offered.status=="replay":
				var receipt:Dictionary=offered.reply.duplicate(true);receipt.type="ack"
				_send_reply(peer,receipt,1)
			continue
		var response:=super.dispatch(peer,data)
		if response.get("type")=="joined" and response.get("ok")==true:peer.journal=Delivery.new(int(response.next_seq))
		if response.get("type")=="left" and peer.journal!=null:peer.journal.retire();peer.journal=null
		_send_reply(peer,response)
		if response.get("ok")==false and response.get("reason")!="progression_busy":_retire_peer(peer)
	var now:=Time.get_ticks_msec()
	for peer:Dictionary in peers.duplicate():
		if peer.retired:
			if peer.peer_closed or now>=peer.close_deadline:link.close(peer.connection);peers.erase(peer)
		elif (peer.actor==0 and now>=peer.deadline) or (peer.actor!=0 and now-peer.last_seen>=LIVENESS_MS):_retire_peer(peer)
	return false

func _physics_process(_delta:float)->bool:
	_note_tick_gap()
	var applied:Array=[]
	for peer:Dictionary in peers.duplicate():
		if not peer.actor or peer.retired or peer.journal==null:continue
		var actor:=int(peer.actor)
		var result:Dictionary=peer.journal.consume(func(command):return session.submit(actor,command),session.tick)
		if not result.ok:_send_reply(peer,result);_retire_peer(peer)
		elif result.applied:applied.append({peer=peer,command=result.command,reply=result.reply})
	var events:Array=session.step()
	for entry:Dictionary in applied:
		if entry.peer.retired:continue
		_command_applied(int(entry.peer.actor),entry.command,events)
		var receipt:Dictionary=entry.reply.duplicate(true);receipt.type="ack"
		_send_reply(entry.peer,receipt,1) # No success receipt before the real step.
	_observe_step(events)
	if session.tick%3!=0:return false
	var snapshot:Dictionary={type="snapshot",state=session.snapshot()}
	if trace and not session.members.is_empty():print("WIRE ",JSON.stringify(snapshot))
	for peer:Dictionary in peers.duplicate():
		if not peer.actor or peer.retired:continue
		var member:Dictionary=session.members[peer.actor]
		var saving:bool=member.has("progression") and not member.progression.pending.is_empty()
		if member.has("progression") and (member.progression.profile.revision!=peer.get("progress_revision",-1) or saving!=peer.get("progress_saving",false)):
			var view:Dictionary=preload("res://simulation/progression_rules.gd").view(member.progression.profile)
			if link.send(peer.connection,{type="progress",view=view,saving=saving},0)!=OK:_retire_peer(peer);continue
			peer.progress_revision=view.revision;peer.progress_saving=saving
		_send_reply(peer,snapshot,2)
	return false

func _command_applied(_actor:int,_command:Dictionary,_events:Array)->void:pass
func _observe_step(_events:Array)->void:pass
func _retired_packet(_peer:Dictionary,_message:Dictionary)->void:pass
