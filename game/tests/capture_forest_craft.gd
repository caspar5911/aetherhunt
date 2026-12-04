extends SceneTree
func _initialize() -> void:run.call_deferred()
var capture_size := Vector2i(1280,720)
var suffix := ""
func shot(label: String) -> bool:
 if root.size!=capture_size:root.size=capture_size
 for i in range(3):await process_frame
 await RenderingServer.frame_post_draw
 var prefix := "map-craft-behind-" if "--behind" in OS.get_cmdline_user_args() else "map-craft-"
 if "--cutaway-off" in OS.get_cmdline_user_args():prefix="map-control-occlusion-"
 var path := ProjectSettings.globalize_path("res://../build/verification/"+prefix+label+suffix+".png")
 var screenshot := root.get_texture().get_image()
 if screenshot.get_size()!=capture_size:push_error("Resized capture: "+str(screenshot.get_size()));quit(1);return false
 if screenshot.save_png(path)!=OK:push_error("Capture save failed");quit(1);return false
 print("Saved ",path," size=",screenshot.get_size());return true
func run() -> void:
 if "--wide" in OS.get_cmdline_user_args():capture_size=Vector2i(1706,720);suffix+="-wide"
 if "--compat" in OS.get_cmdline_user_args():suffix+="-compat"
 preload("res://tests/capture_setup.gd").prepare(root,capture_size)
 root.unresizable=true
 var main: Node3D=load("res://client/main.tscn").instantiate()
 main.world_id="emerald_forest"
 main.seed_value=7
 main.training=true
 root.add_child(main)
 main.controller.sim.monster.paused=true
 main.controller.set_physics_process(false)
 main.hunter.set_physics_process(false)
 main.set_process(false)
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
  if not await shot(String(placement.area)):return
 main.queue_free()
 await process_frame
 quit()
