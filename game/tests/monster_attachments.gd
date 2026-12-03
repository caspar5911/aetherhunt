extends SceneTree
const Geometry := preload("res://tests/posed_geometry.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 for species in ["bogfrog","gloomling"]:
  var main: Node=load("res://client/main.tscn").instantiate();main.species_id=species;root.add_child(main)
  main.controller.set_physics_process(false)
  await process_frame;await process_frame
  var view: Node3D=main.monster_view
  var parts: Array=view._frog_eyes if species=="bogfrog" else view._horns
  check(parts.size()==2,species+" has two breakable parts")
  for phase in [0.0,.3,.6]:
   view._player.seek(phase,true);view._skeleton.force_update_all_bone_transforms()
   await process_frame
   var head: Transform3D=view._skeleton.global_transform*view._skeleton.get_bone_global_pose(view._skeleton.find_bone("Head"))
   for part in parts:
    var bounds := Geometry.bounds(part)
    check(bounds.size.length()<1.0 and bounds.size.length()>.1,species+" attachment has metre-scale dimensions")
    check(part.global_position.distance_to(head.origin)<1.2,species+" attachment remains on the animated head")
  view.on_sim_event({type=&"part_broken",part=&"eyes" if species=="bogfrog" else &"horns"},0)
  for part in parts:
   if species=="bogfrog":check(not part.visible,"Broken eye caps disappear")
   else:check(part.scale==Vector3(.4,.2,.4) and Geometry.bounds(part).size.length()<.3,"Broken horns shrink to metre-scale stumps")
  main.queue_free();await process_frame
 print("Monster attachments: ",failed," failed")
 quit(1 if failed else 0)
