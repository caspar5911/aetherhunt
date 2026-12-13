extends "res://network/authority_client.gd"
## Native verified datagram path. Shared validation/read models remain unchanged.
##
## A small IO worker keeps the link serviced while the render thread is busy: it
## drains the socket, releases acknowledged retries, re-sends the exact original
## unacknowledged intents every RETRY_MS (a bounded batch, oldest first), sends join/heartbeat and queues every
## received event for the main thread. It never creates or refreshes an intent:
## only the main thread enqueues commands, so a stalled renderer leaves held
## input to the authority's existing stale-input reset. All link access happens
## under one mutex. Signals are emitted only on the main thread, after unlocking.
##
## While running, the worker thread holds a reference to this client (Godot4.7.2
## cannot join a thread from PREDELETE). It exits by itself once the link closes;
## poll(), get_ready_state() and close() reap it.
const Link:=preload("res://network/dtls_link.gd")
const Invite:=preload("res://client/party/party_invite.gd")
signal input_delivered(sequence:int,source:String)
const RETRY_MS:=20
const RETRY_BATCH:=4 # (at most this many resends per RETRY_MS round, oldest first: a slow authority gets no retry storm)
const WINDOW:=32
const IO_INTERVAL_MS:=4
const INBOX_LIMIT:=512
const SNAPSHOT_BACKLOG:=64
## Tests and threadless platforms service the link from poll() instead.
var use_worker:=true
## Measurement only: keep the exact time each receipt released its retry.
var record_delivery_times:=false
var _delivery_usec:Dictionary={}
var link:RefCounted=Link.new()
var _peer:ENetPacketPeer
var _pending:Dictionary={}
var _next_send:=1
var _retry_at:=0
var _delivery_failed:=false
var _mutex:=Mutex.new()
var _thread:Thread
var _io_stop:=false
var _worker_started:=false
const HANDSHAKE_RETRIES:=2
var _address:={}
var _handshake_retries:=0
var _io_failed:=false
var _inbox:Array=[]
var _io_delivered:Array[int]=[]
var _released:Dictionary={}
var _collecting:=false
var _deferred:Array=[]

func get_ready_state()->int:
	_mutex.lock()
	var state:int=link.get_ready_state()
	_mutex.unlock()
	if state==Link.CLOSED:_reap_worker(true)
	return state

func supports_endpoint(url:String)->bool:return not Invite.datagram_address(url).is_empty()

func pending_inputs()->int:
	_mutex.lock()
	var count:=_pending.size()
	_mutex.unlock()
	return count

## Measurement only: the receipt time for a delivered sequence, once.
func take_delivery_usec(sequence:int)->int:
	_mutex.lock()
	var at:int=_delivery_usec.get(sequence,-1);_delivery_usec.erase(sequence)
	_mutex.unlock()
	return at

func worker_running()->bool:return _thread!=null and _thread.is_alive()

## Joins the worker. Never call while holding the mutex: the worker needs it to exit.
func _reap_worker(stop:bool)->void:
	if _thread==null:return
	if stop:
		_mutex.lock();_io_stop=true;_mutex.unlock()
	elif _thread.is_alive():return
	_thread.wait_to_finish();_thread=null

func close()->void:
	_reap_worker(true)
	_mutex.lock()
	link.close();_pending.clear();_ticket="";_peer=null
	_inbox.clear();_io_delivered.clear();_released.clear()
	_mutex.unlock()

func open(url:String,ticket:String,weapon_id:String="sword_and_shield")->Error:
	close()
	var address:=Invite.datagram_address(url)
	if address.is_empty():return ERR_INVALID_PARAMETER
	_reset_connection(ticket,weapon_id)
	_next_send=1;_retry_at=0;_delivery_failed=false;_io_failed=false;_io_stop=false
	link=Link.new()
	_worker_started=false
	_address=address;_handshake_retries=0
	return link.open(address.host,address.port,tls_options)

## A link that fails before it ever connected (DTLS handshake error or connect timeout) is reopened, at most
## HANDSHAKE_RETRIES times: nothing was sent yet, so the invitation is still unredeemed. Caller holds the mutex.
func _retry_handshake(events:Array)->bool:
	if _peer!=null or _handshake_retries>=HANDSHAKE_RETRIES or _address.is_empty():return false
	var failure:=events.filter(func(e):return e.type=="error" and e.get("reason","") in ["dtls_error","connect_timeout"])
	if failure.is_empty():return false
	_handshake_retries+=1
	print("DTLS_RETRY ",failure[0].reason," attempt=",_handshake_retries+1)
	link.close();link=Link.new()
	if link.open(_address.host,_address.port,tls_options)!=OK:return false
	return true

