extends "res://tests/capture_combat_framing.gd"
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 for species in ["bogfrog","gloomling","emberwing","sporeling"]:
  var main: Node=load("res://client/main.tscn").instantiate();main.species_id=species;main.training=true;main.seed_value=7
  root.add_child(main);pose(main,Vector2(3,4),Vector2.ZERO)
  main.monster_view._set_rage(true)
  await shot("material-"+species+"-rage")
  main.monster_view._set_rage(false)
  var part: StringName={"bogfrog":&"eyes","gloomling":&"horns","emberwing":&"wings","sporeling":&"cap"}[species]
  main.monster_view.on_sim_event({type=&"part_broken",part=part},0)
  main.monster_view._pose(0);main.camera._place(1)
  await shot("material-"+species+"-broken")
  main.queue_free();await process_frame
 quit(0)
