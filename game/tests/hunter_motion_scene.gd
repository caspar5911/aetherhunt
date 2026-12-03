extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:
  failed+=1
  push_error(label)
func _initialize() -> void:run.call_deferred()
func step_hunter(hunt: Node, tick: int, actions: Array=[], guard: bool=false) -> Array:
 hunt.controller.sim.tick=tick
 var events: Array=hunt.hunter.combat.step(tick,actions,guard)
 for event in events:hunt.hunter.on_sim_event(event)
 hunt.hunter._process(1.0/60.0)
 return events
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 for role in ["sword_and_shield","aether_staff","crusher","marksman"]:
  var hunt: Node3D=load("res://client/main.tscn").instantiate()
  hunt.weapon_id=role
  root.add_child(hunt)
  hunt.set_process(false)
  hunt.controller.set_physics_process(false)
  hunt.hunter.set_physics_process(false)
  hunt.hunter.set_process(false)
  await process_frame
  var motion: RefCounted=hunt.hunter.get("_motion")
  check(motion!=null,role+" uses the visible tick-driven motion presenter")
  if motion==null:
   hunt.queue_free()
   await process_frame
   continue
  var player: AnimationPlayer=hunt.hunter._model_player
  var skeleton: Skeleton3D=hunt.hunter._model.find_children("*","Skeleton3D",true,false)[0]
  var combat: RefCounted=hunt.hunter.combat
  # Changing a real combat duration must move the same authored contact to the new damage tick.
  combat.kit.chain[0].windup=.30
  step_hunter(hunt,0,[&"attack"])
  step_hunter(hunt,9)
  check(absf(player.current_animation_position-.2)<.01,role+" anticipation follows modified combat timing")
  var landed := false
  for tick in range(10,19):
   for event in step_hunter(hunt,tick):
    if event.type==&"strike":landed=true
  check(landed,role+" actual strike occurs at changed windup end")
  check(absf(player.current_animation_position-.4)<.002,role+" visible weapon reaches contact on the damage tick")
  skeleton.force_update_all_bone_transforms()
  var wrist := skeleton.find_bone("Wrist.R")
  var contact_pose := skeleton.get_bone_pose(wrist)
  hunt.hunter.hit_stop(100)
  step_hunter(hunt,19)
  check(skeleton.get_bone_pose(wrist).is_equal_approx(contact_pose),role+" hit-stop freezes the real visible skeleton")
  check(absf(player.current_animation_position-.4)<.002,role+" frozen animation time stays on contact")
  for tick in range(20,60):step_hunter(hunt,tick)
  check(String(motion.playing)=="Aether_Ready",role+" returns to a deliberate ready pose")
  hunt.hunter.velocity=Vector3(0,0,-5.5)
  step_hunter(hunt,60)
  check(String(motion.playing)=="Aether_Run",role+" uses weapon-ready running")
  check(float(motion.locomotion_rate)>1.1,role+" retimes gait to actual body speed")
  hunt.hunter.velocity=Vector3.ZERO
  if role=="sword_and_shield":
   step_hunter(hunt,61,[],true)
   for tick in range(62,72):step_hunter(hunt,tick,[],true)
   check(String(motion.playing)=="Aether_Guard","Guard raises the real shield pose")
   var left: Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Wrist.L"))).origin
   var right: Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(wrist)).origin
   check(left.y>right.y+.2,"Guard visibly raises the offhand above the sword hand")
   step_hunter(hunt,72,[],false)
  combat.gain_aether(100)
  combat.ult_target=combat.pos+Vector2(0,-4)
  step_hunter(hunt,80,[&"ultimate"])
  if role!="sword_and_shield":check(String(motion.playing)=="Aether_Channel",role+" delayed ultimate has a visible casting action")
  else:check(String(motion.playing)=="Aether_Slam","Vanguard leap uses an authored slam instead of a basic slash")
  for tick in range(81,160):step_hunter(hunt,tick)
  step_hunter(hunt,160,[&"dodge"])
  check(String(motion.playing)==("Aether_Blink" if role=="aether_staff" else "Roll"),role+" dodge interrupts ready/recovery with the correct motion")
  for tick in range(161,180):step_hunter(hunt,tick)
  check(String(motion.playing)=="Aether_Ready",role+" dodge motion ends with the actual movement window")
  combat.receive_hit({name=&"test",damage=10000,knockback=0},combat.pos+Vector2(0,-2),190)
  hunt.controller.sim.tick=190
  hunt.hunter.on_sim_event({type=&"downed"})
  hunt.hunter._process(1.0/60.0)
  check(String(motion.playing)=="Death",role+" downed state owns the visible death action")
  check(is_zero_approx(hunt.hunter.rotation.x),role+" does not double-tip the root over the authored death clip")
  combat.return_to_camp()
  hunt.hunter.on_sim_event({type=&"back_to_camp",at=Vector2(0,8)})
  step_hunter(hunt,191)
  check(String(motion.playing)=="Aether_Ready",role+" return to camp clears old death/attack playback")
  step_hunter(hunt,200,[&"attack"])
  for tick in range(201,219):step_hunter(hunt,tick)
  check(absf(player.current_animation_position-.4)<.002,role+" finishing strike starts on contact")
  hunt.controller.sim.result=&"won"
  for frame in 180:hunt.hunter._process(1.0/60.0)
  check(hunt.controller.sim.tick==218,role+" results playback never advances the authoritative simulation")
  check(String(motion.playing)=="Aether_Ready",role+" finishing strike completes recovery while results stop simulation ticks")
  hunt.queue_free()
  await process_frame
 print("Hunter visible timing/guard/cast/hit-stop: ",failed," failed")
 quit(1 if failed else 0)
