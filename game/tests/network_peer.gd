extends SceneTree
const Client := preload("res://tests/traced_authority_client.gd")
var client:RefCounted = Client.new()
var seq := 0
var next_input := 0
var pending := {}
var field_mode:=false
var leave_file:=""
var leaving:=false
var ready_file:=""
var ready_sent:=false
var pause_after_first:=false
var actions_paused:=false
var pause_done:=false
var resume_file:=""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	field_mode=args.has("--field")
	pause_after_first=args.has("--pause-after-first")
	for arg in args:
		if arg.begins_with("--resume-file="):resume_file=arg.trim_prefix("--resume-file=")
		if arg.begins_with("--dtls-ca="):
			var certificate:=X509Certificate.new()
			if certificate.load(arg.trim_prefix("--dtls-ca="))!=OK:printerr("FAIL fixture trust");quit(1);return
			client=load("res://tests/traced_enet_client.gd").new()
			client.tls_options=TLSOptions.client(certificate)
			client.input_delivered.connect(func(sequence:int,_source:String):_delivery(sequence))
		if arg.begins_with("--leave-file="):leave_file=arg.trim_prefix("--leave-file=")
		if arg.begins_with("--ready-file="):ready_file=arg.trim_prefix("--ready-file=")
	client.received.connect(_received)
	var opened:Error=client.open(("dtls://localhost:" if client.has_signal("input_delivered") else "ws://127.0.0.1:") + args[0],args[1],args[2] if args.size() > 2 else "sword_and_shield")
	if opened != OK:
		printerr("FAIL raw client open: ",error_string(opened))
		quit(1)

func _received(message: Dictionary) -> void:
	if message.get("type")!="snapshot":print("WIRE ",preload("res://tests/wire_trace.gd").encode(message))
	if message.get("type")=="joined":
		seq=int(message.next_seq)-1
		ready_sent=false
	if message.get("type")=="left":quit(0)
	if message.get("type")=="snapshot" and pause_after_first and not pause_done and message.state.creatures.any(func(c):return c.monster.state=="dead"):
		actions_paused=true;pause_done=true
	if message.get("type") == "ack" and message.ok:
		_delivery(int(message.seq))
	if not message.get("ok",true) and message.get("reason")!="progression_busy":
		quit(0)

func _delivery(sequence:int)->void:
	if not pending.has(sequence):return
	print("LATENCY_US ",Time.get_ticks_usec()-int(pending[sequence]));pending.erase(sequence)

func _process(_delta: float) -> bool:
	client.poll()
	if actions_paused and resume_file!="" and FileAccess.file_exists(resume_file):actions_paused=false
	if leaving:return false
	if leave_file!="" and FileAccess.file_exists(leave_file):
		if client.actor_id:
			client.leave();leaving=true
		return false
	if field_mode and client.actor_id and client.latest_snapshot.get("phase")=="waiting" and not ready_sent and (ready_file=="" or FileAccess.file_exists(ready_file)):
		client.send_ready();ready_sent=true
	if field_mode and client.latest_snapshot.get("phase","")!="active":return false
	if client.actor_id and Time.get_ticks_msec() >= next_input:
		seq += 1
		pending[seq] = Time.get_ticks_usec()
		var command := {"seq":seq,"move":[0.5,0],"guard":false,"attack_held":false,
			"action":"attack" if seq % 5 == 1 else "","aim":[0,0]}
		if field_mode:
			var state:Dictionary=client.latest_snapshot
			var mine:Array=state.hunters.filter(func(h):return int(h.id)==client.actor_id)
			if mine.is_empty():return false
			var target_id:int=int(state.targets.get(str(client.actor_id),0))
			var targets:Array=state.creatures.filter(func(c):return int(c.spawn)==target_id)
			if targets.is_empty():return false
			var displacement:=preload("res://network/protocol.gd").vector(targets[0].monster.pos)-preload("res://network/protocol.gd").vector(mine[0].pos)
			command.move=preload("res://network/protocol.gd").pair(displacement.normalized()) if displacement.length()>2.0 else [0,0]
			command.action=""
			command.attack_held=displacement.length()<=2.8
			if actions_paused:command.move=[0,0];command.attack_held=false;command.action=""
		if client.send_input(command) != OK:
			quit(1)
		next_input = Time.get_ticks_msec() + 100
	return false
