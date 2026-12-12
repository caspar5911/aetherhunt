extends "res://network/authority_server.gd"
## Narrow input/reach fixture. Production dispatch and movement run; creatures stand still.
func _initialize()->void:
	super._initialize()
	for foe in session.sim.opponents():foe.paused=true
