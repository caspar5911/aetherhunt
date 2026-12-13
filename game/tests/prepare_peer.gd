extends SceneTree
## Test driver for online preparation: joins with a ticket, sends each message of a JSON script file in order (one at
## a time) and prints every reply as `REPLY <json>`, then `DONE`. Args: port ticket script.json [--wss-ca=<certificate>]
## (with --wss-ca the port is a TLS terminator's, reached as wss://localhost with that certificate trusted)
var client:RefCounted
var steps:Array=[]
var replies:=0
var started:=0
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	steps=JSON.parse_string(FileAccess.get_file_as_string(args[2]))
	client=preload("res://network/prepare_client.gd").new()
	client.replied.connect(func(m):replies+=1;print("REPLY ",JSON.stringify(m)))
	var url:="ws://127.0.0.1:%s" % args[0]
	for arg in args.slice(3):
		if arg.begins_with("--wss-ca="):
			var ca:=X509Certificate.new()
			if ca.load(arg.trim_prefix("--wss-ca="))!=OK:printerr("FAIL fixture trust");quit(1);return
			client.tls_options=TLSOptions.client(ca,"localhost")
			url="wss://localhost:%s" % args[0]
	if client.open(url,args[1])!=OK:printerr("open failed");quit(1);return
	started=Time.get_ticks_msec()
func _process(_d:float)->bool:
	client.poll()
	# (the first reply answers the join; send the script only after a successful join)
	if replies==1 and not client.view.is_empty() and not steps.is_empty():
		for s in steps:client._queue.append(s)
		steps=[]
	var done:bool=replies>=1 and (client.view.is_empty() or (steps.is_empty() and client._queue.is_empty() and not client.waiting))
	if done or client.last_error in ["connection_lost","connection_failed"] or Time.get_ticks_msec()-started>30000:
		print("DONE ",client.last_error);client.close();quit(0)
	return false
