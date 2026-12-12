extends "res://network/authority_client.gd"
## Test instrumentation around the real sender; no replacement transport or authority logic.
var sent:Dictionary={}
func send_input(command:Dictionary)->Error:
	var at:=Time.get_ticks_usec()
	var error:=super.send_input(command)
	if error==OK:sent[int(command.seq)]=at
	return error
