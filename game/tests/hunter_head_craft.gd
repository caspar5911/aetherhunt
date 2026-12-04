extends SceneTree
const Geometry := preload("res://tests/posed_geometry.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 for role in preload("res://client/hunter/motion_catalog.gd").DATA:
  var model: Node3D=load(preload("res://client/hunter/motion_catalog.gd").DATA[role].path).instantiate();root.add_child(model)
  var head: MeshInstance3D=model.find_child("Aether_Head_"+role,true,false)
  check(head!=null,role+" has authored face and kit head silhouette")
  if head!=null:
   var skeleton: Skeleton3D=head.get_node(head.skeleton)
   var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
   player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
   var clips := {}
   for full in player.get_animation_list():clips[String(full).get_slice("|",String(full).get_slice_count("|")-1)]=full
   for clip in ["Aether_Ready","Aether_Run","Roll","Death"]:
    player.play(clips[clip])
    for time in [0.0,.25,.5,.75]:
     player.seek(time,true)
     var bounds := Geometry.bounds(head)
     var anchor: Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Head"))).origin
     check(bounds.get_center().distance_to(anchor)<.4,"posed head stays near current Head bone")
     check(bounds.position.is_finite() and bounds.size.is_finite() and bounds.size.length()<1.0,"posed head remains finite and attached in metre scale")
   var total_triangles := 0
   for surface in head.mesh.get_surface_count():
    var arrays: Array=head.mesh.surface_get_arrays(surface)
    var positions: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
    var bones: PackedInt32Array=arrays[Mesh.ARRAY_BONES];var weights: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS];var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
    var influences := bones.size()/maxi(1,positions.size())
    total_triangles+=indices.size()/3
    for i in positions.size():
     check(positions[i].is_finite() and normals[i].is_finite() and normals[i].length()>.95,"finite head position and unit normal")
     var total := 0.0
     for j in influences:
      var offset := i*influences+j;total+=weights[offset]
      if weights[offset]>0:
       var slot: int=bones[offset];var bone: int=head.skin.get_bind_bone(slot)
       if head.skin.get_bind_name(slot)!=&"":bone=skeleton.find_bone(head.skin.get_bind_name(slot))
       check(skeleton.get_bone_name(bone)==&"Head","every authored face landmark follows Head bone")
     check(absf(total-1)<.0001,"head skin partitions one")
    for i in range(0,indices.size(),3):
     var a := positions[indices[i]];var b := positions[indices[i+1]];var c := positions[indices[i+2]]
     var cross := (b-a).cross(c-a)
     check(cross.length_squared()>1e-22,"authored head has no collapsed triangle")
     check(cross.dot(normals[indices[i]]+normals[indices[i+1]]+normals[indices[i+2]])<0,"head triangle winding agrees with exported normals")
   check(total_triangles<1400,"authored head stays within 1400-triangle budget")
   print("HEAD_QA ",role," triangles=",total_triangles," surfaces=",head.mesh.get_surface_count())
   check(model.find_child("Medieval_Head",true,false)==null and model.find_child("Casual_Head",true,false)==null,"source head removed rather than overlapped")
   check(head.mesh.get_surface_count()==1 and head.mesh.surface_get_material(0).resource_name=="Head_Authored","face landmarks batch into one mobile surface")
   var colours: PackedColorArray=head.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
   var palette := {}
   for colour in colours:palette[colour.to_html()]=true
   check(palette.size()>=7 and colours.size()==head.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(),"authored skin hair eye and lip colours survive runtime import")
  model.free()
 print("Hunter head craft: ",failed," failed");quit(1 if failed else 0)
