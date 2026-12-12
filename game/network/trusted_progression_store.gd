extends RefCounted
## Only instantiated by dedicated authority, not the playable solo client.
const Rules := preload("res://simulation/progression_rules.gd")
var port := 0
var token := ""
var unavailable_until := 0

func _init() -> void:
	port = int(OS.get_environment("AETHERHUNT_PROGRESSION_PORT"))
	token = OS.get_environment("AETHERHUNT_AUTHORITY_TOKEN")

const JOIN_DEADLINE_MS := 750

func request(method: String, args: Dictionary) -> Dictionary:
	if port < 1 or token.length() < 32: return Rules.fail("trusted_service_unconfigured")
	if Time.get_ticks_msec() < unavailable_until: return Rules.fail("trusted_service_backoff")
	var peer := StreamPeerTCP.new()
	if peer.connect_to_host("127.0.0.1",port) != OK: return Rules.fail("trusted_service_unavailable")
	# Commits run beside combat and keep an ordered retry queue, so they wait at most 100 ms. Ticket redemption
	# and profile loads happen only at join; redemption is single-use, so a late ack would turn a valid invitation
	# into a replay. Those wait up to JOIN_DEADLINE_MS instead.
	var deadline := Time.get_ticks_msec()+(JOIN_DEADLINE_MS if method in ["redeem","profile"] else 100)
	var sent := false
	var bytes := PackedByteArray()
	while Time.get_ticks_msec() < deadline:
		peer.poll()
		if peer.get_status() == StreamPeerTCP.STATUS_ERROR: break
		if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			if not sent:
				if peer.put_data((JSON.stringify({"token":token,"method":method,"args":args})+"\n").to_utf8_buffer()) != OK: break
				sent = true
			if peer.get_available_bytes() > 0:
				var chunk := peer.get_data(peer.get_available_bytes())
				if chunk[0] != OK: break
				bytes.append_array(chunk[1])
				if bytes.size() > 1048576: break
				if bytes.has(10):
					var json := JSON.new()
					if json.parse(bytes.get_string_from_utf8().strip_edges()) != OK or not json.data is Dictionary: break
					var r: Dictionary = json.data
					if not r.get("ok") is bool: break
					if not r.ok: return Rules.fail("trusted_request_rejected")
					var field: String = {"profile":"profile","commit":"receipt","redeem":"owner"}.get(method,"")
					if not preload("res://network/protocol.gd").keys_exact(r,["ok",field]): break
					if method == "profile" and r.profile != null:
						var migrated:=Rules.migrate(r.profile)
						if not migrated.ok:break
						r.profile=migrated.profile
					if method == "commit" and not r.receipt is Dictionary: break
					if method == "redeem" and (not r.owner is String or r.owner.is_empty()): break
					return r
		OS.delay_msec(1)
	unavailable_until = Time.get_ticks_msec()+2000
	return Rules.fail("trusted_service_no_ack")

func load_owner(owner: String) -> Dictionary:
	var result := request("profile",{"owner":owner})
	if result.ok and result.profile == null: result.profile = Rules.fresh(owner)
	return result

func transact(p: Dictionary, op: String, type: String, payload: Dictionary) -> Dictionary:
	var result := Rules.apply(p,op,type,payload)
	if not result.ok: return result
	var committed := request("commit",{"owner":p.owner,"op":op,"type":type,"payload":payload,"expected":int(p.revision),"profile":result.profile,"receipt":result.receipt})
	if not committed.ok: return committed
	# A lost acknowledgment may have committed; exact retry returns the original receipt.
	if Rules.canonical(committed.receipt) != Rules.canonical(result.receipt): return Rules.fail("receipt_mismatch")
	return result
