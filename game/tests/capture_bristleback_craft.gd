extends SceneTree
const Setup := preload("res://tests/capture_setup.gd")
var world: Node3D
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 Setup.prepare(root,Vector2i(1280,720))
 world=Node3D.new()
 root.add_child(world)
 var env := WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color("263b42")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color("c8ded9")
 env.environment.ambient_light_energy=.65
 world.add_child(env)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-45,-30,0)
 sun.light_energy=1.4
 world.add_child(sun)
 var floor_mesh := MeshInstance3D.new()
 var plane := PlaneMesh.new()
 plane.size=Vector2(30,30)
 floor_mesh.mesh=plane
 var floor_mat := StandardMaterial3D.new()
 floor_mat.albedo_color=Color("3d514c")
 floor_mesh.material_override=floor_mat
 world.add_child(floor_mesh)
 var model: Node3D=load("res://assets/models/aether/bristleback.glb").instantiate()
 world.add_child(model)
 var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 print("Candidate clips: ",player.get_animation_list())
 var camera := Camera3D.new()
 world.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=8
 var views := [{name="three-quarter",at=Vector3(7,5,8),clip="Idle",time=0.0},{name="side",at=Vector3(10,3,0),clip="Walk",time=.22},{name="stomp-windup",at=Vector3(7,5,8),clip="StompWindup",time=.65},{name="sweep",at=Vector3(7,5,8),clip="Sweep",time=.15},{name="death",at=Vector3(7,5,8),clip="Death",time=1.1}]
 for view in views:
  camera.position=view.at
  camera.look_at(Vector3(0,1.4,0))
  for full in player.get_animation_list():
   if String(full).get_slice("|",String(full).get_slice_count("|")-1)==view.clip:
    player.play(full)
    player.seek(view.time,true)
    player.pause()
  for i in range(3):await process_frame
  await RenderingServer.frame_post_draw
  var path: String= "res://../build/verification/bristleback-"+view.name+".png"
  root.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
  print("Saved ",path)
 world.queue_free()
 await process_frame
 quit()