## The DTLS handshake runs on the main thread (pinned4.7.2 fails it from a worker
## thread); an established link is then serviced by the worker.
func _start_worker()->void:
	if not use_worker or _worker_started or link.get_ready_state()!=Link.OPEN:return
	_worker_started=true
	_thread=Thread.new()
	if _thread.start(_io_loop.bind(self))!=OK:_thread=null # Synchronous fallback.

func _delivery_error()->void:
	if _delivery_failed:return
	_delivery_failed=true;close()
	received.emit(Protocol.reject("connection_stalled"))

func send_input(command:Dictionary)->Error:
	_mutex.lock()
	var outcome:Array=_send_input_locked(command)
	_mutex.unlock()
	if outcome[1]:_delivery_error()
	return outcome[0]

## Returns [error, fail_closed].
func _send_input_locked(command:Dictionary)->Array:
	var open_session:bool=actor_id and link.get_ready_state()==Link.OPEN
	if not Protocol.valid_command(command):return [ERR_INVALID_PARAMETER,open_session]
	if not open_session:return [ERR_UNCONFIGURED,false]
	if int(command.seq)!=_next_send:return [ERR_INVALID_PARAMETER,true]
	if _pending.size()>=WINDOW:return [ERR_BUSY,true]
	var intent:=command.duplicate(true)
	intent.revive=command.get("revive",false)
	var error:Error=link.send(_peer,{type="input",command=intent},1)
	if error!=OK:return [error,true]
	_pending[_next_send]={command=intent,sent_at=Time.get_ticks_msec()}
	_next_send+=1
	return [OK,false]

func send_ready(value:bool=true)->Error:
	if not actor_id:return ERR_UNCONFIGURED
	_mutex.lock()
	var error:Error=link.send(_peer,{type="ready",ready=value},0)
	_mutex.unlock()
	return error

func leave()->Error:
	if not actor_id:return ERR_UNCONFIGURED
	_mutex.lock()
	var error:Error=link.send(_peer,{type="leave"},0)
	_mutex.unlock()
	return error

func _delivered(sequence:int,source:String)->void:
	if not _pending.has(sequence):return
	_pending.erase(sequence)
	if record_delivery_times:_delivery_usec[sequence]=Time.get_ticks_usec()
	if _collecting:_deferred.append(["delivered",sequence,source])
	else:input_delivered.emit(sequence,source)

func receive_message(message:Variant,emit_message:bool=true)->bool:
	if not message is Dictionary:return false
	if message.get("type")=="ack" and message.get("ok")==true:
		if not Protocol.keys_exact(message,["type","ok","seq","tick"]) or not message.ok is bool \
				or not Protocol.integer(message.seq,1) or not Protocol.integer(message.tick):return false
		var sequence:=int(message.seq)
		# The IO worker may already have released this exact receipt's retry.
		if not _pending.has(sequence) and not _released.has(sequence):return false
		_delivered(sequence,"ack")
	if message.get("type")=="snapshot":
		if not actor_id:return false # Independent snapshot channel may overtake admission.
		if not Protocol.keys_exact(message,["type","state"]) or not Protocol.valid_snapshot(message.state):return false
		for hunter in message.state.hunters:
			if int(hunter.id)==actor_id and int(hunter.ack)>=_next_send:return false
	var accepted:=super.receive_message(message,false)
	if not accepted:return false
	if message.get("type")=="heartbeat":return true
	if message.get("type")=="joined":
		_pending.clear();_next_send=last_ack+1;_retry_at=0
	elif message.get("type")=="snapshot":
		for hunter in message.state.hunters:
			if int(hunter.id)!=actor_id:continue
			var watermark:=int(hunter.ack)
			for sequence:int in _pending.keys():
				if sequence<=watermark:_delivered(sequence,"snapshot")
			last_ack=maxi(last_ack,watermark)
	if emit_message:
		if _collecting:_deferred.append(["received",message])
		else:received.emit(message)
	return true

