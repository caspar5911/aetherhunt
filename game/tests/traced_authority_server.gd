extends "res://network/authority_server.gd"
## Admission diagnostics only: never print tickets, account IDs or progress views.
func dispatch(peer:Dictionary,data:Variant)->Dictionary:
	var admission:bool=peer.actor==0
	var result:=super.dispatch(peer,data)
	if admission:print("ADMISSION ",JSON.stringify({ok=result.get("ok"),reason=result.get("reason",""),actor=int(peer.actor)}))
	return result
func _process(delta:float)->bool:
	var result:=super._process(delta)
	for peer in peers:
		var state:int=peer.ws.get_ready_state()
		if state!=peer.get("traced_state",-1):
			peer.traced_state=state
			print("SERVER_SOCKET ",JSON.stringify({state=state,actor=int(peer.actor),remaining_ms=int(peer.deadline)-Time.get_ticks_msec()}))
	return result
