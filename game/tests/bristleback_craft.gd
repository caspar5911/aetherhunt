extends SceneTree
var failed := 0
func check(ok: bool, label: String) -> void:
 if not ok:
  failed+=1
  push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var model: Node3D=load("res://assets/models/aether/bristleback.glb").instantiate()
 root.add_child(model)
 await process_frame
 var skeleton: Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
 var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 var names := {}
 for full in player.get_animation_list():names[String(full).get_slice("|",String(full).get_slice_count("|")-1)]=full
 for clip in ["Idle","Graze","Walk","Run","ChargeWindup","SweepWindup","Sweep","StompWindup","Stomp","Recover","HitReact","Rest","Death"]:check(names.has(clip),clip+" is exported")
 for bone in ["UpperArm.L","UpperArm.R","UpperLeg.L","UpperLeg.R","Hand.L","Hand.R","Foot.L","Foot.R"]:check(skeleton.find_bone(bone)>=0,"Quadruped joint "+bone)
 for clip in ["Walk","Run"]:
  player.play(names[clip])
  var duration := player.get_animation(names[clip]).length
  for i in range(25):
   player.seek(duration*float(i)/24.0,true)
   skeleton.force_update_all_bone_transforms()
   for foot in ["Hand.L","Hand.R","Foot.L","Foot.R"]:
    var p := skeleton.get_bone_global_pose(skeleton.find_bone(foot)).origin
    check(p.y>=.17 and p.y<.55,clip+" hoof stays above floor and within step envelope "+str(p))
  player.seek(0,true)
  var start := skeleton.get_bone_pose_rotation(skeleton.find_bone("UpperLeg.L"))
  player.seek(duration,true)
  check(start.is_equal_approx(skeleton.get_bone_pose_rotation(skeleton.find_bone("UpperLeg.L"))),clip+" loop has no pose pop")
 player.play(names.Death)
 for t in [0.0,.3,.6,1.1]:
  player.seek(t,true)
  skeleton.force_update_all_bone_transforms()
  for side in ["L","R"]:
   for limbs in [["UpperArm.","LowerArm.","Hand."],["UpperLeg.","LowerLeg.","Foot."]]:
    var hip := skeleton.get_bone_global_pose(skeleton.find_bone(limbs[0]+side)).origin
    var knee := skeleton.get_bone_global_pose(skeleton.find_bone(limbs[1]+side)).origin
    var foot := skeleton.get_bone_global_pose(skeleton.find_bone(limbs[2]+side)).origin
    check(absf(hip.distance_to(knee)-.78)<.005,"Death preserves upper limb attachment")
    check(absf(knee.distance_to(foot)-.72)<.005,"Death preserves lower limb attachment")
 player.play(names.Idle)
 player.seek(0,true)
 skeleton.force_update_all_bone_transforms()
 var head: int=skeleton.find_bone("Head")
 var idle := skeleton.get_bone_global_pose(head)*Vector3(0,.7,0)
 player.play(names.StompWindup)
 player.seek(.65,true)
 skeleton.force_update_all_bone_transforms()
 var reared := skeleton.get_bone_global_pose(head)*Vector3(0,.7,0)
 check(reared.y>idle.y+.2,"Stomp anticipation raises the front before contact")
 var definition: Dictionary=preload("res://content/content_registry.gd").monster("bristleback")
 var sim := preload("res://simulation/monster_sim.gd").new(definition,7,Vector2.ZERO)
 var view := preload("res://client/monster/bristleback_view.gd").new()
 view.definition=definition
 view.sim=sim
 root.add_child(view)
 await process_frame
 check(is_equal_approx(view._model.scale.x,1.0),"Original model uses real metre scale")
 sim.aware=true
 sim.state=&"windup"
 sim.attack=&"stomp"
 sim.attack_data=definition.attacks.stomp
 sim.state_until=148
 view.on_sim_event({type=&"telegraph",ticks=48,attack=&"stomp"},100)
 view.sync(100,1.0/60.0)
 check(view._playing=="StompWindup","Uses an authored stomp anticipation")
 view.sync(124,1.0/60.0)
 check(absf(view._player.current_animation_position-.5)<.02,"Anticipation follows actual simulation windup")
 sim.state=&"active"
 sim.state_until=157
 view.sync(148,1.0/60.0)
 check(view._playing=="Stomp","Switches to contact on damage tick")
 check(view._player.current_animation_position<.001,"Impact pose starts on damage tick")
 view.sync(154,1.0/60.0)
 check(view._player.current_animation_position>.09,"Active pose follows simulation phase")
 view.on_sim_event({type=&"part_broken",part=&"mane"},155)
 for bristle in view._bristles:check(not bristle.visible,"Broken bristles are removed")
 sim.state=&"approach"
 sim.pos+=Vector2(3.2/60.0,0)
 view.sync(155,1.0/60.0)
 check(absf(view._player.speed_scale*(1.1/.62/.9)-3.2)<.01,"Walk stride follows actual movement speed")
 view.sync(156,1.0/60.0)
 check(is_zero_approx(view._player.speed_scale),"Blocked monster does not walk in place")
 sim.pos+=Vector2(3.2/60.0,0)
 view.sync(157,1.0/60.0)
 view.hit_stop(100)
 view.sync(158,1.0/60.0)
 check(is_zero_approx(view._player.speed_scale),"Locomotion hit-stop freezes the actual player")
 # Interrupt transitions start from the visible pose instead of teleporting through an attack.
 view._anim_paused_until=0
 sim.state=&"windup"
 sim.attack=&"tusk_sweep"
 sim.state_until=242
 view.on_sim_event({type=&"telegraph",ticks=42,attack=&"tusk_sweep"},200)
 view.sync(200,.016)
 view.sync(234,.016)
 var live_skeleton: Skeleton3D=view._model.find_children("*","Skeleton3D",true,false)[0]
 var head_index := live_skeleton.find_bone("Head")
 var wound := live_skeleton.get_bone_pose_rotation(head_index)
 sim.state=&"recover"
 sim.state_until=295
 view.sync(235,1.0/60.0)
 var interrupted := live_skeleton.get_bone_pose_rotation(head_index)
 check(wound.angle_to(interrupted)<.15,"Interrupted windup settles without a head-yaw teleport")
 sim.state=&"windup"
 sim.attack=&"stomp"
 sim.state_until=348
 view.on_sim_event({type=&"telegraph",ticks=48,attack=&"stomp"},300)
 view.sync(300,.016)
 view.sync(332,.016)
 live_skeleton.force_update_all_bone_transforms()
 var foot_index := live_skeleton.find_bone("Hand.L")
 var raised := live_skeleton.get_bone_global_pose(foot_index).origin
 sim.state=&"dead"
 view.sync(333,1.0/60.0)
 live_skeleton.force_update_all_bone_transforms()
 var dying := live_skeleton.get_bone_global_pose(foot_index).origin
 check(raised.distance_to(dying)<.15,"Death starts from the raised visible pose")
 view.queue_free()
 model.queue_free()
 await process_frame
 print("Original quadruped rig/motion: ",failed," failed")
 quit(1 if failed else 0)
