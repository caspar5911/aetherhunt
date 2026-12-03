extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func frames() -> void:
 for i in 5:await process_frame
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 for safe in [Rect2(160,40,1000,620),Rect2(40,24,1060,664),Rect2(96,0,1184,680)]:
  var main: Node=load("res://client/main.tscn").instantiate();main.training=true;root.add_child(main);main.set_process(false);main.controller.set_physics_process(false);main._safe_poll=INF;main._apply_safe_rect(safe)
  var settings: Control=main.get_node("UI/PlayerSettingsPanel");settings.open_panel();await frames()
  for node in settings.find_children("*","Control",true,false):
   if node.is_visible_in_tree():check(safe.encloses(node.get_global_rect()),"Settings control inside usable area: "+String(node.name)+" "+str(safe))
  settings.close_panel()
  var rewards := {}
  for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
   for kind in ["common","part","rare"]:rewards[species+"_"+kind]=4
  var report := {outcome="won",practice=false,species="sporeling",monster_name="Alpha Fungal Tyrant",ground_name="Emerald Forest",ticks=23400,parts=["crown","stalk"],faints=1,rewards=rewards,saving=false,collecting=false,next_text="Next upgrade / Sporeling Common 2/4 / Sporeling Part 1/2"}
  var debrief: Control=main.hud.debrief;debrief.present(report);await frames()
  for node in debrief.find_children("*","Control",true,false):
   if not node.is_visible_in_tree() or debrief.reward_scroll.is_ancestor_of(node):continue
   check(safe.encloses(node.get_global_rect()),"Debrief control inside usable area: "+String(node.name)+" "+str(safe))
  check(debrief.reward_scroll.get_v_scroll_bar().max_value>debrief.reward_scroll.size.y,"long loot list still scrolls inside inset report")
  check(debrief.is_ancestor_of(root.gui_get_focus_owner()),"report focus remains inside usable modal")
  main.queue_free();await frames()
 print("Safe-area modal layout: ",failed," failed")
 quit(1 if failed else 0)
