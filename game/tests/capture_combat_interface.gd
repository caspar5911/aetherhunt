extends "res://tests/capture_combat_framing.gd"
var before := false
func run() -> void:
 wide="--wide" in OS.get_cmdline_user_args();before="--before" in OS.get_cmdline_user_args()
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1706,720) if wide else Vector2i(1280,720))
 for kit in ["sword_and_shield","aether_staff","marksman","crusher"]:
  var main: Node=load("res://client/main.tscn").instantiate();main.weapon_id=kit;main.seed_value=7;main.training=true
  root.add_child(main);pose(main,Vector2(3,4),Vector2.ZERO)
  var sim: RefCounted=main.controller.sim;sim.scale_party(4);sim.monster.hp=sim.monster.max_hp*.5
  var parts: Array=sim.monster.data.parts.filter(func(p):return float(p.break_damage)>0)
  sim.monster.part_taken[parts[0].id]=float(parts[0].break_damage)*.62
  sim.monster.broken[parts[1].id]=true
  main.monster_view.on_sim_event({type=&"part_broken",part=parts[1].id},sim.tick)
  var hunter: RefCounted=sim.hunters[1]
  hunter.hp=hunter.max_hp*.65;hunter.shield_hp=hunter.max_hp*.3;hunter.shield_until=sim.tick+600;hunter.resolve=2;hunter.aether=hunter.kit.ultimate.aether_max
  hunter.cleave_cd.remaining=hunter.cleave_cd.duration*.5
  main.hud._process(0)
  if before:
   main.hud.hide();main.touch.hide()
   var old_hud: Control=load("/tmp/aether-interface-before-hunt_hud.gd").new();old_hud.sim=sim;main.get_node("UI").add_child(old_hud)
   var old_touch: Control=load("/tmp/aether-interface-before-touch_controls.gd").new();old_touch.kit=hunter.kit;old_touch.readiness=main._readiness;main.get_node("UI").add_child(old_touch)
  await shot("interface-"+kit+("-before" if before else ""))
  main.queue_free();await process_frame
 quit(0)
