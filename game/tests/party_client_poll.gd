extends SceneTree
const Client:=preload("res://network/authority_client.gd")
const Session:=preload("res://network/authority_session.gd")
var failed:=0
var snapshots:Array=[]
var left_seen:=false
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:run.call_deferred()
func run()->void:
	var listener:=TCPServer.new();check(listener.listen(0,"127.0.0.1")==OK,"test socket listens on loopback")
	var client:=Client.new()
	client.received.connect(func(message):
		if message.get("type")=="snapshot":snapshots.append(int(message.state.tick))
		if message.get("type")=="left":left_seen=true)
	check(client.open("ws://127.0.0.1:%d" % listener.get_local_port(),"batch-fixture")==OK,"real client opens")
	var peer:WebSocketPeer
	var deadline:=Time.get_ticks_msec()+5000
	var joined:=false
	while Time.get_ticks_msec()<deadline and not joined:
		client.poll()
		if peer==null and listener.is_connection_available():
			peer=WebSocketPeer.new();peer.accept_stream(listener.take_connection())
		if peer!=null:
			peer.poll()
			if peer.get_ready_state()==WebSocketPeer.STATE_OPEN and peer.get_available_packet_count()>0:
				peer.get_packet();joined=true
		await process_frame
	check(joined,"real join reaches the test socket")
	if not joined:quit(1);return
	var session:=Session.new({mode="field",party_size=1});session.join("fixture");session.set_ready(1,true)
	peer.send_text(JSON.stringify({type="joined",ok=true,actor_id=1,next_seq=1,resumed=false}))
	for tick in 3:
		session.step();peer.send_text(JSON.stringify({type="snapshot",state=session.snapshot()}))
	for frame in 6:peer.poll();await process_frame
	client.poll()
	check(snapshots==[3],"one poll presents only the newest validated snapshot")
	check(int(client.latest_snapshot.get("tick",-1))==3,"latest state retains the newest clock")
	peer.send_text(JSON.stringify({type="left",ok=true}))
	for frame in 3:peer.poll();await process_frame
	client.poll()
	check(left_seen,"application receives final leave before initiating close")
	client.ws.close();listener.stop()
	print("Party client poll: %d failed" % failed)
	quit(0 if failed==0 else 1)
