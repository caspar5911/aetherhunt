extends RefCounted
## Verified low-level ENet/DTLS only. The server is deliberately loopback-bound.
## Match WebSocket ready-state values for the shared native presentation API.
const Frame:=preload("res://network/datagram_frame.gd")
const CONNECTING:=0
const OPEN:=1
const CLOSED:=3
const MAX_EVENTS:=128
## Per-peer inbound budget on the server, measured in time rather than per poll: a delayed poll
## must not read a legitimate backlog as a flood. A peer may send PEER_BURST packets plus
## PEER_RATE per second since its window opened; a window lasts PEER_WINDOW_MS.
const PEER_BURST:=256
const PEER_RATE:=400.0
const PEER_WINDOW_MS:=2000
const CHANNELS:=3
# The authority owns5s membership liveness and1s detached cleanup. Keep native
# fallback later, so it does not race the authenticated ownership handoff.
const FALLBACK_TIMEOUT_MS:=10000
var last_error:=""
var _host:=ENetConnection.new()
var _created:=false
var _server:=false
var _state:=CLOSED
var _peers:Dictionary={}
var _remote:ENetPacketPeer
var _dns_id:=IP.RESOLVER_INVALID_ID
var _port:=0
var _connect_deadline:=0
var _events:Array=[]
var _windows:Dictionary={} # peer -> {start: msec, count: packets}
var _last_poll_ms:=-1 # (packets read in a poll arrived after the previous one: a new window opens there)

func _notification(what:int)->void:
	# RefCounted self-method dispatch is unavailable at zero references in4.7.2.
	# Native members remain valid here; cleanup must not delegate to close().
	if what==NOTIFICATION_PREDELETE:
		if _dns_id!=IP.RESOLVER_INVALID_ID:IP.erase_resolve_item(_dns_id)
		if _created:_host.destroy()

func get_ready_state()->int:return _state
func get_local_port()->int:return _host.get_local_port() if _created else 0

static func valid_host(host:String)->bool:
	if host.is_empty() or host.length()>253:return false
	for character in host:
		if not character.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789.-":return false
	return true

func listen(port:int,certificate:X509Certificate,key:CryptoKey)->Error:
	close();last_error="";_server=true
	if port<0 or port>65535 or certificate==null or key==null:return ERR_INVALID_PARAMETER
	var error:=_host.create_host_bound("127.0.0.1",port,12,CHANNELS)
	if error!=OK:return error
	_created=true
	error=_host.dtls_server_setup(TLSOptions.server(key,certificate))
	if error!=OK:close();return error
	_state=OPEN
	return OK

func open(host:String,port:int,tls_options:TLSOptions=null)->Error:
	close();last_error="";_server=false
	if not valid_host(host) or port<1 or port>65535 or (tls_options!=null and (tls_options.is_unsafe_client() or tls_options.is_server())):return ERR_INVALID_PARAMETER
	var error:=_host.create_host(1,CHANNELS)
	if error!=OK:return error
	_created=true
	# Verification hostname remains the original DNS name, not its resolved IP.
	# Pinned4.7.2 exposes a null default but rejects null in native code.
	# Construct normal CA/hostname verification explicitly for ordinary clients.
	var verified_options:=tls_options if tls_options!=null else TLSOptions.client()
	error=_host.dtls_client_setup(host,verified_options)
	if error!=OK:close();return error
	_dns_id=IP.resolve_hostname_queue_item(host,IP.TYPE_IPV4)
	if _dns_id==IP.RESOLVER_INVALID_ID:close();return ERR_CANT_RESOLVE
	_port=port;_connect_deadline=Time.get_ticks_msec()+5000;_state=CONNECTING
	return OK

func _connect()->String:
	if _state!=CONNECTING:return ""
	if Time.get_ticks_msec()>=_connect_deadline:return "connect_timeout"
	if _dns_id==IP.RESOLVER_INVALID_ID:return ""
	var status:=IP.get_resolve_item_status(_dns_id)
	if status==IP.RESOLVER_STATUS_WAITING:return ""
	var address:=IP.get_resolve_item_address(_dns_id) if status==IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(_dns_id);_dns_id=IP.RESOLVER_INVALID_ID
	if address.is_empty():return "dns_failed"
	_remote=_host.connect_to_host(address,_port,CHANNELS)
	if _remote==null:return "connect_failed"
	_remote.set_timeout(32,FALLBACK_TIMEOUT_MS,FALLBACK_TIMEOUT_MS)
	return ""

func _drop(peer:ENetPacketPeer,reason:String)->Dictionary:
	_peers.erase(peer);_windows.erase(peer)
	if peer.is_active():peer.peer_disconnect_now()
	if peer==_remote:_remote=null;_state=CLOSED;last_error=reason
	return {type="disconnected",peer=peer,reason=reason}

