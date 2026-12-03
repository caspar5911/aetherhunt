extends "res://tests/capture_combat_framing.gd"
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 var main: Node=load("res://client/main.tscn").instantiate();main.species_id="emberwing";main.training=true;main.seed_value=7
 root.add_child(main);pose(main,Vector2(3,4),Vector2.ZERO)
 for entry in [["Flying_Idle",.3,0.0],["Fast_Flying",.5,PI/2],["Headbutt",.5,0.0],["Death",.6,PI]]:
  var view: Node3D=main.monster_view
  view.rotation.y=float(entry[2])
  var clip: String=view._anims[entry[0]]
  view._player.play(clip,0);view._player.seek(view._player.get_animation(clip).length*float(entry[1]),true);view._player.pause();view._skeleton.force_update_all_bone_transforms();main.camera._place(1)
  await shot("emberwing-surface-"+String(entry[0]))
 main.monster_view.rotation.y=0
 var idle: String=main.monster_view._anims["Flying_Idle"]
 main.monster_view._player.play(idle,0);main.monster_view._player.seek(.3,true);main.monster_view._player.pause();main.monster_view._skeleton.force_update_all_bone_transforms();main.camera._place(1)
 main.monster_view._set_rage(true);await shot("emberwing-surface-rage")
 main.monster_view._set_rage(false);main.monster_view.on_sim_event({type=&"part_broken",part=&"wings"},0);main.monster_view._pose(0);main.camera._place(1)
 await shot("emberwing-surface-wing-break")
 for node in main.monster_view._all(main.monster_view._model):
  if node is MeshInstance3D:
   for surface in node.mesh.get_surface_count():
    var mat: StandardMaterial3D=node.get_active_material(surface)
    if mat.albedo_texture!=null:
     var im := mat.albedo_texture.get_image();print("IMPORTED_TEXTURE ",im.get_size()," format=",im.get_format()," mips=",im.has_mipmaps()," bytes=",im.get_data_size())
 main.queue_free();await process_frame;quit(0)
