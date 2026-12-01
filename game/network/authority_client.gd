extends RefCounted
const Protocol := preload("res://network/protocol.gd")
signal received(message: Dictionary)
var ws := WebSocketPeer.new()
var latest_snapshot := {}
var last_ack := 0
var actor_id := 0
var profile_view := {}
var _weapon_id: String
var _ticket: String
var _join_sent := false

func open(url: String, ticket: String, weapon_id: String = "sword_and_shield") -> Error:
	ws = WebSocketPeer.new()
	actor_id = 0
	last_ack = 0
	latest_snapshot = {}
	profile_view = {}
	_join_sent = false
	_ticket = ticket
	_weapon_id = weapon_id
	return ws.connect_to_url(url)

func poll() -> void:
	ws.poll()
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if not _join_sent:
		ws.set_no_delay(true)
		_join_sent = ws.send_text(JSON.stringify({"type":"join","ticket":_ticket,"weapon_id":_weapon_id,
			"version":Protocol.VERSION,"content":Protocol.CONTENT_VERSION})) == OK
	while ws.get_available_packet_count() > 0:
		var packet := ws.get_packet()
		if not ws.was_string_packet() or packet.size() > Protocol.MAX_SERVER_BYTES:
			continue
		var json := JSON.new()
		if json.parse(packet.get_string_from_utf8()) == OK:
			receive_message(json.data)

func receive_message(message: Variant) -> bool:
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
	else:
		match message.get("type"):
			"snapshot":
				if not Protocol.keys_exact(message,["type","state"]) or not Protocol.valid_snapshot(message.state):
					return false
				latest_snapshot = message.state
			"joined":
				var fields := ["type","ok","actor_id"]
				if message.has("progress"):
					fields.append("progress")
					if not preload("res://simulation/progression_rules.gd").valid_view(message.progress): return false
				if not Protocol.keys_exact(message,fields) or not message.ok is bool or not message.ok or not Protocol.integer(message.actor_id,1):
					return false
				actor_id = int(message.actor_id)
				if message.has("progress"): profile_view = message.progress.duplicate(true)
			"progress":
				if not Protocol.keys_exact(message,["type","view"]) or not preload("res://simulation/progression_rules.gd").valid_view(message.view): return false
				profile_view = message.view.duplicate(true)
			"ack":
				if not Protocol.keys_exact(message,["type","ok","seq","tick"]) or not message.ok is bool or not message.ok or not Protocol.integer(message.seq,1) or not Protocol.integer(message.tick):
					return false
				last_ack = int(message.seq)
			_:
				return false
	received.emit(message)
	return true

func send_input(command: Dictionary) -> Error:
	if not Protocol.valid_command(command):
		return ERR_INVALID_PARAMETER
	if not actor_id:
		return ERR_UNCONFIGURED
	var intent := command.duplicate()
	intent["revive"] = command.get("revive",false)
	return ws.send_text(JSON.stringify({"type":"input","command":intent}))
