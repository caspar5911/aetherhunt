extends RefCounted
## One binding's bounded, ordered datagram intents. No socket, scene or wall clock.
## The adapter submits at most one command per authority tick, steps combat, then
## transmits the reply. Cached retries never submit the same action a second time.
const Protocol:=preload("res://network/protocol.gd")
const WINDOW:=32
const REPLAY_LIMIT:=128
const MAX_AGE_TICKS:=15
var _next_seq:int
var next_seq:int:
	get:return _next_seq
var _pending:Dictionary={}
var _replies:Dictionary={}
var _reply_order:Array[int]=[]
var _last_tick:=-1
var _last_consume_tick:=-1
var _error:=""

func _init(first_sequence:int=1)->void:
	_next_seq=first_sequence
	if not Protocol.integer(first_sequence,1):_error="invalid_delivery"

func pending_count()->int:return _pending.size()
func reply_count()->int:return _replies.size()

func retire()->void:
	_fail("connection_expired")

func _fail(reason:String)->Dictionary:
	_error=reason
	_pending.clear();_replies.clear();_reply_order.clear()
	return Protocol.reject(reason)

func _guard(tick:int)->String:
	if _error!="":return _error
	if tick<0 or tick<_last_tick:
		_fail("invalid_clock")
		return _error
	_last_tick=tick
	for entry:Dictionary in _pending.values():
		# Same boundary as existing held-input neutralization: age15 is valid.
		if tick-int(entry.arrived)>MAX_AGE_TICKS:
			_fail("delivery_expired")
			return _error
	return ""

func push(command:Dictionary,tick:int)->Dictionary:
	var reason:=_guard(tick)
	if reason!="":return Protocol.reject(reason)
	if not Protocol.valid_command(command):return Protocol.reject("invalid_command")
	var sequence:=int(command.seq)
	if _replies.has(sequence):
		var saved:Dictionary=_replies[sequence]
		if saved.command!=command:return _fail("conflicting_sequence")
		return {ok=true,status="replay",reply=saved.reply.duplicate(true)}
	if sequence<_next_seq:return Protocol.reject("old_sequence")
	if _pending.has(sequence):
		if _pending[sequence].command!=command:return _fail("conflicting_sequence")
		return {ok=true,status="queued"} # Never refresh the original arrival age.
	if sequence-_next_seq>=WINDOW or _pending.size()>=WINDOW:return Protocol.reject("delivery_window")
	_pending[sequence]={command=command.duplicate(true),arrived=tick}
	return {ok=true,status="queued"}

func consume(submit:Callable,tick:int)->Dictionary:
	var reason:=_guard(tick)
	if reason!="":return Protocol.reject(reason)
	if tick==_last_consume_tick:return {ok=true,applied=false}
	_last_consume_tick=tick
	if not _pending.has(_next_seq):return {ok=true,applied=false}
	if not submit.is_valid():return _fail("invalid_authority_reply")
	var command:Dictionary=_pending[_next_seq].command
	# Keep queue/replay identity detached from caller and authority mutations.
	var reply:Variant=submit.call(command.duplicate(true))
	if not reply is Dictionary or not reply.get("ok") is bool:return _fail("invalid_authority_reply")
	if not reply.ok:
		if not Protocol.keys_exact(reply,["ok","reason"]) or not Protocol.text_id(reply.reason):return _fail("invalid_authority_reply")
		if reply.reason=="rate":return {ok=true,applied=false}
		return _fail(reply.reason)
	if not Protocol.keys_exact(reply,["ok","seq","tick"]) or not Protocol.integer(reply.seq,1) \
			or int(reply.seq)!=_next_seq or not Protocol.integer(reply.tick) or int(reply.tick)!=tick:
		return _fail("invalid_authority_reply")
	_replies[_next_seq]={command=command.duplicate(true),reply=reply.duplicate(true)}
	_reply_order.append(_next_seq)
	_pending.erase(_next_seq)
	_next_seq+=1
	if _reply_order.size()>REPLAY_LIMIT:_replies.erase(_reply_order.pop_front())
	return {ok=true,applied=true,command=command.duplicate(true),reply=reply.duplicate(true)}
