extends "res://tests/party_scene_peer.gd"
## Walk a patrol using the actual stick and held attack, skipping encounters already credited by the authority.
var _last_pos:=Vector2.INF
var _stuck_since:=-1
var _sidestep_until:=-1
var _side:=1.0
var _reported:=-1

func _process(delta:float)->bool:
	var controls:=root.get_node("Controls")
	controls.touch_move=Vector2.ZERO
	if screen!=null and screen.input_allowed():
		var patrol:Dictionary=screen.patrol_tracker.report()
		if int(patrol.have)!=_reported:
			if _reported<0:print("PATROL_MAX_HP ",JSON.stringify(screen.party_state.creatures.values().map(func(foe):return foe.max_hp)))
			_reported=int(patrol.have);print("PATROL_VIEW ",_reported)
		if patrol.complete:
			actions_paused=true;controls.release_all()
		else:
			var state:RefCounted=screen.party_state
			var me:Vector2=state.hunters[state.local_actor].pos
			var best:RefCounted=null
			for id in state.creatures:
				var foe:RefCounted=state.creatures[id]
				if int(id) in patrol.cleared or foe.state==&"dead":continue
				if best==null or foe.pos.distance_to(me)<best.pos.distance_to(me):best=foe
			if best!=null:
				var to:Vector2=best.pos-me
				if to.length()>float(best.data.body_radius)+1.3:
					var now:=Time.get_ticks_msec()
					if _last_pos!=Vector2.INF and me.distance_to(_last_pos)<.02:
						if _stuck_since<0:_stuck_since=now
						elif now-_stuck_since>700:_sidestep_until=now+600;_stuck_since=-1;_side=-_side
					else:_stuck_since=-1
					_last_pos=me
					var dir:=to.normalized()
					if now<_sidestep_until:dir=(dir+Vector2(-dir.y,dir.x)*_side*1.5).normalized()
					var yaw:float=screen.camera.global_rotation.y
					controls.touch_move=Vector2(dir.dot(Vector2(cos(yaw),-sin(yaw))),-dir.dot(Vector2(-sin(yaw),-cos(yaw))))
	return super._process(delta)
