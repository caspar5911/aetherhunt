extends SceneTree
func _initialize() -> void:run.call_deferred()
func shot(label: String) -> void:
 for i in range(3):await process_frame
 await RenderingServer.frame_post_draw
 var prefix := "map-craft-behind-" if "--behind" in OS.get_cmdline_user_args() else "map-craft-"
 if "--cutaway-off" in OS.get_cmdline_user_args():prefix="map-control-occlusion-"
 var path := ProjectSettings.globalize_path("res://../build/verification/"+prefix+label+".png")
 root.get_texture().get_image().save_png(path)
 print("Saved ",path)
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 var main: Node3D=load("res://client/main.tscn").instantiate()
 main.world_id="emerald_forest"
 main.seed_value=7
 main.training=true
 root.add_child(main)
 main.controller.sim.monster.paused=true
 # Scene-only art inspection: preserve gameplay HUD, omit the tutorial/debug overlays for clean evidence.
 if is_instance_valid(main.coach):main.coach.hide()
 main._debug.hide()
 var forest: Node3D=main.get_node("World")
 var landmarks: Node3D=forest.get_node("Landmarks")
 if "--cutaway-off" in OS.get_cmdline_user_args():landmarks.set_process(false)
 for placement in landmarks.placements+landmarks.islands:
  var area: Dictionary=forest.world.area(placement.area)
  var at: Vector2=placement.at+Vector2(0,-4.3 if "--behind" in OS.get_cmdline_user_args() else 4.3)
  if placement.area==&"camp":at=forest.world.hunter_start
  at=forest.world.clamp_point(at,.5)
  main.hunter.global_position=Vector3(at.x,.2,at.y)
  main.hunter.velocity=Vector3.ZERO
  main.camera._place(1.0)
  for i in range(12):await physics_frame
  await shot(String(placement.area))
 main.queue_free()
 await process_frame
 quit()
