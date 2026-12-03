extends SceneTree
const Catalog := preload("res://client/hunter/motion_catalog.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:
  failed+=1
  push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 for role in Catalog.DATA:
  var model: Node3D=load(Catalog.DATA[role].path).instantiate()
  model.scale=Vector3.ONE*1.4
  root.add_child(model)
  await process_frame
  var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
  var skeleton: Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
  var clips := {}
  for full in player.get_animation_list():clips[String(full).get_slice("|",String(full).get_slice_count("|")-1)]=full
  var weapon := model.find_child("Rifle" if role=="marksman" else "Sword",true,false) as MeshInstance3D
  check(weapon!=null,role+" has original role-specific weapon mesh")
  if weapon!=null:
   var size: Vector3=preload("res://tests/posed_geometry.gd").bounds(weapon).size
   check(size[size.max_axis_index()]<3.0,role+" weapon stays within readable humanoid scale")
  for name in Catalog.DATA[role].contacts.keys()+["Aether_Ready"]:
   check(clips.has(name),role+" exports "+name)
   if not clips.has(name):continue
   player.play(clips[name])
   for time in [0.0,.07,.14,.21,.28,.35,.4,.5,.7,1.0]:
    player.seek(time,true)
    skeleton.force_update_all_bone_transforms()
    if role!="sword_and_shield":
     var palm_r: Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Middle2.R"))).origin
     var palm_l: Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Middle2.L"))).origin
     var arrays: Array=weapon.mesh.surface_get_arrays(0)
     var slot: int=arrays[Mesh.ARRAY_BONES][0]
     var skin: Transform3D=preload("res://tests/posed_geometry.gd").bind_transform(weapon,slot)
     var shaft_axis := (skin.basis*Vector3(0,0,1)).normalized()
     var offset := palm_l-palm_r
     var miss := (offset-shaft_axis*offset.dot(shaft_axis)).length()
     check(miss<.045,role+" two-hand grip stays on the shaft in "+name+" at "+str(time)+" (miss "+str(miss)+")")
    for side in ["L","R"]:
     var point: Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Foot."+side))).origin
     check(point.is_finite(),role+" exported foot remains finite")
     check(point.y>-.03 and point.y<.36,role+" authored stance does not bury or detach the foot")
  model.queue_free()
  await process_frame
 print("Hunter authored assets/grip/stance: ",failed," failed")
 quit(1 if failed else 0)
