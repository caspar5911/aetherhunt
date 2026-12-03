extends "res://tests/capture_combat_framing.gd"
func run() -> void:
 wide="--wide" in OS.get_cmdline_user_args()
 var before := "--before" in OS.get_cmdline_user_args()
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1706,720) if wide else Vector2i(1280,720))
 var main: Node=load("res://client/main.tscn").instantiate();main.species_id="moss_golem";main.training=true;main.seed_value=7
 root.add_child(main);pose(main,Vector2(3,4),Vector2.ZERO)
 var view: Node3D=main.monster_view
 if before:
  var old: Node3D=load("res://assets/models/aether/moss_golem.glb").instantiate()
  var materials := {}
  for node in old.find_children("*","MeshInstance3D",true,false):
   materials[node.name]=[]
   for surface in node.mesh.get_surface_count():materials[node.name].append(node.mesh.surface_get_material(surface))
  for node in view._all(view._model):
   if node is MeshInstance3D and materials.has(node.name):
    for surface in node.mesh.get_surface_count():node.set_surface_override_material(surface,materials[node.name][surface])
  old.free()
 for entry in [["Idle",.3,0.0],["Punch",.5,PI/2],["Jump",.5,0.0],["Death",.6,PI]]:
  view.rotation.y=float(entry[2])
  var clip: String=view._anims[entry[0]]
  view._player.play(clip,0);view._player.seek(view._player.get_animation(clip).length*float(entry[1]),true);view._player.pause();view._skeleton.force_update_all_bone_transforms();main.camera._place(1)
  await shot("golem-surface-"+String(entry[0])+("-original" if before else ""))
 if not before:
  view.rotation.y=0
  view._player.play(view._anims["Idle"],0);view._player.seek(.3,true);view._player.pause();view._skeleton.force_update_all_bone_transforms();main.camera._place(1)
  view._set_rage(true);await shot("golem-surface-rage");view._set_rage(false)
  for part in [&"chest_plate",&"left_plate",&"right_plate"]:view.sim.broken[part]=0
  view.sync(0,0);view._player.pause();main.camera._place(1);await shot("golem-surface-core")
 main.queue_free();await process_frame;quit(0)
