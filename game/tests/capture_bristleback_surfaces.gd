extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,960))
 root.unresizable=true
 var candidate := "--candidate" in OS.get_cmdline_user_args()
 var suffix := "-after" if candidate else "-before"
 if "--compat" in OS.get_cmdline_user_args():suffix+="-compat"
 var stage := Node3D.new();root.add_child(stage)
 preload("res://client/world/clearing.gd").add_environment(stage)
 var plane := MeshInstance3D.new();var mesh := PlaneMesh.new();mesh.size=Vector2(30,30);plane.mesh=mesh
 var floor_mat := StandardMaterial3D.new();floor_mat.albedo_color=Color("344d49");plane.material_override=floor_mat;stage.add_child(plane)
 var path := "res://assets/models/aether/bristleback_surfaced.glb" if candidate else "res://assets/models/aether/bristleback.glb"
 var model: Node3D=load(path).instantiate();stage.add_child(model)
 var definition: Dictionary=preload("res://content/content_registry.gd").monster("bristleback")
 for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  for surface in node.mesh.get_surface_count():
   var material := preload("res://client/monster/material_identity.gd").make(node.mesh.surface_get_material(surface),"bristleback",definition)
   material.next_pass=preload("res://client/monster/bristleback_view.gd")._ink_pass();node.set_surface_override_material(surface,material)
 var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0];player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var clips := {}
 for full in player.get_animation_list():clips[String(full).get_slice("|",String(full).get_slice_count("|")-1)]=full
 var camera := Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=7.2;stage.add_child(camera);camera.make_current()
 for view in [{id="quarter",at=Vector3(7,5,8),clip="Idle",time=0.0},{id="side",at=Vector3(10,3,0),clip="Walk",time=.22},{id="rear",at=Vector3(7,4,-8),clip="Idle",time=0.0},{id="hunt-angle",at=Vector3(0,9,7),clip="Idle",time=0.0},{id="stomp",at=Vector3(7,5,8),clip="StompWindup",time=.65},{id="sweep",at=Vector3(7,5,8),clip="Sweep",time=.15},{id="death",at=Vector3(7,5,8),clip="Death",time=1.1}]:
  camera.position=view.at;camera.look_at(Vector3(0,1.5,0));player.play(clips[view.clip]);player.seek(view.time,true)
  for i in 4:await process_frame
  await RenderingServer.frame_post_draw
  var out := ProjectSettings.globalize_path("res://../build/verification/bristle-surfaces-"+view.id+suffix+".png")
  var screenshot := root.get_texture().get_image()
  if screenshot.get_size()!=Vector2i(1280,960):push_error("stage capture resized: "+str(screenshot.get_size()));quit(1);return
  var error := screenshot.save_png(out)
  if error!=OK:push_error("surface capture failed");quit(1);return
  print("Saved ",out)
 quit()
