extends "res://network/authority_enet_server.gd"
## Same narrow reach fixture as WebSocket: actual authority, stationary foes.
func _initialize()->void:
	super._initialize()
	for foe in session.sim.opponents():foe.paused=true
