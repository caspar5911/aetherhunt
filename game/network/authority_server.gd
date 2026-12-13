extends SceneTree
## Dedicated loopback development entry point. One authenticated connection owns one actor.
const Session := preload("res://network/authority_session.gd")
const Protocol := preload("res://network/protocol.gd")
var session := Session.new()
var listener := TCPServer.new()
var peers := []
var tickets := {}
var trace := false
var trusted_store: RefCounted
var hunt_scope := ""
var _next_holder := 1
const LIVENESS_MS:=5000
const CLOSE_GRACE_MS:=1000
## A tick that starts this long after the previous one means the main thread was blocked: logged for operators.
const SLOW_TICK_MS:=50
var _last_tick_usec:=0
var slow_ticks:=0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var fixtures := args.has("--fixtures")
	if fixtures:
		for i in 5: tickets["loopback-test-%d" % i] = "fixture-%d" % i
		tickets["loopback-test-0-reconnect"] = "fixture-0"
	else:
		trusted_store = preload("res://network/async_trusted_store.gd").new()
		hunt_scope = OS.get_environment("AETHERHUNT_HUNT_SCOPE")
		if trusted_store.port < 1 or trusted_store.token.length() < 32 or hunt_scope.is_empty():
			printerr("Dedicated authority needs trusted service credentials and hunt scope, or explicit --fixtures")
			quit(1)
			return
	var config := {}
	var port := int(args[0]) if not args.is_empty() else 0
	trace = args.has("--trace")
	for arg in args:
		if arg=="--field":config.mode="field"
		if arg.begins_with("--party-size="):config.party_size=int(arg.trim_prefix("--party-size="))
		if arg.begins_with("--world="):config.world_id=arg.trim_prefix("--world=") # (field worlds: emerald_forest, thornveil_barrow)
		if arg.begins_with("--species="):
			config.species_id = arg.trim_prefix("--species=")
	if not fixtures:
		config.progression_store = trusted_store
		config.hunt_id = hunt_scope
	session = Session.new(config)
	if not session.configured:
		printerr("Unknown species")
		quit(1)
		return
	if _listen(port) != OK:
		quit(1)
		return
	print("READY ",_local_port())

func _listen(port:int)->Error:return listener.listen(port,"127.0.0.1")
func _local_port()->int:return listener.get_local_port()

func _process(_delta: float) -> bool:
	if listener.is_connection_available():
		var stream := listener.take_connection()
		if peers.size() < 12:
			stream.set_no_delay(true)
			var ws := WebSocketPeer.new()
			ws.inbound_buffer_size = 32768
			ws.max_queued_packets = 32
			if ws.accept_stream(stream) == OK:
				peers.append({"ws":ws,"actor":0,"deadline":Time.get_ticks_msec()+5000,
					"last_seen":Time.get_ticks_msec(),"retired":false,"close_deadline":0})
	for p in peers.duplicate():
		var ws: WebSocketPeer = p.ws
		ws.poll()
		var now:=Time.get_ticks_msec()
		if ws.get_ready_state() in [WebSocketPeer.STATE_CLOSING,WebSocketPeer.STATE_CLOSED] \
				or (p.actor!=0 and now-p.last_seen>=LIVENESS_MS) or (p.actor==0 and now>=p.deadline):
			_retire_peer(p)
		if ws.get_ready_state()==WebSocketPeer.STATE_CLOSED or (p.retired and now>=p.close_deadline):
			# Dropping the last peer reference also releases an unacknowledged close.
			peers.erase(p)
			continue
		if p.retired or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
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

## A join still waiting on the trusted store keeps its connection a little longer (at most 20 s from connecting).
func _extend_join(peer:Dictionary)->void:
	if not peer.has("join_cap"):peer.join_cap=int(peer.deadline)+15000
	peer.deadline=mini(int(peer.join_cap),maxi(int(peer.deadline),Time.get_ticks_msec()+3000))

func _retire_peer(peer:Dictionary)->void:
	if peer.retired:return
	# Detach before suspension. A delayed packet/close from this socket must
	# never operate on an actor subsequently rebound to another trusted peer.
	var actor:int=peer.actor
	peer.actor=0
	peer.retired=true
	peer.close_deadline=Time.get_ticks_msec()+CLOSE_GRACE_MS
	if actor:session.suspend_actor(actor)
	if peer.ws.get_ready_state()==WebSocketPeer.STATE_OPEN:peer.ws.close(1001,"connection expired")

