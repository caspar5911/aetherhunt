extends SceneTree
## A real prior-build handshake must be refused before actor/profile admission.
var ws:=WebSocketPeer.new()
var sent:=false
var started:=Time.get_ticks_msec()
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	ws.connect_to_url("ws://127.0.0.1:"+args[0])
func _process(_delta:float)->bool:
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
