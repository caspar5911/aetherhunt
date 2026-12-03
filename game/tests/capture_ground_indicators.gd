extends "res://tests/capture_combat_framing.gd"
func run() -> void:
 wide="--wide" in OS.get_cmdline_user_args()
 var original := "--original" in OS.get_cmdline_user_args()
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1706,720) if wide else Vector2i(1280,720))
 for entry in [["bristleback","charge"],["bristleback","tusk_sweep"],["moss_golem","hammer_fist"],["moss_golem","root_line"]]:
  var main: Node=load("res://client/main.tscn").instantiate();main.species_id=entry[0];main.training=true;main.seed_value=7
  root.add_child(main);pose(main,Vector2(3,4),Vector2.ZERO)
  var sim: RefCounted=main.controller.sim.monster
  sim.state=&"windup";sim.attack=StringName(entry[1]);sim.attack_data=sim.data.attacks[sim.attack].duplicate(true);sim.facing=Vector2.DOWN
  if entry[1]=="root_line":sim.attack_data.cross=true
  main.monster_view.on_sim_event({type=&"telegraph",attack=sim.attack,ticks=100},0)
  for tick in [5,50,95]:
   main.monster_view.sync(tick,0);main.monster_view._player.pause();main.camera._place(1)
   await shot("ground-"+entry[1]+"-"+str(tick)+("-original" if original else ""))
  main.queue_free();await process_frame
 quit(0)
