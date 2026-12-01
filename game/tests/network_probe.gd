extends SceneTree
const Client := preload("res://network/authority_client.gd")
var client := Client.new()
var seq := 0
var next_input := 0
var started := -1
var pending := {}
var samples: Array = []
var duration := 60000
var deadline := 0
var snapshots := 0
var failure := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	duration = int(args[2])
	deadline = Time.get_ticks_msec() + duration + 25000
	client.received.connect(_received)
	if client.open("ws://127.0.0.1:" + args[0], args[1]) != OK:
		failure = "connect_failed"
		_finish()

func _received(message: Dictionary) -> void:
	if message.get("type") == "ack" and message.get("ok", false):
		var key := int(message.seq)
		if pending.has(key):
			samples.append(float(Time.get_ticks_usec() - int(pending[key])) / 1000.0)
			pending.erase(key)
	if message.get("type") == "snapshot":
		snapshots += 1
	if not message.get("ok", true):
		failure = str(message)
		_finish()

func _process(_delta: float) -> bool:
	client.poll()
	var now := Time.get_ticks_msec()
	if client.actor_id and started < 0:
		started = now
	if started >= 0 and now - started < duration and now >= next_input:
		seq += 1
		pending[seq] = Time.get_ticks_usec()
		if client.send_input({"seq":seq,"move":[0.1,0],"guard":false,"attack_held":false,
			"action":"skill_1" if seq % 100 == 0 else "","aim":[0,1]}) != OK:
			failure = "send_failed"
			_finish()
		next_input = now + 100
	if (started >= 0 and now - started >= duration + 5000) or now >= deadline:
		if started < 0:
			failure = "join_timeout"
		_finish()
	return false

func _finish() -> void:
	print("PROBE ", JSON.stringify({"samples_ms":samples,"sent":seq,"pending":pending.size(),
		"snapshots":snapshots,"failure":failure,"window_ms":duration}))
	quit(0 if failure.is_empty() and pending.is_empty() else 1)
