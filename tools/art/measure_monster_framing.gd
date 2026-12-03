extends SceneTree
## Offline bind-space envelopes. Positive skin weights keep each posed vertex in their union.
func _initialize() -> void:run.call_deferred()
func measure(model: Node3D) -> Dictionary:
 var boxes := {}
 for mesh in model.find_children("*","MeshInstance3D",true,false):
  if mesh.skin==null:continue
  var skeleton: Skeleton3D=mesh.get_node(mesh.skeleton)
  for surface in mesh.mesh.get_surface_count():
   var arrays: Array=mesh.mesh.surface_get_arrays(surface)
   var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var bones: PackedInt32Array=arrays[Mesh.ARRAY_BONES]
   var weights: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
   var count := bones.size()/maxi(1,vertices.size())
   for i in vertices.size():
    for j in range(count):
     var index := i*count+j
     if weights[index]<=0:continue
     var slot: int=bones[index]
     var bone: int=mesh.skin.get_bind_bone(slot)
     if mesh.skin.get_bind_name(slot)!=&"":bone=skeleton.find_bone(mesh.skin.get_bind_name(slot))
     var name := String(skeleton.get_bone_name(bone))
     var point: Vector3=mesh.skin.get_bind_pose(slot)*vertices[i]
     boxes[name]=(boxes[name] as AABB).expand(point) if boxes.has(name) else AABB(point,Vector3.ZERO)
 var packed := {}
 for name in boxes:
  var box: AABB=boxes[name]
  packed[name]=[box.position.x,box.position.y,box.position.z,box.size.x,box.size.y,box.size.z]
 return packed
func run() -> void:
 var data := {}
 for species in preload("res://content/progression_content.gd").SPECIES:
  var view := preload("res://client/monster/bristleback_view.gd").new()
  view.definition=preload("res://content/content_registry.gd").monster(species)
  root.add_child(view)
  var packed := measure(view._model)
  var path: String=view.MODELS[StringName(species)].path
  data[species]={model_sha256=FileAccess.get_sha256(path),bones=packed}
  print("FRAMING_BIND_BOXES ",species," bones=",packed.size())
  view.queue_free();await process_frame
 var hunters := {}
 for role in preload("res://client/hunter/motion_catalog.gd").DATA:
  var path: String=preload("res://client/hunter/motion_catalog.gd").DATA[role].path
  var model: Node3D=load(path).instantiate();root.add_child(model)
  var packed := measure(model)
  hunters[role]={model_sha256=FileAccess.get_sha256(path),bones=packed}
  print("FRAMING_HUNTER_BIND_BOXES ",role," bones=",packed.size())
  model.queue_free();await process_frame
 var file := FileAccess.open("res://client/camera/monster_framing.gd",FileAccess.WRITE)
 file.store_string("extends RefCounted\n## Generated bind-space bounds: tools/art/measure_monster_framing.gd.\nconst DATA := "+JSON.stringify(data,"  ")+"\nconst HUNTERS := "+JSON.stringify(hunters,"  ")+"\n")
 file.close();quit()
