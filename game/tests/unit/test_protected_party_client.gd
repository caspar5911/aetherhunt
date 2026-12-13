extends "res://tests/test_case.gd"
const Invite:=preload("res://client/party/party_invite.gd")
const BaseClient:=preload("res://network/authority_client.gd")
const Session:=preload("res://network/authority_session.gd")
class LinkStub extends RefCounted:
	var state:=1
	var sent:Array=[]
	func get_ready_state()->int:return state
	func send(_peer:Variant,message:Dictionary,channel:int)->Error:
		if state!=1:return ERR_UNCONFIGURED
		sent.append({message=message.duplicate(true),channel=channel});return OK
	func close(_peer:Variant=null)->void:state=3
	func poll()->Array:return []

func _client()->RefCounted:
	if not ResourceLoader.exists("res://network/authority_enet_client.gd"):
		check(false,"native protected party client exists");return null
	var client:RefCounted=load("res://network/authority_enet_client.gd").new()
	client.link=LinkStub.new()
	return client

func _command(sequence:int)->Dictionary:return {seq=sequence,move=[0,0],aim=[0,-1],action="skill_1",guard=false,attack_held=false}

func test_protected_invite_is_explicit_and_never_falls_back_to_plaintext()->void:
	var encoded:=Invite.create("dtls://party.example:28020","ticket_local_1")
	check(not encoded.is_empty(),"verified native endpoint accepted")
	var parsed:=Invite.parse(encoded)
	check(parsed.get("ok",false) and parsed.get("endpoint")=="dtls://party.example:28020","opaque invite retains exact protected endpoint")
	for endpoint in ["dtls://host","dtls://host:0","dtls://host:65536","dtls://host:1/path","dtls://host:1?x=1","dtls://user@host:1","udp://host:1","enet://host:1","ws://remote.example:1"]:
		check(Invite.create(endpoint,"ticket_local_1").is_empty(),"ambiguous/insecure endpoint refused")
	check(not Invite.create("wss://party.example/v1","ticket_local_1").is_empty(),"existing secure WebSocket invitations remain supported")

func test_shared_client_state_accessors_preserve_websocket_path()->void:
	var client:=BaseClient.new()
	var supported:bool=client.has_method("get_ready_state") and client.has_method("close") and client.has_method("supports_endpoint")
	check(supported,"shared native transport state/lifetime API")
	if not supported:return
	check_eq(client.call("get_ready_state"),WebSocketPeer.STATE_CLOSED,"fresh WebSocket client closed")
	check(client.call("supports_endpoint","wss://party.example/room"),"WebSocket endpoint stays on existing client")
	check(not client.call("supports_endpoint","dtls://party.example:28020"),"protected UDP requires explicit client selection")
	client.call("close")

func test_old_matching_receipt_clears_retry_without_rewinding_ack()->void:
	var client:=_client()
	if client==null:return
	client.actor_id=1
	var receipts:Array=[]
	client.input_delivered.connect(func(sequence:int,_source:String):receipts.append(sequence))
	check_eq(client.send_input(_command(1)),OK,"first original intent sent")
	check_eq(client.send_input(_command(2)),OK,"second original intent sent")
	check_eq(client.pending_inputs(),2,"both receipts outstanding")
	check(client.receive_message({type="ack",ok=true,seq=2,tick=2}),"newer valid receipt accepted")
	check_eq(client.pending_inputs(),1,"newer receipt does not falsely acknowledge missing older one")
	check(not client.receive_message({type="ack",ok=true,seq=1,tick=1}),"older receipt is not a UI rewind")
	check_eq(client.pending_inputs(),0,"matching older receipt still stops its transport retry")
	check_eq(client.last_ack,2,"visible acknowledgement remains monotonic")
	check_eq(receipts,[2,1],"each actual receipt observed once independent of UI ordering")
	check(not client.receive_message({type="ack",ok=true,seq=500,tick=3}),"unknown future receipt refused")
	check_eq(client.last_ack,2,"forged future receipt cannot advance state")

