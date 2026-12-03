extends "res://tests/capture_combat_framing.gd"
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
  var main: Node=load("res://client/main.tscn").instantiate();main.species_id=species;main.seed_value=7;main.training=true
  root.add_child(main);pose(main,Vector2(3,4),Vector2.ZERO)
  var sim: RefCounted=main.controller.sim;sim.monster.hp=sim.monster.max_hp*.75
  var parts: Array=sim.monster.data.parts.filter(func(p):return float(p.break_damage)>0)
  sim.monster.part_taken[parts[0].id]=float(parts[0].break_damage)*.5
  if parts.size()>1:
   sim.monster.broken[parts[1].id]=true;main.monster_view.on_sim_event({type=&"part_broken",part=parts[1].id},sim.tick)
  sim.monster.enraged_until=sim.tick+1200;main.monster_view._set_rage(true)
  if species=="bristleback":
   sim.hunters[1].hp=0;sim.hunters[1].state=&"downed";sim.hunters[1].downed_until=sim.tick+900
  if species=="moss_golem":
   main.coach.show();main.camera.hud_top_clearance=180
  main.hud._process(0);main.camera._place(1)
  await shot("interface-state-"+species)
  main.queue_free();await process_frame
 quit(0)