func poll()->void:
	_mutex.lock()
	if _thread==null:_io_step()
	var events:Array=_inbox;_inbox=[]
	if _retry_handshake(events):events=events.filter(func(e):return e.type!="error" and e.type!="disconnected")
	var failed:=_io_failed
	_released.clear()
	for sequence in _io_delivered:
		_released[sequence]=true
		_deferred.append(["delivered",sequence,"ack"])
	_io_delivered.clear()
	_collecting=true
	var snapshot_pending:=false
	var terminal:=false
	for event:Dictionary in events:
		match event.type:
			"error","disconnected":terminal=true;snapshot_pending=false
			"packet":
				var message:Dictionary=event.message
				var expected:int=2 if message.get("type")=="snapshot" else (1 if message.get("type")=="ack" and message.get("ok")==true else 0)
				if event.channel!=expected:failed=true;terminal=true;snapshot_pending=false;break
				if message.get("type")=="snapshot":
					if receive_message(message,false):snapshot_pending=true;_accepted_snapshot_packet(event.text)
				elif receive_message(message):
					if message.get("type")=="left" or (message.get("ok")==false and message.get("reason")!="progression_busy"):
						terminal=true;snapshot_pending=false
		if terminal:break
	_collecting=false
	var deferred:=_deferred;_deferred=[]
	_mutex.unlock()
	_reap_worker(false)
	if not failed and not terminal:_start_worker()
	for entry:Array in deferred:
		if entry[0]=="delivered":input_delivered.emit(entry[1],entry[2])
		else:received.emit(entry[1])
	if failed:_delivery_error();return
	if terminal:close();return
	if snapshot_pending:received.emit({type="snapshot",state=latest_snapshot})

func _io_loop(_keep_alive:RefCounted)->void:
	while true:
		_mutex.lock()
		if _io_stop or _io_failed or link.get_ready_state()==Link.CLOSED:
			_mutex.unlock();return
		_io_step()
		_mutex.unlock()
		OS.delay_msec(IO_INTERVAL_MS)

## Link service, receipts and retransmission. Caller holds the mutex.
func _io_step()->void:
	if _io_failed:return
	for event:Dictionary in link.poll():
		if event.type=="connected":_peer=event.peer
		elif event.type=="packet" and event.channel==1:
			var message:Dictionary=event.message
			if message.get("type")=="ack" and message.get("ok")==true and Protocol.keys_exact(message,["type","ok","seq","tick"]) \
					and Protocol.integer(message.seq,1) and Protocol.integer(message.tick) and _pending.has(int(message.seq)):
				_pending.erase(int(message.seq));_io_delivered.append(int(message.seq))
				if record_delivery_times:_delivery_usec[int(message.seq)]=Time.get_ticks_usec()
		if event.type=="packet" and event.message.get("type")=="snapshot":
			# Snapshots are replaceable: a slow renderer still sees every recent frame,
			# but a long stall keeps only the newest SNAPSHOT_BACKLOG of them.
			var waiting:Array[int]=[]
			for index in _inbox.size():
				var queued:Dictionary=_inbox[index]
				if queued.type=="packet" and queued.message.get("type")=="snapshot":waiting.append(index)
			if waiting.size()>=SNAPSHOT_BACKLOG:_inbox.remove_at(waiting[0])
		_inbox.append(event)
		if _inbox.size()>INBOX_LIMIT:_io_failed=true;return
	if link.get_ready_state()!=Link.OPEN:return
	var now:=Time.get_ticks_msec()
	if not _join_sent and now>=_retry_join_at:
		_join_sent=link.send(_peer,{type="join",ticket=_ticket,weapon_id=_weapon_id,version=Protocol.VERSION,content=Protocol.CONTENT_VERSION},0)==OK
	if actor_id and now>=_heartbeat_at:
		if link.send(_peer,{type="heartbeat"},0)==OK:_heartbeat_at=now+500
	if actor_id and now>=_retry_at:
		_retry_at=now+RETRY_MS
		# (least recently sent first, so a backlog is resent round-robin and no input starves)
		var due:Array=_pending.values().filter(func(entry):return now-int(entry.sent_at)>=RETRY_MS)
		due.sort_custom(func(x,y):return int(x.sent_at)<int(y.sent_at))
		for entry:Dictionary in due.slice(0,RETRY_BATCH):
			if link.send(_peer,{type="input",command=entry.command},1)!=OK:_io_failed=true;return
			entry.sent_at=now
