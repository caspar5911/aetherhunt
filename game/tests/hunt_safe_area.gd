extends SceneTree
const Safe := preload("res://client/ui/safe_area.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func touch(ui: Control,index: int,position: Vector2,pressed: bool,canceled: bool=false) -> void:
 var event := InputEventScreenTouch.new();event.index=index;event.position=position;event.pressed=pressed;event.canceled=canceled;ui._input(event)
func run() -> void:
 var mapped := Safe.map_display_safe(Rect2(180,240,2400,1320),Rect2(100,200,2560,1440),Vector2(1280,720))
 check(mapped.is_equal_approx(Rect2(40,20,1200,660)),"physical window origin and2x scale map into logical safe viewport")
 check(Safe.map_display_safe(Rect2(0,0,4000,4000),Rect2(100,200,2560,1440),Vector2(1280,720)).is_equal_approx(Rect2(0,0,1280,720)),"outside-window area clips to full viewport")
 check(Safe.map_display_safe(Rect2(0,0,20,20),Rect2(100,200,2560,1440),Vector2(1280,720)).is_equal_approx(Rect2(0,0,1280,720)),"nonintersecting/invalid OS report falls back safely")
 check(Safe.map_display_safe(Rect2(10,20,50,50),Rect2(0,0,0,0),Vector2(1280,720)).is_equal_approx(Rect2(0,0,1280,720)),"zero window size cannot divide by zero")
 var controls: Node=root.get_node("Controls")
 var canvas := CanvasLayer.new();root.add_child(canvas)
 var ui: Control=load("res://client/ui/touch_controls.gd").new();canvas.add_child(ui)
 await process_frame;await process_frame
 ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT);ui.position=Vector2(160,40);ui.size=Vector2(1000,620)
 controls.release_all()
 var attack: Vector2=ui.get_global_transform_with_canvas()*ui._button_rect(0)[0]
 touch(ui,1,attack,true)
 check(controls.is_held(&"attack"),"viewport touch hits translated local attack button")
 touch(ui,1,attack,false)
 check(not controls.is_held(&"attack"),"translated release clears attack ownership")
 touch(ui,2,Vector2(20,400),true)
 check(ui._stick_finger<0,"new finger in excluded cutout strip cannot create joystick")
 touch(ui,2,Vector2(20,400),false)
 controls.release_all();ui.scale=Vector2(.8,.8)
 attack=ui.get_global_transform_with_canvas()*ui._button_rect(0)[0]
 touch(ui,6,attack,true);check(controls.is_held(&"attack"),"canvas scale is inverted as well as inset translation")
 touch(ui,6,attack,false)
 controls.release_all();canvas.queue_free();await process_frame
 var clipped := Safe.map_display_safe(Rect2(-200,-100,1200,800),Rect2(0,0,1920,1080),Vector2(1280,720))
 check(clipped.is_equal_approx(Rect2(0,0,1000.0*2/3,700.0*2/3)),"partially clipped OS area maps its actual intersection")
 check(Safe.map_display_safe(Rect2(NAN,0,100,100),Rect2(0,0,1920,1080),Vector2(1280,720)).is_equal_approx(Rect2(0,0,1280,720)),"nonfinite OS report falls back")
 var main: Node=load("res://client/main.tscn").instantiate();main.training=true;root.add_child(main);main.set_process(false);main.controller.set_physics_process(false)
 main._safe_poll=INF
 var safe := Rect2(160,40,1000,620);main._apply_safe_rect(safe)
 await process_frame;await process_frame
 for name in ["TouchControls","HUD","MonsterPointer","PlayerSettingsPanel"]:
  var control: Control=main.get_node("UI/"+name)
  check(control.get_global_rect().is_equal_approx(safe),name+" shares exact usable viewport rect")
 check(safe.encloses(main.get_node("UI/HomeButton").get_global_rect()) and safe.encloses(main.get_node("UI/PlayerSettingsButton").get_global_rect()),"navigation remains within usable viewport with original node paths")
 check(is_equal_approx(main.camera.hud_top_clearance,220),"coach head clearance includes viewport top inset")
 var button: Vector2=main.touch.get_global_transform_with_canvas()*main.touch._button_rect(1)[0]
 touch(main.touch,3,button,true)
 var event := InputEventScreenDrag.new();event.index=3;event.position=button+Vector2(80,-30);main.touch._input(event)
 check(main.touch._aim_finger==3 and not controls.aiming.is_empty() and controls.aiming.dir.x>0,"translated skill drag aims in correct local direction")
 var cancel: Vector2=main.touch.get_global_transform_with_canvas()*main.touch._cancel_rect()[0]
 event.position=cancel;main.touch._input(event)
 check(controls.aiming.cancel,"translated cancel target is recognized")
 touch(main.touch,3,cancel,false)
 check(controls.aiming.is_empty() and main.hunter.combat.cleave_cd.ready(),"translated cancel spends no cooldown")
 button=main.touch.get_global_transform_with_canvas()*main.touch._button_rect(0)[0]
 touch(main.touch,4,button,true);main.hunter.combat.queued=&"skill_1"
 check(controls.is_held(&"attack"),"actual inset hunt attack is held")
 main._apply_safe_rect(Rect2(20,10,1240,690))
 check(not controls.is_held(&"attack") and main.hunter.combat.queued==&"" and main.touch._button_fingers.is_empty(),"geometry change discards held and queued actions")
 touch(main.touch,4,button,false)
 check(not controls.is_held(&"attack"),"late old finger-up cannot revive discarded input")
 var settings: Control=main.get_node("UI/PlayerSettingsPanel");settings.open_panel();await process_frame;await process_frame
 check(paused and main._safe_rect.encloses(settings.close_button.get_global_rect()),"settings opens with focused controls inside usable screen")
 settings.close_panel();check(not paused,"settings close retains pause behavior")
 main.coach.done=true;main._update_safe_clearance()
 check(is_equal_approx(main.camera.hud_top_clearance,102),"returning head clearance includes updated top inset")
 var pointer: Control=main.get_node("UI/MonsterPointer")
 var label_rect: Rect2=pointer.location_rect("Ancient Hollow")
 check(Rect2(Vector2.ZERO,pointer.size).encloses(label_rect),"location caption stays inside usable control bounds")
 for i in main.touch.BUTTONS.size():
  if not main.touch.action_visible(main.touch.BUTTONS[i][0]):continue
  var r: Array=main.touch._button_rect(i)
  var closest := (r[0] as Vector2).clamp(label_rect.position,label_rect.end)
  check(closest.distance_to(r[0])>float(r[1]),"location caption does not cover touch button")
 main._apply_safe_rect(Rect2(160,40,1000,620))
 var track: Dictionary=pointer.tracking_layout(Vector2(pointer.size.x*.5,-200),false,"Bristleback 80 m")
 check(not track.is_empty(),"behind-camera target has a visible tracking caption")
 for i in main.touch.BUTTONS.size():
  if not main.touch.action_visible(main.touch.BUTTONS[i][0]):continue
  var r: Array=main.touch._button_rect(i);var rect: Rect2=track.text_rect
  var closest: Vector2=(r[0] as Vector2).clamp(rect.position,rect.end)
  check(closest.distance_to(r[0])>float(r[1]),"behind-camera caption clears actual button "+String(main.touch.BUTTONS[i][0]))
 main.queue_free();await process_frame
 print("Hunt safe area: ",failed," failed")
 quit(1 if failed else 0)
