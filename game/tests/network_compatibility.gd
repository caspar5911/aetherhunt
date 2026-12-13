extends SceneTree
## A real prior-build handshake must be refused before actor/profile admission.
var ws:=WebSocketPeer.new()
var sent:=false
var started:=Time.get_ticks_msec()
var link:RefCounted
func _join()->Dictionary:return {type="join",version=preload("res://network/protocol.gd").VERSION,content="combat-2+progression-3+gear-1",ticket="loopback-test-4",weapon_id="sword_and_shield"}
func _reply(reply:Variant)->void:
	if reply is Dictionary and reply.get("reason")=="invalid_join":print("LEGACY_REJECTED");quit(0)
	elif reply is Dictionary and reply.get("type")=="joined":printerr("FAIL schema3 client admitted");quit(1)
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	for argument in args:
		if argument.begins_with("--dtls-ca="):
			var certificate:=X509Certificate.new()
			if certificate.load(argument.trim_prefix("--dtls-ca="))!=OK:quit(1);return
			link=preload("res://network/dtls_link.gd").new()
			link.open("localhost",int(args[0]),TLSOptions.client(certificate));return
	ws.connect_to_url("ws://127.0.0.1:"+args[0])
func _process(_delta:float)->bool:
	if link!=null:
		for event:Dictionary in link.poll():
			if event.type=="connected":link.send(event.peer,_join(),0)
			elif event.type=="packet":_reply(event.message)
		if Time.get_ticks_msec()-started>5000:printerr("FAIL legacy protected handshake timed out");quit(1)
		return false
	ws.poll()
	if ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
		if not sent:
			ws.send_text(JSON.stringify({type="join",version=preload("res://network/protocol.gd").VERSION,content="combat-2+progression-3+gear-1",ticket="loopback-test-4",weapon_id="sword_and_shield"}))
			sent=true
		while ws.get_available_packet_count()>0:
			var reply:Variant=JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if reply is Dictionary and reply.get("reason")=="invalid_join":
				print("LEGACY_REJECTED");quit(0);return false
			if reply is Dictionary and reply.get("type")=="joined":
				printerr("FAIL schema3 client was admitted to schema4 authority");quit(1);return false
	if Time.get_ticks_msec()-started>5000:
		printerr("FAIL legacy handshake timed out");quit(1)
	return false
