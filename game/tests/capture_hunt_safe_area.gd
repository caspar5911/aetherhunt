extends "res://tests/capture_combat_framing.gd"
var before := false
func run() -> void:
 wide="--wide" in OS.get_cmdline_user_args();before="--before" in OS.get_cmdline_user_args()
 var dimensions := Vector2i(1706,720) if wide else Vector2i(1280,720)
 preload("res://tests/capture_setup.gd").prepare(root,dimensions)
 for index in 5:
  var main: Node=load("res://client/main.tscn").instantiate();main.world_id="emerald_forest";main.training=true;main.seed_value=7
  root.add_child(main)
  var camp: Vector2=main.world.area(main.world.camp_area).centre
  pose(main,camp+Vector2(5,4),camp)
  if index==3:pose(main,camp+Vector2(5,4),camp+Vector2(25,-20))
  if index==4:pose(main,camp+Vector2(5,4),camp+Vector2(5,84))
  var safe := Rect2(120,32,dimensions.x-200,664) if wide else Rect2(160,40,1000,620)
  if index==1:safe=Rect2(40,24,dimensions.x-220,664)
  if index==2:main.coach.show()
  if before:
   main._apply_safe_rect(Rect2(Vector2.ZERO,Vector2(dimensions)))
   var camera: Camera3D=load("/tmp/aether-safe-before-camera-hunt_camera.gd").new()
   camera.follow=main.hunter;camera.target=main.monster_view;camera.world=main.world;camera.hud_top_clearance=180 if index==2 else 92
   main.add_child(camera);camera.set_process(false);camera._place(1);camera.make_current()
   main.get_node("World").set_observer(main.hunter,camera)
   main.get_node("UI/MonsterPointer").hide()
   var old_pointer: Control=load("/tmp/aether-safe-before-ui-monster_pointer.gd").new()
   old_pointer.camera=camera;old_pointer.hunter=main.hunter;old_pointer.monster_view=main.monster_view;old_pointer.world=main.world;main.get_node("UI").add_child(old_pointer)
  else:main._apply_safe_rect(safe)
  var overlay := CanvasLayer.new();overlay.layer=200;main.add_child(overlay)
  for rect in [Rect2(0,0,dimensions.x,safe.position.y),Rect2(0,safe.position.y,safe.position.x,safe.size.y),Rect2(safe.end.x,safe.position.y,dimensions.x-safe.end.x,safe.size.y),Rect2(0,safe.end.y,dimensions.x,dimensions.y-safe.end.y)]:
   var mask := ColorRect.new();mask.color=Color("080c10");mask.position=rect.position;mask.size=rect.size;mask.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.add_child(mask)
  var label := Label.new();label.text="SIMULATED INSETS";label.position=Vector2(12,4);label.add_theme_font_size_override("font_size",14);overlay.add_child(label)
  await shot("safe-"+str(index)+("-before" if before else ""))
  if index>=3:print("SAFE_POINTER index=",index," behind=",main.get_viewport().get_camera_3d().is_position_behind(main.monster_view.global_position))
  main.queue_free();await process_frame
 quit(0)
