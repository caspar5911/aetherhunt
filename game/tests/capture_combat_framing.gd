extends SceneTree
var wide := false
var comparison_script := ""
var comparison_camera: Camera3D
func _initialize() -> void:run.call_deferred()
func shot(label: String) -> void:
 if is_instance_valid(comparison_camera):
  for i in 30:comparison_camera._place(1)
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/combat-frame-"+label+("-wide" if wide else "")+("-before" if comparison_script!="" else "")+".png")
 root.get_texture().get_image().save_png(path);print("Saved ",path)
func pose(main: Node,hunter_at: Vector2,monster_at: Vector2) -> void:
 main.controller.set_physics_process(false);main.hunter.set_physics_process(false);main.hunter.set_process(false);main.set_process(false);main.camera.set_physics_process(false);main.camera.set_process(false)
 main._debug.hide()
 if is_instance_valid(main.coach):main.coach.hide()
 main.camera.hud_top_clearance=0.0
 main.controller.sim.monster.pos=monster_at
 main.controller.sim.monster.facing=(hunter_at-monster_at).normalized()
 main.monster_view.sync(0,0)
 main.monster_view._player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 main.monster_view._player.seek(.15,true);main.monster_view._player.pause();main.monster_view._skeleton.force_update_all_bone_transforms()
 main.hunter.global_position=Vector3(hunter_at.x,0,hunter_at.y)
 var facing: Vector2=(monster_at-hunter_at).normalized()
 main.hunter.rotation.y=atan2(-facing.x,-facing.y)
 main.hunter._process(0)
 main._target_ring.global_position=main.monster_view.global_position+Vector3.UP*.05
 main.camera._place(1)
 if comparison_script!="":
  comparison_camera=load(comparison_script).new()
  comparison_camera.follow=main.hunter;comparison_camera.target=main.monster_view;comparison_camera.world=main.world
  main.add_child(comparison_camera);comparison_camera.set_physics_process(false);comparison_camera.set_process(false);comparison_camera.make_current()
  main.get_node("UI/MonsterPointer").camera=comparison_camera
  if main.get_node("World").has_method("set_observer"):main.get_node("World").set_observer(main.hunter,comparison_camera)
func run() -> void:
 wide="--wide" in OS.get_cmdline_user_args()
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--comparison="):comparison_script=arg.trim_prefix("--comparison=")
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1706,720) if wide else Vector2i(1280,720))
 for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
  var main: Node=load("res://client/main.tscn").instantiate();main.species_id=species;main.seed_value=7;main.training=true
  root.add_child(main)
  pose(main,Vector2(3,5),Vector2.ZERO)
  await process_frame;main.camera._place(1)
  await shot(species)
  if species=="bristleback" and is_instance_valid(main.coach):
   main.coach.show();main.camera.hud_top_clearance=180;main.camera._place(1);await shot("bristleback-coach");main.coach.hide();main.camera.hud_top_clearance=0;main.camera._place(1)
  if species in ["bristleback","sporeling"]:
   main.hunter.global_position=Vector3(0,0,17);main.hunter.rotation.y=0;main.camera._place(1)
   await shot(species+"-range17")
  main.queue_free();await process_frame
 for area_id in ["camp","meadow","grove","hollow","nest"]:
  var main: Node=load("res://client/main.tscn").instantiate();main.species_id="emberwing";main.world_id="emerald_forest";main.seed_value=7;main.training=true
  root.add_child(main)
  var area: Dictionary=main.world.area(StringName(area_id))
  var direction := Vector2.DOWN if area_id=="camp" else (Vector2.UP if area_id=="nest" else Vector2.RIGHT)
  var at: Vector2=main.world.clamp_point(area.centre+direction*(float(area.radius)-1),.5)
  at=main.world.push_out(at,.45,main.world.obstacles)[0]
  var monster_at: Vector2=main.world.monster_start if area_id=="camp" else main.world.push_out(area.centre-direction*2,float(main.monster_view.definition.body_radius),main.world.obstacles)[0]
  pose(main,at,monster_at)
  await process_frame;main.camera._place(1)
  await shot("forest-"+area_id+"-edge")
  main.queue_free();await process_frame
 var far: Node=load("res://client/main.tscn").instantiate();far.species_id="gloomling";far.training=true;root.add_child(far)
 pose(far,Vector2.ZERO,Vector2(21,-15));await process_frame;far.camera._place(1)
 await shot("clearing-far-pointer")
 far.queue_free();await process_frame
 quit()
