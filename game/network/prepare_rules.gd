extends RefCounted
## Online preparation messages (docs/superpowers/specs/2026-12-13-online-preparation-design.md): what a client may ask
## the preparation server, checked before anything reaches the trusted store. Pure, so it is unit-tested.
const Protocol := preload("res://network/protocol.gd")
const ACTIONS := ["craft","equip","socket","essence","variant","specialize"] # (never claim: its date comes from the client)
const OP_MAX := 40
const OPERATION_LIMIT := 100 # (progression_rules refuses longer operation ids)

## The saved operation id for a client's op.
static func operation(owner: String, op: String) -> String:
	return owner + ":prepare:" + op

## A client op id: 1..40 of [A-Za-z0-9_-] (no colon, so it can never take a hunt operation's shape).
static func valid_op(op: Variant) -> bool:
	if not op is String or op.is_empty() or op.length() > OP_MAX: return false
	for c in op:
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c == "_" or c == "-"): return false
	return true

## Whether every preparation operation of this owner fits the rules' limit (checked at join).
static func owner_fits(owner: String) -> bool:
	return not owner.is_empty() and operation(owner, "x".repeat(OP_MAX)).length() <= OPERATION_LIMIT

## A join message: {type:"join", version, content, ticket}.
static func valid_join(data: Variant) -> bool:
	return data is Dictionary and Protocol.keys_exact(data, ["type","version","content","ticket"]) and data.type == "join" \
		and data.version == Protocol.VERSION and data.content == Protocol.CONTENT_VERSION and data.ticket is String \
		and not data.ticket.is_empty() and data.ticket.length() <= 160

## A prepare message: {type:"prepare", op, action, payload}. The payload's own shape is checked by the rules.
static func valid_prepare(data: Variant) -> bool:
	return data is Dictionary and Protocol.keys_exact(data, ["type","op","action","payload"]) and data.type == "prepare" \
		and valid_op(data.op) and data.action is String and data.action in ACTIONS and data.payload is Dictionary \
		and data.payload.size() <= 4
