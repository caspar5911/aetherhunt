extends RefCounted
const Protocol := preload("res://network/protocol.gd")
signal received(message: Dictionary)
var ws := WebSocketPeer.new()
var latest_snapshot := {}
var last_ack := 0
var actor_id := 0
var _weapon_id: String
var _ticket: String
var _join_sent := false

func open(url: String, ticket: String, weapon_id: String = "sword_and_shield") -> Error:
	ws = WebSocketPeer.new()
	actor_id = 0
	last_ack = 0
	latest_snapshot = {}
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
		var message: Variant = JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if not message is Dictionary:
			continue
		match message.get("type",""):
			"snapshot": latest_snapshot = message.state
			"joined": actor_id = int(message.actor_id)
			"ack":
				if message.ok:
					last_ack = int(message.seq)
		received.emit(message)

func send_input(command: Dictionary) -> Error:
	if not Protocol.valid_command(command):
		return ERR_INVALID_PARAMETER
	if not actor_id:
		return ERR_UNCONFIGURED
	var intent := command.duplicate()
	intent["revive"] = command.get("revive",false)
	return ws.send_text(JSON.stringify({"type":"input","command":intent}))
