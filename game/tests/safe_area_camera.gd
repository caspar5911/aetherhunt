extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:
  failed+=1
  if failed<16:push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 for safe in [Rect2(160,40,1000,620),Rect2(40,24,1060,664),Rect2(96,0,1184,680)]:
  for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
   var main: Node=load("res://client/main.tscn").instantiate();main.species_id=species;main.training=true;main.seed_value=7
   root.add_child(main);main.set_process(false);main.controller.set_physics_process(false);main.hunter.set_physics_process(false);main.hunter.set_process(false)
   main.coach.done=false;main.coach.show();main._safe_poll=INF
   main._apply_safe_rect(safe)
   var sim: RefCounted=main.controller.sim;sim.monster.pos=Vector2.ZERO;sim.monster.hp=sim.monster.max_hp*100
   if not main.monster_view._quadruped:main.monster_view._player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
   for frame in 240:
    await process_frame
    if frame==120:main.coach.done=true;main.coach.hide()
    var angle := frame/240.0*TAU;var pos := Vector2(cos(angle),sin(angle))*5.5
    var actions: Array=[]
    if frame in [30,150]:sim.hunters[1].gain_aether(100);sim.hunters[1].ult_target=sim.monster.pos;actions.append(&"ultimate")
    for event in sim.step({1:{pos=pos,facing=(sim.monster.pos-pos).normalized(),actions=actions,attack_held=true,guard=false}}):main._on_sim_event(event)
    main.hunter.global_position=Vector3(sim.hunters[1].pos.x,0,sim.hunters[1].pos.y)
    main._process(1.0/60);main.hunter._leap_arc(1.0/60);main.hunter._process(1.0/60)
    if not main.monster_view._quadruped:main.monster_view._player.advance(1.0/60)
    main.monster_view._skeleton.force_update_all_bone_transforms();await main.camera.framed
    for actor in [main.hunter,main.monster_view]:
     if actor==main.monster_view and main.camera.target_weight<.999:continue
     for point in actor.get_head_framing_points():
      var at: Vector2=main.camera.unproject_position(point)
      check(safe.has_point(at) and at.y>=main.camera.hud_top_clearance-4.1,species+" current posed head clears cutout/HUD")
    var foot: Vector2=main.touch.get_global_transform_with_canvas().affine_inverse()*main.camera.unproject_position(main.hunter.global_position)
    for i in main.touch.BUTTONS.size():
     if not main.touch.action_visible(main.touch.BUTTONS[i][0]):continue
     var button: Array=main.touch._button_rect(i)
     check(foot.distance_to(button[0])>float(button[1])+8,species+" inset foot clears action "+String(main.touch.BUTTONS[i][0]))
   main.queue_free();await process_frame
 print("Safe-area posed camera: ",failed," failed")
 quit(1 if failed else 0)
