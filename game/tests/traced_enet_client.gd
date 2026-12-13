extends "res://network/authority_enet_client.gd"
## Real protected transport with test-only original wire/timing observation.
var sent:Dictionary={}
var _state:=-1
func poll()->void:
	super.poll()
	if get_ready_state()!=_state:
		_state=get_ready_state();print("SOCKET_STATE ",_state," pending=",pending_inputs()," link_error=",link.last_error)
func _accepted_snapshot_packet(packet:String)->void:print("WIRE ",packet)
func send_input(command:Dictionary)->Error:
	var at:=Time.get_ticks_usec()
	var error:=super.send_input(command)
	if error==OK:sent[int(command.seq)]=at
	return error
