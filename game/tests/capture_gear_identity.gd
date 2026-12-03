extends SceneTree
var suffix := ""
func _initialize() -> void:run.call_deferred()
func shot(label: String) -> void:
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/gear-"+label+suffix+".png")
 root.get_texture().get_image().save_png(path);print("Saved ",path)
func run() -> void:
 if "--no-ink" in OS.get_cmdline_user_args():suffix="-no-ink"
 if "--compat" in OS.get_cmdline_user_args():suffix="-compat"
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(960,960))
 var stage := Node3D.new();root.add_child(stage)
 preload("res://client/world/clearing.gd").add_environment(stage)
 var ground := MeshInstance3D.new();var plane := PlaneMesh.new();plane.size=Vector2(15,15);ground.mesh=plane
 var mat := StandardMaterial3D.new();mat.albedo_color=Color("344d49");ground.material_override=mat;stage.add_child(ground)
 var camera := Camera3D.new();stage.add_child(camera);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=4.5
 camera.position=Vector3(4,3.2,6);camera.look_at(Vector3(0,1.65,0));camera.make_current()
 for role in preload("res://client/hunter/motion_catalog.gd").DATA:
  var actor: CharacterBody3D=load("res://client/hunter/hunter.gd").new()
  actor.combat=preload("res://simulation/hunter_combat.gd").new(preload("res://content/content_registry.gd").weapon(role),1)
  stage.add_child(actor);actor.set_physics_process(false);actor.set_process(false);actor.configure_appearance();actor.rotation.y=PI
  if "--no-ink" in OS.get_cmdline_user_args():
   for material: StandardMaterial3D in actor._model_mats:material.next_pass=null
  await shot(role+"-starter")
  for family in (["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"] if role=="aether_staff" else ["emberwing"]):
   actor.apply_gear_identity({weapon=family+"_"+role+"_2",helm=family+"_helm",body=family+"_body",boots=family+"_boots"})
   await shot(role+"-"+family)
  actor.apply_gear_identity({weapon="bristleback_"+role,helm="moss_golem_helm",body="gloomling_body",boots="bogfrog_boots"})
  await shot(role+"-mixed")
  actor.free()
 quit()
