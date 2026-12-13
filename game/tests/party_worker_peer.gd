extends SceneTree
## Controlled main-thread render-equivalent stall; transport may not refresh held intent.
var client:RefCounted
var phase:=0
var sequence:=0
var deadline:=0
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	client=preload("res://network/authority_enet_client.gd").new()
	var ca:=X509Certificate.new();check(ca.load(args[1])==OK,"fixture CA")
	client.tls_options=TLSOptions.client(ca)
	client.received.connect(_received)
	check(client.open("dtls://localhost:"+args[0],"loopback-test-0")==OK,"verified native open")
	deadline=Time.get_ticks_msec()+12000
func _received(message:Dictionary)->void:
	if message.get("type")=="joined":client.send_ready()
	if message.get("type")=="snapshot" and message.state.phase=="active" and phase==0:phase=1
	if message.get("ok")==false:check(false,"unexpected authority refusal");quit(1)
func _process(_delta:float)->bool:
	client.poll()
	if phase==1:
		phase=2;sequence=1
		check(client.send_input({seq=sequence,move=[1,0],aim=[0,-1],action="",guard=true,attack_held=false})==OK,"intent accepted before stall")
		print("STALL_START ",Time.get_unix_time_from_system())
		OS.delay_msec(5500)
		print("STALL_END ",Time.get_unix_time_from_system())
		client.poll()
		check(client.get_ready_state()==1,"transport remains connected across main-thread stall")
		var state:Dictionary=client.latest_snapshot
		var mine:Array=state.get("members",[]).filter(func(m):return int(m.id)==client.actor_id)
		check(not mine.is_empty() and mine[0].connected,"heartbeat does not depend on renderer")
		var hunters:Array=state.get("hunters",[]).filter(func(h):return int(h.id)==client.actor_id)
		check(not hunters.is_empty() and int(hunters[0].ack)==1,"queued intent processed while main thread stalls")
		check(not hunters.is_empty() and not hunters[0].guard,"background IO cannot refresh stale held guard")
		client.leave();phase=3
	if phase==3 and client.get_ready_state()==3:
		print("WORKER_PROBE ",JSON.stringify({failed=failed}));quit(0 if failed==0 else 1)
	if Time.get_ticks_msec()>deadline:check(false,"worker fixture timeout");client.close();quit(1)
	return false