func test_resumed_sender_uses_trusted_next_sequence_and_rejects_gaps()->void:
	var client:=_client()
	if client==null:return
	check(client.receive_message({type="joined",ok=true,actor_id=1,next_seq=8,resumed=true}),"trusted resume accepted")
	check_eq(client.send_input(_command(8)),OK,"first resumed sequence matches actor")
	check_eq(client.send_input(_command(10)),ERR_INVALID_PARAMETER,"local sequence gap fails closed")
	check_eq(client.get_ready_state(),WebSocketPeer.STATE_CLOSED,"gap cannot leave a silently stalled live session")
	check_eq(client.link.sent.size(),1,"missing sequence cannot be bypassed")

func test_retry_window_overflow_closes_instead_of_skipping_input()->void:
	var client:=_client()
	if client==null:return
	client.actor_id=1
	for sequence in range(1,33):check_eq(client.send_input(_command(sequence)),OK,"bounded outstanding intent")
	check_eq(client.pending_inputs(),32,"finite client retry window")
	check_eq(client.send_input(_command(33)),ERR_BUSY,"overflow is explicit")
	check_eq(client.get_ready_state(),WebSocketPeer.STATE_CLOSED,"overflow cannot advance sequence into a gap")
	check_eq(client.link.sent.size(),32,"overflow packet never sent")
	check_eq(client.pending_inputs(),0,"closed retry journal cleared")

func test_snapshot_cannot_enter_before_join_or_ack_unsent_inputs()->void:
	var client:=_client()
	if client==null:return
	var session:=Session.new({mode="field",party_size=1})
	session.join("owner");session.set_ready(1,true);session.step()
	var snapshot:Dictionary=JSON.parse_string(JSON.stringify(session.snapshot()))
	check(not client.receive_message({type="snapshot",state=snapshot}),"early independent snapshot waits for trusted admission")
	check(client.receive_message({type="joined",ok=true,actor_id=1,next_seq=1,resumed=false}),"trusted admission seeds sender")
	check(client.receive_message({type="snapshot",state=snapshot}),"normal authoritative frame accepted")
	var forged:=snapshot.duplicate(true);forged.tick+=1;forged.hunters[0].ack=999
	check(not client.receive_message({type="snapshot",state=forged}),"snapshot cannot acknowledge an unsent future intent")
	check_eq(client.last_ack,0,"future snapshot acknowledgement cannot release inputs")

func test_malformed_receipt_does_not_remove_retry()->void:
	var client:=_client()
	if client==null:return
	client.actor_id=1;client.send_input(_command(1))
	check(not client.receive_message({type="ack",ok=true,seq=1,tick=1,reward=999}),"extra receipt fields refused")
	check_eq(client.pending_inputs(),1,"invalid receipt cannot stop delivery")
	check_eq(client.last_ack,0,"invalid receipt cannot advance visible ack")

func test_heartbeat_is_transport_only_and_does_not_emit_ui_messages()->void:
	var client:=_client()
	if client==null:return
	client.actor_id=1
	var seen:Array=[]
	client.received.connect(func(message):seen.append(message))
	check(client.receive_message({type="heartbeat",ok=true}),"strict transport heartbeat accepted")
	check(seen.is_empty(),"heartbeat preserves existing silent presentation API")

func test_exhausted_sequence_closes_instead_of_leaving_input_stalled()->void:
	var client:=_client()
	if client==null:return
	check(client.receive_message({type="joined",ok=true,actor_id=1,next_seq=2147483647,resumed=true}),"last valid sender seed")
	check_eq(client.send_input(_command(2147483647)),OK,"last valid intent sent")
	check_eq(client.send_input(_command(2147483648)),ERR_INVALID_PARAMETER,"exhausted input refused")
	check_eq(client.get_ready_state(),WebSocketPeer.STATE_CLOSED,"exhaustion fails closed instead of silently freezing a connected hunter")
