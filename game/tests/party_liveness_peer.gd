extends SceneTree
var client:RefCounted = preload("res://tests/traced_authority_client.gd").new()
var control_path := ""
var last_control := ""

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	for argument in args:
		if argument.begins_with("--dtls-ca="):
			var certificate:=X509Certificate.new()
			if certificate.load(argument.trim_prefix("--dtls-ca="))!=OK:quit(1);return
			client=load("res://tests/traced_enet_client.gd").new();client.tls_options=TLSOptions.client(certificate)
	control_path=args[2]
	client.received.connect(func(m:Dictionary):
		if m.get("type")!="snapshot":print("WIRE ",JSON.stringify(m)))
	if client.open(("dtls://localhost:" if client.has_signal("input_delivered") else "ws://127.0.0.1:")+args[0],args[1])!=OK:quit(1)

func _process(_delta:float)->bool:
	client.poll()
	if client.actor_id and FileAccess.file_exists(control_path):
		var text:=FileAccess.get_file_as_string(control_path)
		if text!=last_control:
			var data:Variant=JSON.parse_string(text)
			if data is Dictionary:
				last_control=text
				if data.get("type")=="ready":client.send_ready()
				elif data.get("type")=="input":client.send_input(data.command)
	return false
