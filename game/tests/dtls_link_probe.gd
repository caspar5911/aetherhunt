extends SceneTree
var link:RefCounted
var server:=false
var mode:=""
var deadline:=0
var started:=-1
var next_input:=0
var next_ping:=0
var next_snapshot:=0
var remote:ENetPacketPeer
var clients:Dictionary={}
var input_sent:=0
var input_echoes:=0
var controls:=0
var snapshots:=0
var connected:=0
var last_input:=0
var max_input_ms:=0.0
var sent_at:Dictionary={}
var failed:=0
var precision_seen:=false
const PRECISION:='{"type":"precision","tiny":0.000769950274843723}'
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)

func _initialize()->void:
	if not ResourceLoader.exists("res://network/dtls_link.gd"):
		check(false,"protected datagram link unavailable");quit(1);return
	link=load("res://network/dtls_link.gd").new()
	var args:=OS.get_cmdline_user_args()
	server=args[0]=="server"
	var certificate:=X509Certificate.new()
	check(certificate.load(args[1])==OK,"fixture certificate loads")
	deadline=Time.get_ticks_msec()+90000
	if server:
		var key:=CryptoKey.new();check(key.load(args[2])==OK,"fixture private key loads")
		check(link.listen(0,certificate,key)==OK,"verified server listens")
		print("READY ",link.get_local_port())
	else:
		mode=args[3];deadline=Time.get_ticks_msec()+8000
		var host:="127.0.0.1" if mode=="wrong-hostname" else "localhost"
		var trust:TLSOptions=TLSOptions.client(certificate) if mode!="default-ca" else null
		check(link.open(host,int(args[2]),trust)==OK,"verified client opens")

func _process(_delta:float)->bool:
	if link==null:return false
	var batch:Array=link.poll()
	check(batch.size()<=128,"bounded poll event batch")
	for event:Dictionary in batch:
		match event.type:
			"connected":
				connected+=1
				if server:
					clients[event.peer]=false;print("SERVER_CONNECTED")
				else:
					remote=event.peer
					if mode in ["malformed","oversize"]:
						var bytes:PackedByteArray=("AHU0{}" if mode=="malformed" else "AHU1"+"x".repeat(1025)).to_ascii_buffer()
						remote.send(0,bytes,ENetPacketPeer.FLAG_RELIABLE)
					elif mode=="flood":
						for index in 400:remote.send(1,"AHU1{\"type\":\"input\",\"id\":1}".to_ascii_buffer(),ENetPacketPeer.FLAG_UNSEQUENCED)
					else:
						check(link.send(remote,{type="forged_snapshot"},2)==ERR_INVALID_PARAMETER,"client cannot send snapshot channel")
						check(link.send(remote,{blob="b".repeat(1025)},1)==ERR_INVALID_PARAMETER,"client outbound byte bound")
						check(link.send(remote,{type="start",canary="AETHER_LINK_ENCRYPTED_CANARY"},0)==OK,"control send")
			"packet":
				var message:Dictionary=event.message
				if server:
					if message.get("type")=="start":
						check(event.channel==0 and event.flags&ENetPacketPeer.FLAG_RELIABLE,"reliable control channel")
						clients[event.peer]=true
						event.peer.send(0,("AHU1"+PRECISION).to_ascii_buffer(),ENetPacketPeer.FLAG_RELIABLE)
						link.send(event.peer,{type="started"},0)
					elif message.get("type")=="input":
						check(event.channel==1 and not event.flags&ENetPacketPeer.FLAG_RELIABLE,"unreliable input channel")
						link.send(event.peer,{type="echo",id=message.id},1)
					elif message.get("type")=="ping":link.send(event.peer,{type="pong"},0)
				else:
					if message.get("type")=="precision":
						precision_seen=true;check(event.text==PRECISION,"real DTLS path retains exact original decimal text")
					elif message.get("type")=="started":started=Time.get_ticks_msec();print("ACTIVE")
					elif message.get("type")=="echo":
						check(event.channel==1 and not event.flags&ENetPacketPeer.FLAG_RELIABLE,"small echo stays independent")
						var id:=int(message.id)
						if sent_at.has(id):
							input_echoes+=1;max_input_ms=maxf(max_input_ms,float(Time.get_ticks_msec()-sent_at[id]));sent_at.erase(id)
					elif message.get("type")=="pong":controls+=1;check(event.channel==0,"control reply channel")
					elif message.get("type")=="snapshot":
						snapshots+=1
						check(event.channel==2 and not event.flags&ENetPacketPeer.FLAG_RELIABLE,"large snapshot never promoted to reliable fragmentation")
						check(event.text.length()>12000,"actual large original frame received")
			"disconnected":
				if server:
					clients.erase(event.peer);print("SERVER_CLOSED ",event.get("reason",""))
	var now:=Time.get_ticks_msec()
	if server and now>=next_snapshot:
		next_snapshot=now+50
		for peer in clients:
			if clients[peer]:link.send(peer,{type="snapshot",payload="s".repeat(12000)},2)
	if not server and started>=0:
		if now-started<3000 and now>=next_input:
			input_sent+=1;sent_at[input_sent]=now;next_input=now+50
			check(link.send(remote,{type="input",id=input_sent},1)==OK,"small input send")
		if now-started<3000 and now>=next_ping:link.send(remote,{type="ping"},0);next_ping=now+400
		if now-started>=5000:
			check(precision_seen,"exact original-text round trip observed")
			check(input_sent>=45 and input_echoes>=30 and controls>=4 and snapshots>=4,"small traffic continues alongside large replaceable snapshots under loss")
			check(max_input_ms<500,"large snapshots cannot impose a long reliable backlog on small traffic")
			print("PROBE ",JSON.stringify({connected=connected,input_sent=input_sent,input_echoes=input_echoes,controls=controls,snapshots=snapshots,max_input_ms=max_input_ms,original_text=precision_seen,failed=failed}))
			link.close();quit(0 if failed==0 else 1)
	if not server and mode in ["wrong-hostname","untrusted","default-ca"] and link.get_ready_state()==3:
		check(connected==0 and input_sent==0,"identity refused before input/admission")
		print("IDENTITY_REFUSED");quit(0 if failed==0 else 1)
	if not server and mode in ["malformed","oversize","flood"] and connected>0 and now+6000>deadline:
		print("INVALID_SENT");link.close();quit(0 if failed==0 else 1)
	if now>=deadline:
		check(false,"link fixture timed out");link.close();quit(1)
	return false
