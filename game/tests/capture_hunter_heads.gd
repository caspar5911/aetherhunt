extends SceneTree
const Catalog := preload("res://client/hunter/motion_catalog.gd")
func _initialize() -> void:run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(960,960))
 var args := OS.get_cmdline_user_args();var role := "sword_and_shield";var source := "";var suffix := ""
 for arg in args:
  if arg.begins_with("--role="):role=arg.trim_prefix("--role=")
  if arg.begins_with("--source="):source=arg.trim_prefix("--source=");suffix="-before"
 if "--compat" in args:suffix+="-compat"
 var stage := Node3D.new();root.add_child(stage)
 preload("res://client/world/clearing.gd").add_environment(stage)
 var model: Node3D
 if source.is_empty():
  var actor: CharacterBody3D=load("res://client/hunter/hunter.gd").new()
  actor.combat=preload("res://simulation/hunter_combat.gd").new(preload("res://content/content_registry.gd").weapon(role),1)
  stage.add_child(actor);actor.set_physics_process(false);actor.set_process(false);actor.configure_appearance();actor.rotation.y=PI
  model=actor._model
 else:
  var document := GLTFDocument.new();var state := GLTFState.new()
  if document.append_from_file(source,state)!=OK:push_error("baseline import failed");quit(1);return
  model=document.generate_scene(state)
  model.scale=Vector3.ONE*1.4;stage.add_child(model)
 var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for full in player.get_animation_list():
  if String(full).ends_with("Aether_Ready"):player.play(full);player.seek(0,true);break
 for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  if not String(node.name).contains("Head"):node.hide()
 var camera := Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=.68;stage.add_child(camera)
 for shot in [{name="front",at=Vector3(0,2.43,4)},{name="quarter",at=Vector3(2.5,2.5,4)},{name="side",at=Vector3(4,2.45,0)},{name="back",at=Vector3(0,2.45,-4)}]:
  camera.position=shot.at;camera.look_at(Vector3(0,2.40,0))
  for i in 3:await process_frame
  await RenderingServer.frame_post_draw
  var path := ProjectSettings.globalize_path("res://../build/verification/head-"+role+"-"+shot.name+suffix+".png")
  root.get_texture().get_image().save_png(path);print("Saved ",path)
 quit()
