extends SceneTree
## Actual Party screen, Controls, read model and protocol through certificate-checked WSS or DTLS.
var screen:Node
var duration:=60000
var started:=-1
var deadline:=0
var next_action:=0
var action_index:=0
var snapshots:=0
var failure:=""
var negative:=false
var completed:=false
var draining:=false
func _initialize()->void:_run.call_deferred()
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	duration=int(args[3]);negative=args.has("--wrong-hostname")
	deadline=Time.get_ticks_msec()+duration+20000
	screen=load("res://client/party/party_screen.gd").new()
	var datagrams:bool=String(args[0]).begins_with("dtls://")
	screen.client=load("res://tests/party_latency_enet_client.gd" if datagrams else "res://tests/party_latency_client.gd").new()
	if not "tls_options" in screen.client:
		failure="custom_verified_trust_missing";_finish();return
	var certificate:=X509Certificate.new()
	if certificate.load(args[2])!=OK:failure="certificate_load";_finish();return
	screen.client.tls_options=TLSOptions.client(certificate,"wrong.invalid" if negative else "")
	root.add_child(screen)
	screen.client.received.connect(_received)
	screen.get("_kit").select(int(args[4]))
	screen.invite_input.text=load("res://client/party/party_invite.gd").create(args[0],args[1])
	screen.join_button.pressed.emit()
func _received(message:Dictionary)->void:
	if message.get("type")=="snapshot":
		snapshots+=1
		if screen.party_state.authority_tick!=int(message.state.tick):failure="presentation_clock";_finish()
	if message.get("ok")==false:failure=String(message.get("reason","rejected"));_finish()
func _process(_delta:float)->bool:
	if completed or screen==null:return false
	var now:=Time.get_ticks_msec()
	if not screen.ready_button.disabled:screen.ready_button.pressed.emit()
	if screen.input_allowed() and started<0:started=now;next_action=now+500
	if started>=0 and screen.party_state.phase=="ended":failure="field_ended_before_window";_finish();return false
	if started>=0 and now-started<duration:
		root.get_node("Controls").press(&"attack")
		if now>=next_action:
			var action:StringName=[&"skill_1",&"skill_2",&"dodge",&"ultimate"][action_index%4]
			root.get_node("Controls").cast(action,Vector2(.35,.45));action_index+=1;next_action=now+1200
	elif started>=0 and not draining:
		draining=true
		screen.controller.set_physics_process(false)
		root.get_node("Controls").release_all()
	if (negative and not screen.get("_opening")):
		if screen.client.actor_id!=0 or screen.client.total!=0:failure="wrong_hostname_admitted"
		_finish()
	elif not negative and not screen.get("_opening"):
		failure="connection_closed";_finish()
	elif started>=0 and now-started>=duration+5000:_finish()
	elif now>=deadline:failure="deadline";_finish()
	return false
func _finish()->void:
	if completed:return
	completed=true
	var client:RefCounted=screen.client
	print("PROBE ",JSON.stringify({samples_ms=client.samples,action_samples_ms=client.action_samples,
		actor_id=client.actor_id,sent=client.total,pending=client.sent.size(),rejections=client.rejected,actions=client.actions,
		snapshots=snapshots,max_snapshot_bytes=client.max_snapshot_bytes,window_ms=duration,
		failure=failure,identity_refused=negative and failure=="" and client.actor_id==0 and client.total==0,
		transport="dtls" if client.has_signal("input_delivered") else "wss",native_client=true}))
	if not screen.is_inside_tree():screen.free()
	quit(0 if failure=="" and client.sent.is_empty() else 1)