func close(peer:ENetPacketPeer=null)->void:
	if peer!=null:
		if _peers.has(peer):_events.append(_drop(peer,"local_close"))
		return
	if _dns_id!=IP.RESOLVER_INVALID_ID:IP.erase_resolve_item(_dns_id);_dns_id=IP.RESOLVER_INVALID_ID
	if _created:_host.destroy()
	_created=false;_state=CLOSED;_remote=null;_peers.clear();_events.clear();_windows.clear();_last_poll_ms=-1

func send(peer:ENetPacketPeer,message:Dictionary,channel:int)->Error:
	if not _created or peer==null or not _peers.has(peer) or not peer.is_active() or peer.get_state()!=ENetPacketPeer.STATE_CONNECTED:return ERR_UNCONFIGURED
	if channel<0 or channel>=CHANNELS or (not _server and channel==2):return ERR_INVALID_PARAMETER
	var packet:=Frame.encode(message,Frame.MAX_SERVER if _server else Frame.MAX_INPUT)
	if packet.is_empty():return ERR_INVALID_PARAMETER
	# Default flags would promote a large packet to reliable fragmentation.
	var flags:int=[ENetPacketPeer.FLAG_RELIABLE,ENetPacketPeer.FLAG_UNSEQUENCED,ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT][channel]
	return peer.send(channel,packet,flags)

func _over_budget(peer:ENetPacketPeer,now:int,previous_poll:int)->bool:
	if not _windows.has(peer):_windows[peer]={}
	return budget_exceeded(_windows[peer],now,previous_poll)

## Count one packet read at `now` against a peer's window. A new window opens at the previous
## poll (not at `now`), so a backlog that built up during a slow poll is judged over the time it
## really took to arrive. Pure and deterministic for tests.
static func budget_exceeded(window:Dictionary,now:int,previous_poll:int)->bool:
	if window.is_empty() or now-int(window.start)>PEER_WINDOW_MS:
		var start:=previous_poll if previous_poll>=0 and previous_poll<=now else now
		window.start=maxi(start,now-PEER_WINDOW_MS);window.count=0
	window.count=int(window.count)+1
	return int(window.count)>PEER_BURST+int(PEER_RATE*float(now-int(window.start))/1000.0)

func poll()->Array:
	var events:Array=_events
	_events=[]
	if not _created:return events
	var poll_now:=Time.get_ticks_msec()
	var previous_poll:=_last_poll_ms
	_last_poll_ms=poll_now
	var reason:=_connect()
	if reason!="":
		close();last_error=reason;events.append({type="error",reason=reason});return events
	for index in maxi(0,MAX_EVENTS-events.size()):
		var event:=_host.service(0)
		if event[0]==ENetConnection.EVENT_NONE:break
		if event[0]==ENetConnection.EVENT_ERROR:
			# Preserve binding references for the adapter to detach before reuse.
			for peer:ENetPacketPeer in _peers:events.append({type="disconnected",peer=peer,reason="dtls_error"})
			close();last_error="dtls_error";events.append({type="error",reason=last_error});break
		var peer:ENetPacketPeer=event[1]
		match event[0]:
			ENetConnection.EVENT_CONNECT:
				_peers[peer]=true
				if peer.get_channels()!=CHANNELS or (not _server and peer!=_remote):
					events.append(_drop(peer,"invalid_channels"));continue
				peer.set_timeout(32,FALLBACK_TIMEOUT_MS,FALLBACK_TIMEOUT_MS)
				if not _server:_state=OPEN
				events.append({type="connected",peer=peer})
			ENetConnection.EVENT_DISCONNECT:
				if _peers.has(peer):
					_peers.erase(peer);_windows.erase(peer)
					if peer==_remote:_state=CLOSED;_remote=null;last_error="disconnected"
					events.append({type="disconnected",peer=peer,reason="disconnected"})
			ENetConnection.EVENT_RECEIVE:
				if not _peers.has(peer) or not peer.is_active():continue
				var channel:=int(event[3])
				var flags:=peer.get_packet_flags()
				var bytes:=peer.get_packet()
				if _server and channel==2:
					events.append(_drop(peer,"invalid_channels"));continue
				if _server and _over_budget(peer,poll_now,previous_poll):
					events.append(_drop(peer,"packet_rate"));continue
				var decoded:=Frame.decode(bytes,Frame.MAX_INPUT if _server else Frame.MAX_SERVER)
				if not decoded.ok:events.append(_drop(peer,"invalid_frame"));continue
				events.append({type="packet",peer=peer,channel=channel,flags=flags,text=decoded.text,message=decoded.message})
	if _created:_host.flush()
	if events.size()>MAX_EVENTS:
		_events.append_array(events.slice(MAX_EVENTS));events.resize(MAX_EVENTS)
	return events
