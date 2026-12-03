extends RefCounted
## Cached bone-local boxes, evaluated by native Transform3D*AABB; no runtime mesh-vertex scan.
var _skeleton: Skeleton3D
var _bones: Array[int]=[]
var _boxes: Array[AABB]=[]
var _rigid: Array[MeshInstance3D]=[]
func _init(model: Node3D,skeleton: Skeleton3D,profile: Dictionary) -> void:
 _skeleton=skeleton
 for name in profile.get("bones",{}):
  var bone := skeleton.find_bone(name)
  if bone<0:continue
  var values: Array=profile.bones[name]
  _bones.append(bone)
  _boxes.append(AABB(Vector3(values[0],values[1],values[2]),Vector3(values[3],values[4],values[5])))
 for mesh in model.find_children("*","MeshInstance3D",true,false):
  if mesh.skin==null:_rigid.append(mesh)
func world_bounds() -> AABB:
 var result := AABB();var first := true
 for i in _bones.size():
  var pose := _skeleton.global_transform*_skeleton.get_bone_global_pose(_bones[i])
  var box: AABB=pose*_boxes[i]
  if first:result=box;first=false
  else:result=result.merge(box)
 for mesh in _rigid:
  if not is_instance_valid(mesh) or not mesh.is_visible_in_tree():continue
  var box: AABB=mesh.global_transform*mesh.get_aabb()
  if first:result=box;first=false
  else:result=result.merge(box)
 return result.grow(.12)

func head_bounds() -> AABB:
 var index := _bones.find(_skeleton.find_bone("Head"))
 if index<0:return world_bounds()
 var pose := _skeleton.global_transform*_skeleton.get_bone_global_pose(_bones[index])
 var result: AABB=pose*_boxes[index]
 for mesh in _rigid:
  if is_instance_valid(mesh) and mesh.is_visible_in_tree() and mesh.get_parent() is BoneAttachment3D:
   if mesh.get_parent().bone_name=="Head":result=result.merge(mesh.global_transform*mesh.get_aabb())
 return result.grow(.12)
