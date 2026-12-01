extends SceneTree
## Isolated transport experiment. Not a production identity or client implementation.
const Session := preload("res://network/authority_session.gd")
var host := ENetConnection.new()
var peer: ENetPacketPeer
var server := false
var session: RefCounted
var actors := {}
var replies := {}
var connected := false
var seq := 0
var next_input := 0
var next_retry := 0
var pending := {}
var samples: Array = []
var duration := 60000
var started := -1
var deadline := 0
var snapshots := 0
var rejected := 0
var error := ""
var ticket := ""
var directory := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	server = args[0] == "server"
	directory = args[1]
	if server:
		session = Session.new()
		var crypto := Crypto.new()
		var key := crypto.generate_rsa(2048)
		var certificate := crypto.generate_self_signed_certificate(key,"CN=localhost,O=Aetherhunt,C=SG","20260101000000","20280101000000")
		if certificate.save(directory + "/certificate.crt") != OK or host.create_host_bound("127.0.0.1",0,8,2) != OK:
			quit(1)
			return
		if host.dtls_server_setup(TLSOptions.server(key,certificate)) != OK:
			quit(1)
			return
		print("READY ",host.get_local_port())
	else:
		duration = int(args[4])
		ticket = args[3]
		var certificate := X509Certificate.new()
		if certificate.load(directory + "/certificate.crt") != OK or host.create_host_bound("127.0.0.1",0,1,2) != OK:
			quit(1)
			return
		var hostname := args[5] if args.size() > 5 else "localhost"
		if host.dtls_client_setup(hostname,TLSOptions.client(certificate)) != OK:
			quit(1)
			return
		peer = host.connect_to_host("127.0.0.1",int(args[2]),2)
		deadline = Time.get_ticks_msec() + duration + 20000
		if hostname != "localhost":
			deadline = Time.get_ticks_msec() + 1500

func _physics_process(_delta: float) -> bool:
	if server:
		session.step()
		if session.tick % 3 == 0:
			var data := JSON.stringify({"type":"snapshot","state":session.snapshot()}).to_utf8_buffer()
			for connection in actors:
				if connection.is_active():
					connection.send(1,data,0)
	return false

func _process(_delta: float) -> bool:
	for _i in 256:
		var event := host.service(0)
		if event[0] == ENetConnection.EVENT_NONE:
			break
		if event[0] == ENetConnection.EVENT_ERROR:
			error = "enet_error"
			_finish()
			return false
		if event[0] == ENetConnection.EVENT_CONNECT and not server:
			peer.send(0,JSON.stringify({"type":"join","ticket":ticket}).to_utf8_buffer(),ENetPacketPeer.FLAG_RELIABLE)
		if event[0] == ENetConnection.EVENT_RECEIVE:
			var connection: ENetPacketPeer = event[1]
			while connection.get_available_packet_count() > 0:
				var raw := connection.get_packet()
				if raw.size() > 16384:
					continue
				var json := JSON.new()
				if json.parse(raw.get_string_from_utf8()) != OK or not json.data is Dictionary:
					continue
				if server:
					_server_message(connection,json.data)
				else:
					_client_message(json.data)
		if event[0] == ENetConnection.EVENT_DISCONNECT:
			if server and actors.has(event[1]):
				session.disconnect_actor(actors[event[1]])
				actors.erase(event[1])
			elif not server:
				error = "disconnected"
				_finish()
	if not server:
		var now := Time.get_ticks_msec()
		if connected and started < 0:
			started = now
		if started >= 0 and now-started < duration and now >= next_input:
			seq += 1
			var command := {"seq":seq,"move":[0.1,0],"guard":false,"attack_held":false,"action":"","aim":[0,1]}
			pending[seq] = {"sent":Time.get_ticks_usec(),"command":command}
			peer.send(0,JSON.stringify({"type":"input","command":command}).to_utf8_buffer(),ENetPacketPeer.FLAG_UNSEQUENCED)
			next_input = now + 100
		if now >= next_retry and connected:
			for key in pending:
				if Time.get_ticks_usec()-pending[key].sent > 20000:
					peer.send(0,JSON.stringify({"type":"input","command":pending[key].command}).to_utf8_buffer(),ENetPacketPeer.FLAG_UNSEQUENCED)
			next_retry = now + 20
		if (started >= 0 and now-started >= duration+5000) or now >= deadline:
			if started < 0:
				error = "join_timeout"
			_finish()
	host.flush()
	return false

func _server_message(connection: ENetPacketPeer, message: Dictionary) -> void:
	if message.get("type") == "join" and not actors.has(connection):
		var slot := str(message.get("ticket","")).trim_prefix("loopback-test-")
		if slot not in ["0","1","2","3"]:
			return
		var result: Dictionary = session.join("probe-"+slot)
		if result.ok:
			actors[connection] = result.actor_id
			replies[connection] = {}
		result.type = "joined"
		connection.send(0,JSON.stringify(result).to_utf8_buffer(),ENetPacketPeer.FLAG_RELIABLE)
	elif message.get("type") == "input" and actors.has(connection) and message.get("command") is Dictionary:
		var key := int(message.command.get("seq",0))
		var result: Dictionary
		if replies[connection].has(key):
			result = replies[connection][key]
		else:
			result = session.submit(actors[connection],message.command)
			result.seq = key
			result.type = "ack"
			replies[connection][key] = result
			if replies[connection].size() > 128:
				replies[connection].erase(replies[connection].keys()[0])
		connection.send(0,JSON.stringify(result).to_utf8_buffer(),ENetPacketPeer.FLAG_UNSEQUENCED)

func _client_message(message: Dictionary) -> void:
	if message.get("type") == "joined":
		connected = bool(message.get("ok",false))
	elif message.get("type") == "snapshot":
		snapshots += 1
	elif message.get("type") == "ack":
		var key := int(message.get("seq",0))
		if pending.has(key):
			samples.append(float(Time.get_ticks_usec()-pending[key].sent)/1000.0)
			pending.erase(key)
			if not message.get("ok",false):
				rejected += 1

func _finish() -> void:
	print("PROBE ",JSON.stringify({"samples_ms":samples,"sent":seq,"pending":pending.size(),
		"snapshots":snapshots,"failure":error,"window_ms":duration,"rejections":rejected,"dtls":true}))
	quit(0 if error.is_empty() and pending.is_empty() else 1)
