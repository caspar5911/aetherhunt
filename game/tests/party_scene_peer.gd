extends SceneTree
## Real native screen driven through Controls and its buttons; never sends combat packets directly.
var screen:Node
var leave_file:=""
var ready_file:=""
var capture_path:=""
var captured:=false
var pending:Dictionary={}

func _initialize()->void:call_deferred("_run")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--leave-file="):leave_file=arg.trim_prefix("--leave-file=")
		if arg.begins_with("--ready-file="):ready_file=arg.trim_prefix("--ready-file=")
		if arg.begins_with("--capture="):capture_path=arg.trim_prefix("--capture=")
	screen=load("res://client/party/party_screen.gd").new()
	screen.client=preload("res://tests/traced_authority_client.gd").new();root.add_child(screen)
	screen.client.received.connect(_received)
	screen.weapon_id=args[2] if args.size()>2 else "sword_and_shield"
	screen.get("_kit").select(maxi(0,["sword_and_shield","aether_staff","marksman","crusher"].find(screen.weapon_id)))
	screen.invite_input.text=preload("res://client/party/party_invite.gd").create("ws://127.0.0.1:"+args[0],args[1])
	screen.join_button.pressed.emit()

func _received(message:Dictionary)->void:
	print("WIRE ",JSON.stringify(message))
	if message.get("type")=="ack" and message.get("ok"):
		var sequence:=int(message.seq)
		if screen.client.sent.has(sequence):
			print("LATENCY_US ",Time.get_ticks_usec()-int(screen.client.sent[sequence]));screen.client.sent.erase(sequence)
	if message.get("type")=="left":quit(0)
	if message.get("ok")==false and message.get("reason")!="progression_busy":quit(1)

func _process(_delta:float)->bool:
	if not is_instance_valid(screen):return false
	if leave_file!="" and FileAccess.file_exists(leave_file):
		if not screen.get("_leaving"):screen.leave_party()
		return false
	if not screen.ready_button.disabled and (ready_file=="" or FileAccess.file_exists(ready_file)):screen.ready_button.pressed.emit()
	if screen.input_allowed():
		root.get_node("Controls").press(&"attack")
		if capture_path!="" and not captured and screen.party_state.tick>=150:
			captured=true;_capture.call_deferred()
	return false

func _capture()->void:
	await RenderingServer.frame_post_draw
	var error:=root.get_texture().get_image().save_png(capture_path)
	if error!=OK:printerr("FAIL native party capture");quit(1)
