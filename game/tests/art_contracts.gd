extends SceneTree
## Render-independent integration checks for model imports, animation and break-state presentation.
var failed := 0
func check(value: bool, label: String) -> void:
 if not value:
  failed+=1
  push_error(label)
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var shader: Shader = load("res://client/art/terrain.gdshader")
 check(not shader.get_shader_uniform_list().is_empty(),"Terrain exposes map uniforms")
 for id in ["bristleback","moss_golem"]:
  var definition: Dictionary = preload("res://content/content_registry.gd").monster(id)
  var sim := preload("res://simulation/monster_sim.gd").new(definition, 7, Vector2.ZERO)
  var view := preload("res://client/monster/bristleback_view.gd").new()
  view.definition=definition
  view.sim=sim
  root.add_child(view)
  await process_frame
  check(view._player!=null and view._anims.has("Walk"),id+" has locomotion animation")
  view._player.play(view._anims["Walk"])
  view._player.advance(.1)
  var skeleton: Skeleton3D=view._model.find_children("*","Skeleton3D",true,false)[0]
  var bone := skeleton.find_bone("UpperLeg.L")
  var before := skeleton.get_bone_pose_rotation(bone)
  view._player.advance(.25)
  check(not before.is_equal_approx(skeleton.get_bone_pose_rotation(bone)),id+" walk actually changes the leg pose")
  if id=="moss_golem":
   check(view.plates.size()==3,"Three Golem armor pieces are imported")
   check(view.core_mesh!=null,"Golem core is imported")
   for plate in definition.plates:sim.broken[plate]=true
   view.sync(0,.016)
   for plate in view.plates.values():check(not plate.visible,"Broken Golem armor disappears")
   check(view.core_mesh.visible,"Broken armor exposes the crystal core")
   sim.broken.clear()
   view.sync(0,.016)
   for plate in view.plates.values():check(plate.visible,"Regrown Golem armor reappears")
   check(not view.core_mesh.visible,"Regrown armor protects the crystal core")
  else:
   check(view._tusks.size()==2,"Bristleback has two breakable ivory tusks")
   view.on_sim_event({type=&"part_broken",part=&"tusks"},0)
   for tusk in view._tusks:check(not tusk.visible,"Broken tusk shell disappears")
  view.queue_free()
  await process_frame
 var hunt: Node3D = load("res://client/main.tscn").instantiate()
 hunt.weapon_id="aether_staff"
 root.add_child(hunt)
 await process_frame
 var staff: MeshInstance3D = hunt.hunter._model.find_children("Sword","MeshInstance3D",true,false)[0]
 var actual_size: Vector3 = preload("res://tests/posed_geometry.gd").bounds(staff).size
 check(actual_size[actual_size.max_axis_index()]<3.0,"Staff stays within a human-sized silhouette")
 check(actual_size[actual_size.min_axis_index()]/maxf(actual_size[actual_size.max_axis_index()],.001)<.3,"Ornate staff remains slender relative to its length")
 hunt.queue_free()
 await process_frame
 print("Art imports/animation/break-state: ",failed," failed")
 quit(1 if failed else 0)
