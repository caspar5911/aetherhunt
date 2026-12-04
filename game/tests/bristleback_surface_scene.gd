extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var definition := preload("res://content/content_registry.gd").monster("bristleback")
 var view := preload("res://client/monster/bristleback_view.gd").new();view.definition=definition
 view.sim=preload("res://simulation/monster_sim.gd").new(definition,7,Vector2.ZERO);root.add_child(view)
 var original: Node3D=load("res://assets/models/aether/bristleback.glb").instantiate();root.add_child(original)
 var player: AnimationPlayer=original.find_children("*","AnimationPlayer",true,false)[0]
 var skeleton: Skeleton3D=original.find_children("*","Skeleton3D",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 view._player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 check(player.get_animation_list()==view._player.get_animation_list(),"all original clips retained")
 var sampled := 0
 for clip in player.get_animation_list():
  for fraction in [0.0,.27,.63,.99]:
   player.play(clip,0);view._player.play(clip,0)
   var seconds: float= player.get_animation(clip).length*fraction
   player.seek(seconds,true);view._player.seek(seconds,true)
   skeleton.force_update_all_bone_transforms();view._skeleton.force_update_all_bone_transforms()
   for bone in skeleton.get_bone_count():
    check(skeleton.get_bone_name(bone)==view._skeleton.get_bone_name(bone) and skeleton.get_bone_global_pose(bone).is_equal_approx(view._skeleton.get_bone_global_pose(bone)),"source bone pose preserved: "+String(clip)+"/"+str(bone));sampled+=1
 var triangles := 0;var surfaces := 0;var textured := 0
 for node in view._all(view._model):
  if not node is MeshInstance3D:continue
  for surface in node.mesh.get_surface_count():
   surfaces+=1
   var arrays: Array=node.mesh.surface_get_arrays(surface)
   var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
   triangles+=indices.size()/3 if not indices.is_empty() else arrays[Mesh.ARRAY_VERTEX].size()/3
   var material: StandardMaterial3D=node.get_active_material(surface)
   if material.albedo_texture==null:continue
   textured+=1
   check(material.albedo_texture.get_width()==1024 and material.albedo_texture.get_height()==1024,"authored atlas imported at intended size")
   check(material.roughness_texture!=null and material.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN,"roughness sampled from linear ORM green")
   check(material.albedo_texture.get_image().has_mipmaps() and material.roughness_texture.get_image().has_mipmaps(),"authored albedo/roughness have mipmaps for minified combat views")
   check(material.metallic==0 and material.albedo_color==Color.WHITE,"organic nonmetallic material retains baked albedo without double tint")
 check(surfaces==23 and textured==21 and triangles==7466,"surface/triangle count unchanged; exactly21 authored texture surfaces")
 print("Bristleback imported surfaces/motion: ",failed," failed; bone samples=",sampled)
 view.sync(0,0)
 check(view._tusks.size()==2 and view._bristles.size()==14,"all original breakable tusks and crest nodes retained")
 for part in [&"tusks",&"mane"]:
  view.sim.broken[part]=0
  view.on_sim_event({type=&"part_broken",part=part},0)
 view.sync(0,0)
 for node in view._tusks+view._bristles:check(not node.visible,"broken part hides its textured source shell")
 var fresh := preload("res://client/monster/bristleback_view.gd").new();fresh.definition=definition
 fresh.sim=preload("res://simulation/monster_sim.gd").new(definition,7,Vector2.ZERO);root.add_child(fresh)
 for node in fresh._tusks+fresh._bristles:check(node.visible,"new hunt restores parts without sharing another view break state")
 fresh.queue_free()
 for node in view._model.find_children("*","MeshInstance3D",true,false):
  for surface in node.mesh.get_surface_count():
   var base: StandardMaterial3D=node.mesh.surface_get_material(surface)
   var tinted := preload("res://client/monster/material_identity.gd").make(base,"bristleback",{tint=Color.RED})
   check(tinted.albedo_texture==base.albedo_texture and tinted.roughness_texture==base.roughness_texture,"tier styling retains both authored maps")
   if base.resource_name in ["Eyes and nostrils","Amber eyes"]:check(tinted.albedo_color==base.albedo_color,"tier styling protects eyes/nostrils")
 view.queue_free();original.queue_free();await process_frame
 quit(1 if failed else 0)
