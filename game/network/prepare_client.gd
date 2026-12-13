extends RefCounted
## Client side of online preparation (network/prepare_server.gd): one WebSocket connection, one request at a time.
## open() joins with a preparation ticket; prepare() names an action; replies arrive through `replied`. The client
## only ever shows the trusted view it is sent.
const Protocol := preload("res://network/protocol.gd")
signal replied(message: Dictionary)
var ws := WebSocketPeer.new()
var view := {}
var waiting := false
var last_error := ""
var _ticket := ""
var _sent_join := false
var _queue: Array = []
## Optional trust for wss:// (a test CA, say); null means the platform's verified defaults. Unsafe options are refused.
var tls_options: TLSOptions

func open(url: String, ticket: String) -> Error:
	close()
	if not (url.begins_with("ws://") or url.begins_with("wss://")) or ticket.is_empty(): return ERR_INVALID_PARAMETER
	_ticket = ticket
	last_error = ""
	ws = WebSocketPeer.new()
	if tls_options != null and tls_options.is_unsafe_client(): return ERR_INVALID_PARAMETER
	return ws.connect_to_url(url, tls_options)

func close() -> void:
	if ws.get_ready_state() in [WebSocketPeer.STATE_OPEN, WebSocketPeer.STATE_CONNECTING]: ws.close(1000, "done")
	_sent_join = false;waiting = false;_queue.clear();_ticket = ""

func joined() -> bool: return not view.is_empty() and ws.get_ready_state() == WebSocketPeer.STATE_OPEN

## Queues a preparation action; `op` is this client's id for it (letters, digits, _ and -; reuse it to retry).
func prepare(op: String, action: String, payload: Dictionary) -> void:
	_queue.append({type = "prepare", op = op, action = action, payload = payload})

## A fresh op id for a new action.
static func new_op() -> String:
	return Crypto.new().generate_random_bytes(9).hex_encode()

func poll() -> void:
	ws.poll()
	var state := ws.get_ready_state()
	if state == WebSocketPeer.STATE_CLOSED:
		if last_error == "": last_error = "connection_lost" if _sent_join else "connection_failed"
		return
	if state != WebSocketPeer.STATE_OPEN: return
	if not _sent_join:
		_sent_join = true;waiting = true
		ws.send_text(JSON.stringify({type = "join", version = Protocol.VERSION, content = Protocol.CONTENT_VERSION, ticket = _ticket}))
		_ticket = "" # (single-use: never kept after sending)
	while ws.get_available_packet_count() > 0:
		var parsed: Variant = JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if not parsed is Dictionary: continue
		waiting = false
		if parsed.get("ok") == true and parsed.get("view") is Dictionary: view = parsed.view
		elif parsed.get("ok") == false: last_error = String(parsed.get("reason", "refused"))
		replied.emit(parsed)
	if not waiting and not _queue.is_empty() and not view.is_empty():
		waiting = true
		ws.send_text(JSON.stringify(_queue.pop_front()))
