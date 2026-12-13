extends SceneTree
## Real native screen driven through Controls and its buttons; never sends combat packets directly.
var screen:Node
var leave_file:=""
var ready_file:=""
var capture_path:=""
var captured:=false
var capture_size:=Vector2i(1280,720)
var pending:Dictionary={}
var pause_after_first:=false
var actions_paused:=false
var pause_done:=false
var resume_file:=""

func _initialize()->void:call_deferred("_run")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	pause_after_first=args.has("--pause-after-first")
	var ca_path:=""
	for arg in args:
		if arg.begins_with("--resume-file="):resume_file=arg.trim_prefix("--resume-file=")
		if arg.begins_with("--dtls-ca="):ca_path=arg.trim_prefix("--dtls-ca=")
		if arg.begins_with("--leave-file="):leave_file=arg.trim_prefix("--leave-file=")
		if arg.begins_with("--ready-file="):ready_file=arg.trim_prefix("--ready-file=")
		if arg.begins_with("--capture="):capture_path=arg.trim_prefix("--capture=")
		if arg.begins_with("--capture-size="):
			var parts:=arg.trim_prefix("--capture-size=").split("x")
			if parts.size()==2:capture_size=Vector2i(int(parts[0]),int(parts[1]))
	if capture_path!="":preload("res://tests/capture_setup.gd").prepare(root,capture_size)
	# Explicit software-renderer capture option; production scene defaults stay exact.
	if capture_path!="" and OS.get_environment("AETHER_CAPTURE_3D_SCALE")=="0.5":root.scaling_3d_scale=.5
	screen=load("res://client/party/party_screen.gd").new()
	screen.client=load("res://tests/traced_enet_client.gd").new() if ca_path!="" else preload("res://tests/traced_authority_client.gd").new()
	if ca_path!="":
		var certificate:=X509Certificate.new()
		if certificate.load(ca_path)!=OK:printerr("FAIL fixture trust");quit(1);return
		screen.client.tls_options=TLSOptions.client(certificate)
		screen.client.input_delivered.connect(func(sequence:int,_source:String):
			if screen.client.sent.has(sequence):
				print("LATENCY_US ",Time.get_ticks_usec()-int(screen.client.sent[sequence]));screen.client.sent.erase(sequence))
	root.add_child(screen)
	screen.client.received.connect(_received)
	screen.weapon_id=args[2] if args.size()>2 else "sword_and_shield"
	screen.get("_kit").select(maxi(0,["sword_and_shield","aether_staff","marksman","crusher"].find(screen.weapon_id)))
	screen.invite_input.text=preload("res://client/party/party_invite.gd").create(("dtls://localhost:" if ca_path!="" else "ws://127.0.0.1:")+args[0],args[1])
	screen.join_button.pressed.emit()

func _received(message:Dictionary)->void:
	if message.get("type")!="snapshot":print("WIRE ",preload("res://tests/wire_trace.gd").encode(message))
	if message.get("type")=="snapshot":
		var state:Dictionary=message.state
		if screen.party_state.authority_tick!=int(state.tick):printerr("FAIL native view clock differs from presented frame");quit(1)
		for hunter in state.hunters:
			var model:RefCounted=screen.party_state.hunters.get(int(hunter.id))
			if model==null or absf(model.hp-float(hunter.hp))>.001:printerr("FAIL native hunter view differs from authority");quit(1)
		for creature in state.creatures:
			if screen.party_state.generations.get(int(creature.spawn))!=int(creature.generation) or absf(screen.party_state.creatures[int(creature.spawn)].hp-float(creature.monster.hp))>.001:printerr("FAIL native creature view differs from authority");quit(1)
		print("PRESENTED ",int(state.tick))
		if pause_after_first and not pause_done and state.creatures.any(func(c):return c.monster.state=="dead"):
			actions_paused=true;pause_done=true;root.get_node("Controls").release_all()
	if message.get("type")=="ack" and message.get("ok"):
		var sequence:=int(message.seq)
		if screen.client.sent.has(sequence):
			print("LATENCY_US ",Time.get_ticks_usec()-int(screen.client.sent[sequence]));screen.client.sent.erase(sequence)
	if message.get("type")=="left":quit(0)
	if message.get("ok")==false and message.get("reason")!="progression_busy":quit(1)

func _process(_delta:float)->bool:
	if not is_instance_valid(screen):return false
	if actions_paused and resume_file!="" and FileAccess.file_exists(resume_file):actions_paused=false
	if leave_file!="" and FileAccess.file_exists(leave_file):
		if not screen.get("_leaving"):
			print("LEAVE_UI joined=",screen.get("_joined")," opening=",screen.get("_opening")," state=",screen.client.get_ready_state()," status=",screen.status.text)
			screen.leave_party()
		return false
	if not screen.ready_button.disabled and (ready_file=="" or FileAccess.file_exists(ready_file)):screen.ready_button.pressed.emit()
	if screen.input_allowed() and not actions_paused:
		root.get_node("Controls").press(&"attack")
		if capture_path!="" and not captured and screen.party_state.tick>=150:
			captured=true;_capture.call_deferred()
	return false

func _capture()->void:
	for frame in 12:await physics_frame
	if OS.get_environment("AETHER_CAPTURE_CUTOUT")=="1":
		# Freeze polling for layout propagation; the real safe-area query would
		# otherwise replace this desktop-only inset on the next snapshot.
		screen.set_process(false)
		screen.apply_safe_bounds(Rect2(80,24,capture_size.x-140,capture_size.y-60))
		await process_frame;await process_frame
		if not screen.get("_safe").encloses(screen.hud.get_global_rect()):printerr("FAIL cutout HUD bounds");quit(1);return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image.get_size()!=capture_size:printerr("FAIL native party capture dimensions");quit(1);return
	var error:=image.save_png(capture_path)
	if error!=OK:printerr("FAIL native party capture");quit(1)
	screen.set_process(true)
