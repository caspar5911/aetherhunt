extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:
  failed+=1
  if failed<20:push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
  var main: Node=load("res://client/main.tscn").instantiate();main.species_id=species;main.seed_value=7;main.training=true
  root.add_child(main);main.set_process(false);main.controller.set_physics_process(false);main.hunter.set_physics_process(false);main.hunter.set_process(false);main.camera.set_physics_process(false)
  var sim: RefCounted=main.controller.sim
  sim.monster.pos=Vector2.ZERO;sim.monster.hp=sim.monster.max_hp*100
  main.hunter.global_position=Vector3(5.5,0,0);main.monster_view.sync(0,0);main.hunter._process(0)
  if not main.monster_view._quadruped:main.monster_view._player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  await process_frame;await process_frame
  main.camera._place(1)
  var states := {};var maximum_leap := 0.0;var minimum_head_y := INF;var minimum_returning_y := INF
  for frame in 540:
   await process_frame
   if frame==420:main.coach.done=true;main.coach.hide()
   var angle := frame/60.0
   var pos := Vector2(cos(angle),sin(angle))*5.5
   var facing: Vector2=(sim.monster.pos-pos).normalized()
   var actions: Array=[]
   if frame==0:actions.append(&"attack")
   if frame in [120,450]:sim.hunters[1].gain_aether(100);sim.hunters[1].ult_target=sim.monster.pos;actions.append(&"ultimate")
   if frame in [240,330]:actions.append(&"dodge")
   for event in sim.step({1:{pos=pos,facing=facing,actions=actions,guard=false,attack_held=frame<70 or frame>210}}):main._on_sim_event(event)
   main.hunter.global_position=Vector3(sim.hunters[1].pos.x,0,sim.hunters[1].pos.y)
   main._process(1.0/60)
   maximum_leap=maxf(maximum_leap,main.hunter._leap_arc(1.0/60))
   main.hunter._process(1.0/60)
   if not main.monster_view._quadruped:main.monster_view._player.advance(1.0/60)
   main.monster_view._skeleton.force_update_all_bone_transforms()
   await main.camera.framed
   states[String(sim.monster.state)]=true
   var screen := main.get_viewport().get_visible_rect().size
   for actor in [main.hunter,main.monster_view]:
    if actor==main.monster_view and main.camera.target_weight<.999:continue # distant tracking intentionally gives way to the pointer
    for point in actor.get_head_framing_points():
     var at: Vector2=main.camera.unproject_position(point)/screen
     if frame<420:minimum_head_y=minf(minimum_head_y,at.y)
     else:minimum_returning_y=minf(minimum_returning_y,at.y)
     check(at.y*screen.y>=main.camera.hud_top_clearance-4.1,species+" moving head clears visible coach and progress dots")
     check(not main.camera.is_position_behind(point) and Rect2(.015,.082,.97,.90).has_point(at),species+" smoothed head at frame="+str(frame)+" weight="+str(main.camera.target_weight)+": "+str(at))
   var foot: Vector2=main.camera.unproject_position(main.hunter.global_position)
   for index in main.touch.BUTTONS.size():
    if not main.touch.action_visible(main.touch.BUTTONS[index][0]):continue
    var button: Array=main.touch._button_rect(index)
    check(foot.distance_to(button[0])>float(button[1])+8,species+" moving hunter feet stay clear of skill buttons")
  check(states.has("windup") and states.has("active"),species+" transient test actually contains monster attacks")
  check(maximum_leap>2,species+" transient test actually contains a hunter leap")
  print("CAMERA_MOTION ",species," head_min_y=",minimum_head_y," returning_min_y=",minimum_returning_y," leap=",maximum_leap," states=",states.keys())
  main.queue_free();await process_frame
 print("Combat camera motion: ",failed," failed")
 quit(1 if failed else 0)
