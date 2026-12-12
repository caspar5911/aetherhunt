extends "res://network/authority_client.gd"
## Test instrumentation around the real sender; no replacement transport or authority logic.
var sent:Dictionary={}
var _state:=-1
func poll()->void:
	super.poll()
	if ws.get_ready_state()!=_state:
		_state=ws.get_ready_state();print("SOCKET_STATE ",_state," queued=",ws.get_available_packet_count())
func receive_message(message:Variant,emit_message:bool=true)->bool:
	if message is Dictionary and message.get("type")=="left":print("LEFT_ENVELOPE ",JSON.stringify(message))
	var accepted:=super.receive_message(message,emit_message)
	return accepted
func _accepted_snapshot_packet(packet:String)->void:
	# Exact validated receipt, distinct from a coalesced/decoded presentation.
	print("WIRE ",packet)
func send_input(command:Dictionary)->Error:
	var at:=Time.get_ticks_usec()
	var error:=super.send_input(command)
	if error==OK:sent[int(command.seq)]=at
	return error
