extends "res://tests/capture_combat_framing.gd"
func run() -> void:
 wide="--wide" in OS.get_cmdline_user_args()
 var before := "--before" in OS.get_cmdline_user_args()
 var suffix := ("-before" if before else "")+("-compat" if "--compat" in OS.get_cmdline_user_args() else "")
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1706,720) if wide else Vector2i(1280,720))
 for area in ["clearing","camp","meadow","grove","hollow","nest"]:
  var main: Node=load("res://client/main.tscn").instantiate();main.species_id="bristleback";main.training=true;main.seed_value=7
  if area!="clearing":main.world_id="emerald_forest"
  root.add_child(main)
  var centre := Vector2.ZERO if area=="clearing" else Vector2(main.world.area(StringName(area)).centre)
  var monster: Vector2=main.world.push_out(centre,float(main.monster_view.definition.body_radius),main.world.obstacles)[0]
  var hunter: Vector2=main.world.push_out(main.world.clamp_point(centre+Vector2(3,5),.5),.45,main.world.obstacles)[0]
  pose(main,hunter,monster)
  await shot("terrain-"+area+suffix)
  if area in ["clearing","meadow"]:
   main.hunter.global_position=Vector3(hunter.x,0,hunter.y+11);main.camera._place(1)
   await shot("terrain-"+area+"-far"+suffix)
  main.queue_free();await process_frame
 quit(0)
