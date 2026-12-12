extends RefCounted
const Protocol := preload("res://network/protocol.gd")
signal received(message: Dictionary)
var ws := WebSocketPeer.new()
var latest_snapshot := {}
var last_ack := 0
var actor_id := 0
var profile_view := {}
var progress_saving:=false
## Optional trusted CA for private hosting; null uses Godot's normal CA/hostname verification.
var tls_options:TLSOptions
var _weapon_id: String
var _ticket: String
var _join_sent := false
var _retry_join_at:=0
var _heartbeat_at:=0

func get_ready_state()->int:return ws.get_ready_state()
func close()->void:
	_ticket=""
	ws.close()
func supports_endpoint(url:String)->bool:return url.begins_with("ws://") or url.begins_with("wss://")

func _reset_connection(ticket:String,weapon_id:String)->void:
	actor_id = 0
	last_ack = 0
	latest_snapshot = {}
	profile_view = {}
	progress_saving=false
	_join_sent = false
	_retry_join_at=0
	_heartbeat_at=0
	_ticket = ticket
	_weapon_id = weapon_id

func open(url: String, ticket: String, weapon_id: String = "sword_and_shield") -> Error:
	ws = WebSocketPeer.new()
	_reset_connection(ticket,weapon_id)
	if tls_options!=null and tls_options.is_unsafe_client():return ERR_INVALID_PARAMETER
	return ws.connect_to_url(url,tls_options)

func poll() -> void:
	ws.poll()
	# Drain any remaining packets independently of ready state. Explicit Leave also
	# requires the server to keep the socket open until its acknowledgement is read.
	if ws.get_ready_state()==WebSocketPeer.STATE_OPEN and not _join_sent and Time.get_ticks_msec()>=_retry_join_at:
		ws.set_no_delay(true)
		_join_sent = ws.send_text(JSON.stringify({"type":"join","ticket":_ticket,"weapon_id":_weapon_id,
			"version":Protocol.VERSION,"content":Protocol.CONTENT_VERSION})) == OK
	var snapshot_pending:=false
	var terminal:=false
	while ws.get_available_packet_count() > 0:
		var packet := ws.get_packet()
		if not ws.was_string_packet() or packet.size() > Protocol.MAX_SERVER_BYTES:
			continue
		var json := JSON.new()
		var packet_text:=packet.get_string_from_utf8()
		if json.parse(packet_text) == OK:
			var message:Variant=json.data
			if message is Dictionary and message.get("type")=="snapshot":
				if receive_message(message,false):
					snapshot_pending=true
					_accepted_snapshot_packet(packet_text)
			elif receive_message(message):
				if message.get("type")=="left" or (message.get("ok")==false and message.get("reason")!="progression_busy"):
					terminal=true;snapshot_pending=false;break
	if snapshot_pending and not terminal:received.emit({type="snapshot",state=latest_snapshot})
	# Liveness is independent of combat, readiness, held buttons and render rate.
	if not terminal and actor_id and ws.get_ready_state()==WebSocketPeer.STATE_OPEN and Time.get_ticks_msec()>=_heartbeat_at:
		if ws.send_text(JSON.stringify({type="heartbeat"}))==OK:_heartbeat_at=Time.get_ticks_msec()+500

func _accepted_snapshot_packet(_packet:String)->void:
	# Optional transport observation. Keep original text: JSON parse/re-encoding
	# can change sub-Vector2 decimal bits. Production presentation never logs it.
	pass

func receive_message(message: Variant, emit_message:bool=true) -> bool:
	if not message is Dictionary:
		return false
	if message.get("ok") is bool and not message.ok:
		var fields := ["ok","reason"]
		if message.has("type"):
			if message.type != "ack":
				return false
			fields.append("type")
		if not Protocol.keys_exact(message,fields) or not Protocol.text_id(message.reason):
			return false
		if message.reason=="progression_busy" and actor_id==0:
			_join_sent=false;_retry_join_at=Time.get_ticks_msec()+250
	else:
		match message.get("type"):
			"heartbeat":
				return actor_id>0 and Protocol.keys_exact(message,["type","ok"]) and message.ok is bool and message.ok
			"snapshot":
				if not Protocol.keys_exact(message,["type","state"]) or not Protocol.valid_snapshot(message.state):
					return false
				if not latest_snapshot.is_empty() and message.state.tick<=latest_snapshot.tick:return false
				latest_snapshot = message.state
			"joined":
				var fields := ["type","ok","actor_id","next_seq","resumed"]
				if message.has("progress"):
					fields.append("progress")
					fields.append("saving")
					if not message.get("saving") is bool:return false
					if not preload("res://simulation/progression_rules.gd").valid_view(message.progress): return false
				if not Protocol.keys_exact(message,fields) or not message.ok is bool or not message.ok or not Protocol.integer(message.actor_id,1) or not Protocol.integer(message.next_seq,1) or not message.resumed is bool or actor_id!=0:
					return false
				actor_id = int(message.actor_id)
				_ticket=""
				last_ack=int(message.next_seq)-1
				if message.has("progress"):
					profile_view = message.progress.duplicate(true);progress_saving=message.saving
			"progress":
				if not Protocol.keys_exact(message,["type","view","saving"]) or not message.saving is bool or not preload("res://simulation/progression_rules.gd").valid_view(message.view): return false
				if not profile_view.is_empty() and message.view.revision<profile_view.revision:return false
				profile_view = message.view.duplicate(true)
				progress_saving=message.saving
			"ready":
				if not Protocol.keys_exact(message,["type","ok","ready"]) or message.ok!=true or not message.ready is bool:return false
			"left":
				if not Protocol.keys_exact(message,["type","ok"]) or message.ok!=true:return false
			"ack":
				if not Protocol.keys_exact(message,["type","ok","seq","tick"]) or not message.ok is bool or not message.ok or not Protocol.integer(message.seq,1) or not Protocol.integer(message.tick):
					return false
				if int(message.seq)<=last_ack:return false
				last_ack = int(message.seq)
			_:
				return false
	if emit_message:received.emit(message)
	return true

func send_input(command: Dictionary) -> Error:
	if not Protocol.valid_command(command):
		return ERR_INVALID_PARAMETER
	if not actor_id:
		return ERR_UNCONFIGURED
	var intent := command.duplicate()
	intent["revive"] = command.get("revive",false)
	return ws.send_text(JSON.stringify({"type":"input","command":intent}))

func send_ready(value:bool=true)->Error:
	if not actor_id:return ERR_UNCONFIGURED
	return ws.send_text(JSON.stringify({type="ready",ready=value}))

func leave()->Error:
	if not actor_id:return ERR_UNCONFIGURED
	return ws.send_text(JSON.stringify({type="leave"}))
