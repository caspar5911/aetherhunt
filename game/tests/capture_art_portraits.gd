extends SceneTree
## Rebuild UI portraits from the actual shipped models, not external concept art.
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(384,320))
 root.transparent_bg = true
 var stage := Node3D.new()
 root.add_child(stage)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-40,-35,0)
 sun.light_energy=1.4
 stage.add_child(sun)
 var fill := DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-25,150,0)
 fill.light_color=Color("7eafb7")
 fill.light_energy=.8
 stage.add_child(fill)
 var env := WorldEnvironment.new()
 var e := Environment.new()
 e.background_mode=Environment.BG_COLOR
 e.background_color=Color(0,0,0,0)
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color=Color("99b5ba")
 e.ambient_light_energy=.5
 env.environment=e
 stage.add_child(env)
 var camera := Camera3D.new()
 stage.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=3.5
 camera.position=Vector3(3.5,2.8,5)
 camera.look_at(Vector3(0,1.2,0))
 camera.make_current()
 var folder := ProjectSettings.globalize_path("res://assets/ui/portraits")
 DirAccess.make_dir_recursive_absolute(folder)
 for id in ["hunter","staff","marksman","crusher","bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
  if "--bristleback-only" in OS.get_cmdline_user_args() and id!="bristleback":continue
  if "--hunters-only" in OS.get_cmdline_user_args() and id not in ["hunter","staff","marksman","crusher"]:continue
  if "--monsters-only" in OS.get_cmdline_user_args() and id in ["hunter","staff","marksman","crusher"]:continue
  var only := ""
  for arg in OS.get_cmdline_user_args():
   if arg.begins_with("--only="):only=arg.trim_prefix("--only=")
  if only!="" and id!=only:continue
  var model: Node3D
  if id in ["hunter","staff","marksman","crusher"]:
   var hunter: CharacterBody3D = load("res://client/hunter/hunter.gd").new()
   var weapon: Dictionary=preload("res://content/content_registry.gd").weapon({"hunter":"sword_and_shield","staff":"aether_staff","marksman":"marksman","crusher":"crusher"}[id])
   hunter.combat=preload("res://simulation/hunter_combat.gd").new(weapon,1)
   stage.add_child(hunter)
   hunter.set_physics_process(false)
   hunter.configure_appearance()
   hunter.rotation.y=PI
   model=hunter
  else:
   var entry: Dictionary = preload("res://client/monster/bristleback_view.gd").MODELS[StringName(id)]
   var definition: Dictionary=preload("res://content/content_registry.gd").monster(id)
   var view := preload("res://client/monster/bristleback_view.gd").new()
   view.definition=definition
   view.sim=preload("res://simulation/monster_sim.gd").new(definition,7,Vector2.ZERO)
   view.sim.aware=true
   view.sim.facing=Vector2(0,1)
   stage.add_child(view)
   view.scale=Vector3.ONE/float(entry.scale)
   view.sync(0,.016)
   view._player.advance(.2)
   view._player.pause()
   model=view
  camera.size=5.5 if id=="emberwing" else (4.5 if id not in ["hunter","staff","marksman","crusher"] else 3.5)
  if id=="bristleback":
   camera.size=6.8
   camera.position=Vector3(5,3.8,7)
   camera.look_at(Vector3(0,1.5,0))
  else:
   camera.position=Vector3(3.5,2.8,5)
   if id=="staff":camera.size=4.6;camera.look_at(Vector3(0,1.6,0))
   elif id in ["hunter","crusher"]:camera.size=4.2;camera.look_at(Vector3(0,1.5,0))
   else:camera.look_at(Vector3(0,1.2,0))
  for i in 6:await process_frame
  await RenderingServer.frame_post_draw
  var result := root.get_texture().get_image().save_png(folder+"/"+id+".png")
  if result!=OK:quit(1);return
  print("PORTRAIT ",id)
  model.queue_free()
  await process_frame
 stage.queue_free()
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 quit(0)
