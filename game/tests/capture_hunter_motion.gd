extends SceneTree
const Catalog := preload("res://client/hunter/motion_catalog.gd")
func _initialize() -> void:run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(960,960))
 var stage := Node3D.new()
 root.add_child(stage)
 preload("res://client/world/clearing.gd").add_environment(stage)
 var ground := MeshInstance3D.new()
 var plane := PlaneMesh.new()
 plane.size=Vector2(15,15)
 ground.mesh=plane
 var mat := StandardMaterial3D.new()
 mat.albedo_color=Color("344d49")
 ground.material_override=mat
 stage.add_child(ground)
 var camera := Camera3D.new()
 stage.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=5.7
 var rear := "--back" in OS.get_cmdline_user_args()
 camera.position=Vector3(-4,3.2,-6) if rear else Vector3(4,3.2,6)
 camera.look_at(Vector3(0,1.8,0))
 for role in Catalog.DATA:
  var model: Node3D=load(Catalog.DATA[role].path).instantiate()
  model.scale=Vector3.ONE*1.4
  stage.add_child(model)
  var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
  var clips := {}
  for full in player.get_animation_list():clips[String(full).get_slice("|",String(full).get_slice_count("|")-1)]=full
  var attack: String={"sword_and_shield":"Aether_SlashA","aether_staff":"Aether_Field","crusher":"Aether_Overhead","marksman":"Aether_Shot"}[role]
  var lifecycle := "--lifecycle" in OS.get_cmdline_user_args()
  var shots := [{name="ready",clip="Aether_Ready",time=0.0},{name="windup",clip=attack,time=.28},{name="contact",clip=attack,time=.4}]
  if lifecycle:shots=[{name="run",clip="Aether_Run",time=.25},{name="roll",clip="Roll",time=.35},{name="downed",clip="Death",time=.8}]
  for info in shots:
   player.play(clips[info.clip])
   player.seek(float(info.time),true)
   player.pause()
   for i in range(3):await process_frame
   await RenderingServer.frame_post_draw
   var path: String=ProjectSettings.globalize_path("res://../build/verification/"+("hunter-equipment-back-" if rear else "hunter-motion-")+role+"-"+info.name+".png")
   root.get_texture().get_image().save_png(path)
   print("Saved ",path)
  model.queue_free()
  await process_frame
 stage.queue_free()
 await process_frame
 quit()