func dispatch(peer: Dictionary, data: Variant) -> Dictionary:
	if peer.get("retired",false):return Protocol.reject("connection_expired")
	if not data is Dictionary:
		return Protocol.reject("schema")
	if peer.get("left",false):
		return {type="left",ok=true} if Protocol.keys_exact(data,["type"]) and data.type=="leave" else Protocol.reject("session_left")
	if peer.actor == 0:
		if not Protocol.keys_exact(data,["type","version","content","ticket","weapon_id"]) or data.type != "join" \
				or data.version != Protocol.VERSION or data.content != Protocol.CONTENT_VERSION \
				or not data.weapon_id is String or data.weapon_id.is_empty() or not data.ticket is String or data.ticket.length() > 160:
			return Protocol.reject("invalid_join")
		var owner := ""
		if trusted_store != null:
			if peer.get("redeemed_ticket","") == data.ticket:
				owner = peer.redeemed_owner # (redeemed on an earlier attempt of this connection: tickets are single-use)
			else:
				if not peer.has("holder"):
					peer.holder = "peer-%d" % _next_holder
					_next_holder += 1
				# (one redemption in flight per connection: a different ticket meanwhile is refused, so a peer cannot
				# fill the store queue with guesses)
				if peer.get("redeeming","") != "" and peer.redeeming != data.ticket: return Protocol.reject("invalid_ticket")
				# (keyed by this connection: another peer presenting the same ticket can never collect this answer)
				var redeemed: Dictionary = trusted_store.request("redeem",{"ticket":data.ticket,"scope":hunt_scope},peer.holder)
				peer.redeeming = data.ticket if not redeemed.ok and redeemed.reason == "trusted_service_pending" else ""
				if not redeemed.ok:
					if redeemed.reason in ["trusted_service_backoff","trusted_service_pending"]:
						_extend_join(peer);return Protocol.reject("progression_busy")
					if redeemed.reason in ["trusted_service_unavailable","trusted_service_no_ack"]:return Protocol.reject("progression_unavailable")
					return Protocol.reject("invalid_ticket")
				owner = redeemed.owner
				peer.redeemed_ticket = data.ticket
				peer.redeemed_owner = owner
		else:
			if not tickets.has(data.ticket): return Protocol.reject("invalid_ticket")
			owner = tickets[data.ticket]
		var result := session.join(owner,data.weapon_id)
		if result.get("reason","") == "progression_busy": _extend_join(peer)
		if result.ok:
			tickets.erase(data.ticket)
			peer.actor = result.actor_id
			peer.last_seen=Time.get_ticks_msec()
			result.type = "joined"
			if session.members[peer.actor].has("progression"):
				result.progress = preload("res://simulation/progression_rules.gd").view(session.members[peer.actor].progression.profile)
				result.saving=not session.members[peer.actor].progression.pending.is_empty()
				peer.progress_revision = result.progress.revision
				peer.progress_saving=result.saving
		return result
	if data.get("type")=="heartbeat":
		if not Protocol.keys_exact(data,["type"]):return Protocol.reject("schema")
		peer.last_seen=Time.get_ticks_msec()
		return {type="heartbeat",ok=true}
	if data.get("type")=="ready":
		if not Protocol.keys_exact(data,["type","ready"]):return Protocol.reject("schema")
		return session.set_ready(peer.actor,data.ready)
	if data.get("type")=="leave":
		if not Protocol.keys_exact(data,["type"]):return Protocol.reject("schema")
		session.disconnect_actor(peer.actor)
		peer.actor=0
		peer.left=true
		# Wait for the client to consume Left and close. The actor is already gone;
		# a short socket deadline can discard the final packet during a slow frame.
		peer.deadline=Time.get_ticks_msec()+30000
		return {type="left",ok=true}
	if not Protocol.keys_exact(data,["type","command"]) or data.type != "input" or not data.command is Dictionary:
		return Protocol.reject("schema")
	var ack := session.submit(peer.actor,data.command)
	ack.type = "ack"
	return ack

func _physics_process(_delta: float) -> bool:
	_note_tick_gap()
	session.step()
	if session.tick % 3 == 0:
		var packet := JSON.stringify({"type":"snapshot","state":session.snapshot()})
		if trace and not session.members.is_empty():
			print("WIRE ",packet)
		for p in peers:
			if p.actor and p.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
				var member: Dictionary = session.members[p.actor]
				var saving:bool=member.has("progression") and not member.progression.pending.is_empty()
				if member.has("progression") and (member.progression.profile.revision != p.get("progress_revision",-1) or saving!=p.get("progress_saving",false)):
					var view: Dictionary = preload("res://simulation/progression_rules.gd").view(member.progression.profile)
					if p.ws.send_text(JSON.stringify({"type":"progress","view":view,"saving":saving})) == OK:
						p.progress_revision=view.revision;p.progress_saving=saving
					else:
						p.ws.close(1011,"progress send failed")
						continue # A failed send may close the peer; never send a second packet on it.
				if p.ws.get_ready_state()!=WebSocketPeer.STATE_OPEN:continue
				if p.ws.send_text(packet) != OK:
					p.ws.close(1011,"snapshot backlog")
	return false

## Logs ticks that start late (more than SLOW_TICK_MS after the last), with the gap: blocked IO on the main thread
## stalls every member. The first 50 are logged, then every 50th.
func _note_tick_gap()->void:
	var now:=Time.get_ticks_usec()
	if _last_tick_usec>0 and now-_last_tick_usec>SLOW_TICK_MS*1000:
		slow_ticks+=1
		if slow_ticks<=50 or slow_ticks%50==0:print("SLOW_TICK %d ms tick=%d count=%d" % [(now-_last_tick_usec)/1000,session.tick,slow_ticks])
	_last_tick_usec=now

func _finalize() -> void:
	if trusted_store != null and trusted_store.has_method("stop"): trusted_store.stop()
