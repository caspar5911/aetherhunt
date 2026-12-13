extends "res://network/authority_enet_client.gd"
## Measures the real native controller's sender over verified datagrams. The
## receipt time is taken where the IO worker released the retry (after the
## authority's real Session.step), not when the renderer next polled.
var sent:Dictionary={}
var samples:Array=[]
var action_samples:Array=[]
var actions:Dictionary={}
var total:=0
var rejected:=0
var max_snapshot_bytes:=0
func _init()->void:
	record_delivery_times=true
	input_delivered.connect(_on_delivered)
func send_input(command:Dictionary)->Error:
	var at:=Time.get_ticks_usec()
	var error:=super.send_input(command)
	if error==OK:
		sent[int(command.seq)]={at=at,action=String(command.action)};total+=1
		if command.action!="":
			actions[command.action]=actions.get(command.action,0)+1
			print("SENT ",JSON.stringify({seq=int(command.seq),action=String(command.action),aim=command.aim,at=Time.get_unix_time_from_system()}))
	return error
func _on_delivered(sequence:int,_source:String)->void:
	if not sent.has(sequence):return
	var entry:Dictionary=sent[sequence]
	var at:=take_delivery_usec(sequence)
	if at<0:at=Time.get_ticks_usec()
	var elapsed:=float(at-int(entry.at))/1000
	samples.append(elapsed)
	if entry.action!="":action_samples.append(elapsed)
	sent.erase(sequence)
func receive_message(message:Variant,emit_message:bool=true)->bool:
	var accepted:=super.receive_message(message,false)
	if not accepted:return false
	if message.get("ok")==false:rejected+=1
	if emit_message:
		if _collecting:_deferred.append(["received",message])
		else:received.emit(message)
	return true
func _accepted_snapshot_packet(packet:String)->void:
	max_snapshot_bytes=maxi(max_snapshot_bytes,packet.to_utf8_buffer().size())
