extends "res://network/authority_client.gd"
## Measures the real native controller's sender, without replacing transport rules.
var sent:Dictionary={}
var samples:Array=[]
var action_samples:Array=[]
var actions:Dictionary={}
var total:=0
var rejected:=0
var max_snapshot_bytes:=0
func send_input(command:Dictionary)->Error:
	var at:=Time.get_ticks_usec()
	var error:=super.send_input(command)
	if error==OK:
		sent[int(command.seq)]={at=at,action=String(command.action)};total+=1
		if command.action!="":actions[command.action]=actions.get(command.action,0)+1
	return error
func receive_message(message:Variant,emit_message:bool=true)->bool:
	# Account for a rejection before the real UI's terminal callback reports it.
	var accepted:=super.receive_message(message,false)
	if not accepted:return false
	if message.get("ok")==false:rejected+=1
	if message.get("type")=="ack" and sent.has(int(message.get("seq",-1))):
		var entry:Dictionary=sent[int(message.seq)]
		var elapsed:=float(Time.get_ticks_usec()-int(entry.at))/1000
		samples.append(elapsed)
		if entry.action!="":action_samples.append(elapsed)
		sent.erase(int(message.seq))
	if emit_message:received.emit(message)
	return true
func _accepted_snapshot_packet(packet:String)->void:
	max_snapshot_bytes=maxi(max_snapshot_bytes,packet.to_utf8_buffer().size())
