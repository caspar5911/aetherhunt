extends Node
## Intent sender and bounded local movement prediction. No combat or reward simulation.
const Protocol:=preload("res://network/protocol.gd")
const Steering:=preload("res://simulation/steering.gd")
const Hunt:=preload("res://simulation/hunt_sim.gd")
var sim:RefCounted
var world:RefCounted
var client:RefCounted
var screen:Node
var hunter:Node3D
var sound:Node
var predicted:=Vector2.ZERO
var _sequence:=0
var _frames:Array=[]
var _actions:Array=[]
var _frame:=0
var _walk_in:=false

func _ready()->void:
	process_physics_priority=-10
	Controls.action_pressed.connect(_action)
	Controls.inputs_reset.connect(_reset_inputs)

func _exit_tree()->void:
	Controls.action_pressed.disconnect(_action)
	Controls.inputs_reset.disconnect(_reset_inputs)

func reset_connection()->void:
	_sequence=client.last_ack;_frames=[];_actions=[];_frame=0;_walk_in=false

func reconcile()->void:
	if not sim.hunters.has(sim.local_actor):return
	var h:RefCounted=sim.hunters[sim.local_actor]
	var acknowledged:int=0
	for entry in client.latest_snapshot.get("hunters",[]):
		if int(entry.id)==sim.local_actor:acknowledged=int(entry.ack)
	_frames=_frames.filter(func(f):return f.seq>acknowledged)
	predicted=h.pos
	for frame in _frames:predicted=sim.predict_move(sim.local_actor,predicted,frame.move)

func _reset_inputs()->void:
	_actions.clear();_walk_in=false
	if client!=null and screen!=null and screen.input_allowed():_send(Vector2.ZERO,"",Vector2.ZERO,false)

func _action(action:StringName)->void:
	if screen==null or not screen.input_allowed():return
	if action==&"attack":
		_walk_in=true
	elif action in [&"skill_1",&"skill_2",&"ultimate",&"dodge"]:
		var aim:=Controls.take_aim(action)
		if _actions.size()<4:_actions.append({action=String(action),aim=aim_intent(aim)})
		_walk_in=false

func world_aim(stick:Vector2)->Vector2:
	var camera:=get_viewport().get_camera_3d()
	var direction:Vector3=Steering.world_direction(stick,camera.global_rotation.y if camera else 0.0)
	return Vector2(direction.x,direction.z)

func aim_intent(stick:Vector2)->Vector2:
	return world_aim(stick.normalized())*clampf(stick.length(),0,1)

func ultimate_landing(stick:Vector2)->Vector2:
	if hunter==null:return Vector2.ZERO
	var h:RefCounted=hunter.combat
	var aim:=world_aim(stick)
	var delta:=aim*float(h.kit.ultimate.leap_max)
	if aim==Vector2.ZERO and sim.monster!=null:
		var to:Vector2=sim.monster.pos-predicted
		delta=to.normalized()*clampf(to.length()-float(sim.monster.data.body_radius),0,float(h.kit.ultimate.leap_max))
	if h.kit.ultimate.get("family")==&"delayed":return predicted+delta
	var landing:Vector2=world.sweep(predicted,delta,.45,world.obstacles)
	var bodies:Array=[]
	for foe in sim.opponents():
		if foe.state!=&"dead":bodies.append({centre=foe.pos,radius=foe.data.body_radius})
	if bodies.any(func(body):return landing.distance_to(body.centre)<.45+float(body.radius)):
		landing=world.sweep(predicted,landing-predicted,.45,world.obstacles+bodies)
	return landing

func _send(move:Vector2,action:String,aim:Vector2,held:bool)->bool:
	_sequence+=1
	var command:Dictionary={seq=_sequence,move=Protocol.pair(move),aim=Protocol.pair(aim),action=action,guard=Controls.is_held(&"guard"),attack_held=held,revive=Controls.is_held(&"revive")}
	return client.send_input(command)==OK

func _physics_process(_delta:float)->void:
	if screen==null or not screen.input_allowed() or hunter==null:
		_actions.clear();_frames.clear();_walk_in=false;return
	var move:=world_aim(Controls.get_move())
	if move.length()>.2:_walk_in=false
	var h:RefCounted=sim.hunters[sim.local_actor]
	var target:RefCounted=sim.monster
	var held:=Controls.is_held(&"attack")
	var action:="";var aim:=Vector2.ZERO
	if _actions.size()>0:
		var edge:Dictionary=_actions.pop_front();action=edge.action;aim=edge.aim
	var reach:bool=target!=null and target.state!=&"dead" and not world.in_camp(predicted) and target.reach_gap(predicted)<=Hunt.basic_reach(h.kit)
	if _walk_in and reach:
		if action=="":action="attack";_walk_in=false
	elif (held or _walk_in) and move.length()<.2 and target!=null and target.state!=&"dead" and not reach:
		move=(world.next_waypoint(predicted,target.pos,.45)-predicted).normalized()
	if action!="" or _frame%3==0:
		if not _send(move,action,aim,held):return
	_frame+=1
	predicted=sim.predict_move(sim.local_actor,predicted,move)
	_frames.append({seq=_sequence,move=move})
	if _frames.size()>90:_frames.pop_front()
