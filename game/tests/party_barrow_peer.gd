extends "res://tests/party_scene_peer.gd"
## A native party peer that walks to the nearest live creature through the real touch stick, then attacks.
var _last_pos:=Vector2.INF
var _stuck_since:=-1
var _sidestep_until:=-1
var _side:=1.0

func _process(delta:float)->bool:
	var controls:=root.get_node("Controls")
	controls.touch_move=Vector2.ZERO
	var state:RefCounted=screen.party_state if screen!=null else null
	if state!=null and screen.input_allowed() and state.hunters.has(state.local_actor):
		var me:Vector2=state.hunters[state.local_actor].pos
		var best:RefCounted=null
		for foe in state.creatures.values():
			if foe.state!=&"dead" and (best==null or foe.pos.distance_to(me)<best.pos.distance_to(me)):best=foe
		if best!=null:
			var to:Vector2=best.pos-me
			var reach:float=float(best.data.get("body_radius",1.0))+1.6
			if to.length()>reach:
				var now:=Time.get_ticks_msec()
				if _last_pos!=Vector2.INF and me.distance_to(_last_pos)<.02:
					if _stuck_since<0:_stuck_since=now
					elif now-_stuck_since>700:_sidestep_until=now+600;_stuck_since=-1;_side=-_side
				else:_stuck_since=-1
				_last_pos=me
				var dir:=to.normalized()
				if now<_sidestep_until:dir=(dir+Vector2(-dir.y,dir.x)*_side*1.5).normalized()
				controls.touch_move=_stick(dir)
	return super._process(delta)

## The inverse of Steering.world_direction for the current camera.
func _stick(world:Vector2)->Vector2:
	var camera:=root.get_viewport().get_camera_3d()
	var yaw:float=camera.global_rotation.y if camera!=null else 0.0
	var forward:=Vector2(-sin(yaw),-cos(yaw))
	var right:=Vector2(cos(yaw),-sin(yaw))
	return Vector2(world.dot(right),-world.dot(forward))
