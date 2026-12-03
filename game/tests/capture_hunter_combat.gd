extends SceneTree
var controls: Node
func _initialize() -> void:run.call_deferred()
func frames(count: int) -> void:
 for i in range(count):await physics_frame
func shot(label: String) -> void:
 await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/hunter-combat-"+label+".png")
 root.get_texture().get_image().save_png(path)
 print("Saved ",path)
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 controls=root.get_node("Controls")
 for role in ["sword_and_shield","aether_staff","crusher","marksman"]:
  var main: Node3D=load("res://client/main.tscn").instantiate()
  main.weapon_id=role
  main.training=true
  main.seed_value=7
  root.add_child(main)
  main.controller.sim.monster.paused=true
  if is_instance_valid(main.coach):main.coach.hide()
  main._debug.hide()
  main.hunter.global_position=Vector3(0,.2,5.0 if role in ["sword_and_shield","crusher"] else 8.0)
  main.camera._place(1.0)
  await frames(24)
  controls.press(&"attack")
  await frames(1)
  controls.release_all()
  var windup := maxi(1,roundi(float(main.hunter.combat.kit.chain[0].windup)*60.0))
  await frames(maxi(1,windup/2-1))
  await shot(role+"-windup")
  for i in range(90):
   if main.hunter.combat.state==&"recover":break
   await frames(1)
  await shot(role+"-contact")
  await frames(45)
  main.hunter.combat.gain_aether(100)
  controls.cast(&"ultimate",Vector2.ZERO)
  await frames(12)
  controls.release_all()
  await shot(role+"-ultimate")
  main.queue_free()
  await frames(2)
 quit()
