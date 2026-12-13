extends SceneTree
## Online preparation server (docs/superpowers/specs/2026-12-13-online-preparation-design.md): a ticket-authenticated
## WebSocket endpoint where an online hunter spends trusted rewards between hunts (craft, equip, socket, essence,
## variant, specialize). It never begins a visit and never builds a session or a simulation. Every request loads the
## owner's profile fresh, applies the rules and commits against that revision; a stale revision (another process wrote
## first) reloads and reapplies once. Clients only name the action: nothing about rewards, health or time comes from
## them. Loopback only, like the hunt authority. Env: AETHERHUNT_AUTHORITY_TOKEN, AETHERHUNT_PROGRESSION_PORT,
## AETHERHUNT_PREPARE_SCOPE. Args: port (0 = any).
const Protocol := preload("res://network/protocol.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Prep := preload("res://network/prepare_rules.gd")
const JOIN_MS := 20000
const IDLE_MS := 120000
var listener := TCPServer.new()
var peers := []
var store: RefCounted
var scope := ""
var _next_holder := 1

func _initialize() -> void:
	store = preload("res://network/async_trusted_store.gd").new()
	scope = OS.get_environment("AETHERHUNT_PREPARE_SCOPE")
	if store.port < 1 or store.token.length() < 32 or scope.is_empty():
		printerr("Preparation server needs trusted service credentials and AETHERHUNT_PREPARE_SCOPE")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	if listener.listen(int(args[0]) if not args.is_empty() else 0, "127.0.0.1") != OK:
		quit(1)
		return
	print("READY ", listener.get_local_port())

func _process(_delta: float) -> bool:
	if listener.is_connection_available():
		var stream := listener.take_connection()
		if peers.size() < 12:
			var ws := WebSocketPeer.new()
			ws.inbound_buffer_size = 16384
			ws.max_queued_packets = 16
			if ws.accept_stream(stream) == OK:
				peers.append({ws = ws, owner = "", holder = "prep-%d" % _next_holder, deadline = Time.get_ticks_msec() + JOIN_MS, work = {}})
				_next_holder += 1
	for p in peers.duplicate():
		var ws: WebSocketPeer = p.ws
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED or Time.get_ticks_msec() >= p.deadline:
			if ws.get_ready_state() == WebSocketPeer.STATE_OPEN: ws.close(1001, "expired")
			peers.erase(p)
			continue
		if ws.get_ready_state() != WebSocketPeer.STATE_OPEN: continue
		if not p.work.is_empty(): _advance(p)
		if ws.get_ready_state() != WebSocketPeer.STATE_OPEN: continue
		for i in mini(4, ws.get_available_packet_count()):
			var bytes := ws.get_packet()
			if not ws.was_string_packet() or bytes.size() > Protocol.MAX_BYTES:
				ws.close(1009, "invalid packet")
				break
			var json := JSON.new()
			var reply := _receive(p, json.data if json.parse(bytes.get_string_from_utf8()) == OK else null)
			if not reply.is_empty(): _send(p, reply)
	return false

func _send(p: Dictionary, reply: Dictionary) -> void:
	if p.ws.send_text(JSON.stringify(reply)) != OK: p.ws.close(1011, "send failed")

## A new message: starts work (one request in flight per connection) or answers at once.
func _receive(p: Dictionary, data: Variant) -> Dictionary:
	if not p.work.is_empty(): return Protocol.reject("progression_busy")
	if p.owner == "":
		if not Prep.valid_join(data): return Protocol.reject("invalid_join")
		p.work = {stage = "redeem", ticket = data.ticket}
	else:
		if not Prep.valid_prepare(data): return Protocol.reject("schema")
		p.work = {stage = "load", op = Prep.operation(p.owner, data.op), action = data.action, payload = data.payload, reloaded = false}
	_advance(p)
	return {}

## Moves the connection's work on by one trusted answer, if one is ready; replies when the work is done.
func _advance(p: Dictionary) -> void:
	var w: Dictionary = p.work
	match w.stage:
		"redeem":
			var r: Dictionary = store.request("redeem", {ticket = w.ticket, scope = scope}, p.holder)
			if _pending(r): return
			if not r.ok:
				_finish(p, Protocol.reject("progression_unavailable" if r.reason in ["trusted_service_unavailable","trusted_service_no_ack"] else "invalid_ticket"))
				return
			if not Prep.owner_fits(String(r.owner)):
				_finish(p, Protocol.reject("invalid_scope"))
				return
			p.owner = String(r.owner)
			w.stage = "load"
			_advance(p)
		"load":
			var loaded: Dictionary = store.load_owner(p.owner)
			if _pending(loaded): return
			if not loaded.ok:
				_finish(p, Protocol.reject("profile_unavailable"))
				return
			if loaded.profile.active != "":
				_finish(p, Protocol.reject("interrupted_hunt_requires_recovery"))
				return
			if not w.has("action"):
				p.deadline = Time.get_ticks_msec() + IDLE_MS
				_finish(p, {type = "prepared", ok = true, view = Rules.view(loaded.profile)})
				return
			var applied := Rules.apply(loaded.profile, w.op, w.action, w.payload)
			if not applied.ok:
				_finish(p, {type = "prepared", ok = false, reason = applied.reason})
				return
			if applied.retry:
				_finish(p, {type = "prepared", ok = true, view = Rules.view(applied.profile)})
				return
			w.stage = "commit"
			w.profile = loaded.profile
			w.result = applied
			_advance(p)
		"commit":
			var c: Dictionary = store.request("commit", {owner = p.owner, op = w.op, type = w.action, payload = w.payload,
				expected = int(w.profile.revision), profile = w.result.profile, receipt = w.result.receipt})
			if _pending(c): return
			if not c.ok and c.reason == "trusted_request_rejected" and not w.reloaded:
				# (the service refuses a stale revision, among other things, without saying which: another process may
				# have saved first. Read again and reapply once; the op is idempotent through the ledger, and a real
				# conflict then comes back from the rules themselves.)
				w.reloaded = true
				w.stage = "load"
				_advance(p)
				return
			if not c.ok:
				_finish(p, {type = "prepared", ok = false, reason = String(c.reason)})
				return
			p.deadline = Time.get_ticks_msec() + IDLE_MS
			_finish(p, {type = "prepared", ok = true, view = Rules.view(w.result.profile)})

func _pending(r: Dictionary) -> bool:
	return not r.ok and String(r.get("reason", "")) in ["trusted_service_pending", "trusted_service_backoff"]

func _finish(p: Dictionary, reply: Dictionary) -> void:
	p.work = {}
	_send(p, reply)

func _finalize() -> void:
	if store != null and store.has_method("stop"): store.stop()
