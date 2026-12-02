extends SceneTree
## Rebuild UI portraits from the actual shipped models, not external concept art.
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 root.size = Vector2i(384,320)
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
 for id in ["hunter","bristleback","moss_golem","staff"]:
  var model: Node3D
  if id in ["hunter","staff"]:
   var hunter: CharacterBody3D = load("res://client/hunter/hunter.gd").new()
   var weapon: Dictionary=preload("res://content/content_registry.gd").weapon("aether_staff" if id=="staff" else "sword_and_shield")
   hunter.combat=preload("res://simulation/hunter_combat.gd").new(weapon,1)
   stage.add_child(hunter)
   hunter.set_physics_process(false)
   hunter.configure_appearance()
   hunter.rotation.y=PI
   model=hunter
  else:
   model=load("res://assets/models/aether/"+id+".glb").instantiate()
   stage.add_child(model)
   for n in model.find_children("*", "AnimationPlayer", true, false):
    var player: AnimationPlayer=n
    for a in player.get_animation_list():
     if a.ends_with("|Idle"):
      player.play(a)
      player.advance(.2)
      player.pause()
      break
  for i in 6:await process_frame
  await RenderingServer.frame_post_draw
  var result := root.get_texture().get_image().save_png(folder+"/"+id+".png")
  if result!=OK:quit(1);return
  print("PORTRAIT ",id)
  model.queue_free()
  await process_frame
 quit(0)
