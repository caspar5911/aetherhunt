extends SceneTree
var suffix := ""
func _initialize() -> void:run.call_deferred()
func shot(label: String) -> bool:
 if root.size!=Vector2i(1280,960):root.size=Vector2i(1280,960)
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/staff-target-"+label+suffix+".png")
 var screenshot := root.get_texture().get_image()
 if screenshot.get_size()!=Vector2i(1280,960):push_error("Resized staff capture");quit(1);return false
 if screenshot.save_png(path)!=OK:push_error("Failed staff capture");quit(1);return false
 print("Saved ",path);return true
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,960))
 root.unresizable=true
 var args := OS.get_cmdline_user_args();var source := ""
 if "--baseline" in args:suffix="-baseline"
 for arg in args:
  if arg.begins_with("--source="):source=arg.trim_prefix("--source=");suffix="-before"
 if "--compat" in args:suffix+="-compat"
 var stage := Node3D.new();root.add_child(stage);preload("res://client/world/clearing.gd").add_environment(stage)
 var floor := MeshInstance3D.new();var plane := PlaneMesh.new();plane.size=Vector2(20,20);floor.mesh=plane
 var mat := StandardMaterial3D.new();mat.albedo_color=Color("344d49");floor.material_override=mat;stage.add_child(floor)
 var actor: CharacterBody3D;var model: Node3D
 if source.is_empty():
  actor=load("res://client/hunter/hunter.gd").new();actor.combat=preload("res://simulation/hunter_combat.gd").new(preload("res://content/content_registry.gd").weapon("aether_staff"),1)
  stage.add_child(actor);actor.set_physics_process(false);actor.set_process(false);actor.configure_appearance();actor.rotation.y=PI;model=actor._model
 else:
  var document := GLTFDocument.new();var state := GLTFState.new();check_import(document.append_from_file(source,state))
  model=document.generate_scene(state);model.scale=Vector3.ONE*1.4;stage.add_child(model)
  for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
   for surface in mesh.mesh.get_surface_count():
    var base := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
    if base==null:continue
    var material := base.duplicate() as StandardMaterial3D
    if base.resource_name=="Head_Authored":material.vertex_color_use_as_albedo=true
    if not (mesh.name in ["Sword"] or base.resource_name.begins_with("Craft_")):material.roughness=.82;material.metallic=0
    material.rim_enabled=true;material.rim=.25;material.rim_tint=.4
    if mesh.skin==null:material.next_pass=preload("res://client/monster/bristleback_view.gd")._ink_pass()
    mesh.set_surface_override_material(surface,material)
 var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0];player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var clips := {}
 for full in player.get_animation_list():clips[String(full).get_slice("|",String(full).get_slice_count("|")-1)]=full
 player.play(clips.Aether_Ready);player.seek(0,true)
 var camera := Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=4.2;stage.add_child(camera);camera.make_current()
 for view in [{id="front",at=Vector3(0,2.1,6)},{id="quarter",at=Vector3(4,3.0,6)},{id="side",at=Vector3(6,2.6,0)},{id="rear",at=Vector3(4,3.0,-6)}]:
  camera.position=view.at;camera.look_at(Vector3(0,1.65,0))
  if not await shot("starter-"+view.id):return
 if is_instance_valid(actor):
  camera.position=Vector3(4,3.0,6);camera.look_at(Vector3(0,1.65,0))
  actor.apply_gear_identity({weapon="bristleback_aether_staff_2",helm="moss_golem_helm",body="gloomling_body",boots="bogfrog_boots"})
  if not await shot("mixed-quarter"):return
  actor.apply_gear_identity(preload("res://simulation/gear_identity.gd").empty())
  for clip in ["Aether_Bolt","Aether_Field","Aether_Pierce","Aether_Channel","Aether_Blink","Aether_Run","Roll","Death"]:
   player.play(clips[clip]);player.seek(.4 if clip not in ["Roll","Death"] else .65,true)
   if not await shot(clip.to_lower()):return
 quit()
func check_import(error: Error) -> void:
 if error!=OK:push_error("baseline GLTF import failed");quit(1)
