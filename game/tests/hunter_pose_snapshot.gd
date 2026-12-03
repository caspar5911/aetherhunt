extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var data := {}
 for role in preload("res://client/hunter/motion_catalog.gd").DATA:
  var model: Node3D=load(preload("res://client/hunter/motion_catalog.gd").DATA[role].path).instantiate()
  root.add_child(model)
  var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  var skeleton: Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
  for clip in player.get_animation_list():
   var short := String(clip).get_slice("|",String(clip).get_slice_count("|")-1)
   var length: float=player.get_animation(clip).length
   player.play(clip)
   for step in 5:
    player.seek(length*step/4.0,true);skeleton.force_update_all_bone_transforms()
    for bone in ["Body","Torso","Chest","Head","UpperArm.L","UpperArm.R","LowerArm.L","LowerArm.R","Wrist.L","Wrist.R","UpperLeg.L","UpperLeg.R","LowerLeg.L","LowerLeg.R","Foot.L","Foot.R"]:
     var pose := skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone(bone))
     var values := []
     for v in [pose.basis.x,pose.basis.y,pose.basis.z,pose.origin]:values.append_array([v.x,v.y,v.z])
     data[role+"/"+short+"/"+str(step)+"/"+bone]=values
  model.queue_free();await process_frame
 var path := "/tmp/hunter-pose-snapshot.json"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="):path=arg.trim_prefix("--out=")
 var file := FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(data));file.close()
 print("POSE_SNAPSHOT ",data.size()," samples ",path)
 quit()
