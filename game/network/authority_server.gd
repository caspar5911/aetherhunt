extends SceneTree
## Dedicated loopback development entry point. One authenticated connection owns one actor.
const Session := preload("res://network/authority_session.gd")
const Protocol := preload("res://network/protocol.gd")
var session := Session.new()
var listener := TCPServer.new()
var peers := []
var tickets := {}
var trace := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in 5:
		tickets["loopback-test-%d" % i] = "fixture-%d" % i
	var port := int(args[0]) if not args.is_empty() else 0
	trace = args.has("--trace")
	for arg in args:
		if arg.begins_with("--species="):
			session = Session.new({"species_id":arg.trim_prefix("--species=")})
			if not session.configured:
				printerr("Unknown species")
				quit(1)
				return
	if listener.listen(port,"127.0.0.1") != OK:
		quit(1)
		return
	print("READY ",listener.get_local_port())

func _process(_delta: float) -> bool:
	if listener.is_connection_available():
		var stream := listener.take_connection()
		if peers.size() < 12:
			stream.set_no_delay(true)
			var ws := WebSocketPeer.new()
			ws.inbound_buffer_size = 4096
			ws.max_queued_packets = 8
			if ws.accept_stream(stream) == OK:
				peers.append({"ws":ws,"actor":0,"deadline":Time.get_ticks_msec()+5000})
	for p in peers.duplicate():
		var ws: WebSocketPeer = p.ws
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED or (p.actor == 0 and Time.get_ticks_msec() >= p.deadline):
			session.disconnect_actor(p.actor)
			peers.erase(p)
			continue
		if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			continue
		for i in mini(4,ws.get_available_packet_count()):
			var bytes := ws.get_packet()
			if not ws.was_string_packet() or bytes.size() > Protocol.MAX_BYTES:
				ws.close(1009,"invalid packet")
				break
			var json := JSON.new()
			var parsed := json.parse(bytes.get_string_from_utf8()) == OK
			var response := dispatch(p,json.data) if parsed else Protocol.reject("invalid_json")
			if ws.send_text(JSON.stringify(response)) != OK:
				ws.close(1011,"send failed")
				break
	return false

func dispatch(peer: Dictionary, data: Variant) -> Dictionary:
	if not data is Dictionary:
		return Protocol.reject("schema")
	if peer.actor == 0:
		if not Protocol.keys_exact(data,["type","version","content","ticket","weapon_id"]) or data.type != "join" \
				or data.version != Protocol.VERSION or data.content != Protocol.CONTENT_VERSION \
				or not data.weapon_id is String or data.weapon_id.is_empty() or not data.ticket is String or not tickets.has(data.ticket):
			return Protocol.reject("invalid_join")
		var result := session.join(tickets[data.ticket],data.weapon_id)
		if result.ok:
			peer.actor = result.actor_id
			result.type = "joined"
		return result
	if not Protocol.keys_exact(data,["type","command"]) or data.type != "input" or not data.command is Dictionary:
		return Protocol.reject("schema")
	var ack := session.submit(peer.actor,data.command)
	ack.type = "ack"
	return ack

func _physics_process(_delta: float) -> bool:
	session.step()
	if session.tick % 3 == 0:
		var packet := JSON.stringify({"type":"snapshot","state":session.snapshot()})
		if trace and not session.members.is_empty():
			print("WIRE ",packet)
		for p in peers:
			if p.actor and p.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
				if p.ws.send_text(packet) != OK:
					p.ws.close(1011,"snapshot backlog")
	return false
