extends RefCounted
## QA bounds use deformed skin vertices, not the raw import-node scale cancelled by inverse binds.
static func bind_transform(mesh: MeshInstance3D, slot: int) -> Transform3D:
 var skeleton := mesh.get_node(mesh.skeleton) as Skeleton3D
 var bone := mesh.skin.get_bind_bone(slot)
 if mesh.skin.get_bind_name(slot)!=&"":bone=skeleton.find_bone(mesh.skin.get_bind_name(slot))
 return skeleton.global_transform*skeleton.get_bone_global_pose(bone)*mesh.skin.get_bind_pose(slot)

static func bounds(mesh: MeshInstance3D) -> AABB:
 if mesh.skin==null:return mesh.global_transform*mesh.get_aabb()
 var transforms := []
 for slot in mesh.skin.get_bind_count():transforms.append(bind_transform(mesh,slot))
 var result := AABB()
 var first := true
 for surface in mesh.mesh.get_surface_count():
  var arrays := mesh.mesh.surface_get_arrays(surface)
  var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var bones: PackedInt32Array=arrays[Mesh.ARRAY_BONES]
  var weights: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
  var influences := bones.size()/maxi(1,vertices.size())
  for i in vertices.size():
   var point := Vector3.ZERO
   if bones.is_empty():point=mesh.global_transform*vertices[i]
   else:
    for influence in range(influences):
     var offset := i*influences+influence
     if weights[offset]>0:point+=(transforms[bones[offset]] as Transform3D)*vertices[i]*weights[offset]
   if first:result=AABB(point,Vector3.ZERO);first=false
   else:result=result.expand(point)
 return result
