extends "res://network/authority_enet_server.gd"
func _command_applied(_actor:int,command:Dictionary,_events:Array)->void:
	print("APPLIED ",int(command.seq)," ",Time.get_unix_time_from_system())
