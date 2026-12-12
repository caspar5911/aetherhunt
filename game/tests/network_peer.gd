extends SceneTree
const Client := preload("res://network/authority_client.gd")
var client := Client.new()
var seq := 0
var next_input := 0
var pending := {}
var field_mode:=false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	field_mode=args.has("--field")
	client.received.connect(_received)
	if client.open("ws://127.0.0.1:" + args[0],args[1],args[2] if args.size() > 2 else "sword_and_shield") != OK:
		quit(1)

func _received(message: Dictionary) -> void:
	print("WIRE ",JSON.stringify(message))
	if message.get("type") == "ack" and message.ok:
		var key := int(message.seq)
		print("LATENCY_US ",Time.get_ticks_usec()-int(pending[key]))
		pending.erase(key)
	if not message.get("ok",true):
		quit(0)

func _process(_delta: float) -> bool:
	client.poll()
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
		if client.send_input(command) != OK:
			quit(1)
		next_input = Time.get_ticks_msec() + 100
	return false
