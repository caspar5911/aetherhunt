extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func frames(n: int=4) -> void:
 for i in n:await process_frame
func run() -> void:
 for dimensions in [Vector2i(1280,720),Vector2i(1706,720),Vector2i(1280,960)]:
  var viewport := SubViewport.new();viewport.size=dimensions;root.add_child(viewport)
  var screen := Rect2(Vector2.ZERO,Vector2(dimensions))
  var debrief: Control=preload("res://client/ui/hunt_debrief.gd").new();viewport.add_child(debrief)
  var rewards := {"rampage":1,"mossguard":1,"bristleback_common":20,"bristleback_part":3,"bristleback_rare":1,"moss_golem_rare":2,"gloomling_common":6,"emberwing_part":5,"sporeling_common":12}
  for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
   for kind in ["common","part","rare"]:rewards[species+"_"+kind]=4
  var report := {outcome="won",practice=false,species="sporeling",monster_name="Alpha Fungal Tyrant",ground_name="Emerald Forest",ticks=23400,parts=["crown","stalk"],faints=1,rewards=rewards,saving=false,collecting=false,next_text="Next upgrade / Sporeling Common 2/4 / Sporeling Part 1/2"}
  debrief.present(report);await frames()
  check(screen.encloses(debrief.panel.get_global_rect()),"Panel remains within "+str(dimensions))
  for node in debrief.find_children("*","Control",true,false):
   if not node.is_visible_in_tree() or debrief.reward_scroll.is_ancestor_of(node):continue
   check(screen.encloses(node.get_global_rect()),str(node.name)+" remains within "+str(dimensions))
  for card in debrief.reward_grid.get_children():
   for label in card.find_children("*","Label",true,false):
    if label.text.begins_with("x"):check(label.get_line_count()==1,"Reward counts stay on one readable line")
  check(debrief.reward_scroll.get_v_scroll_bar().max_value>debrief.reward_scroll.size.y,"Long loot list actually scrolls")
  check(viewport.gui_get_focus_owner()==debrief.upgrades_button,"Upgrade action has initial focus")
  check(debrief.upgrades_button.get_theme_color("font_focus_color")==Color("2a1a05"),"Focused primary action retains readable dark-on-gold text")
  for i in 5:
   var event := InputEventAction.new();event.action=&"ui_focus_next";event.pressed=true;viewport.push_input(event,true)
   await frames(1)
   check(debrief.is_ancestor_of(viewport.gui_get_focus_owner()),"Tab/controller focus stays inside report")
  report.saving=true;debrief.present(report);await frames()
  check(viewport.gui_get_focus_owner()==debrief,"Pending save holds focus away from background controls")
  report.saving=false;report.outcome="lost";report.rewards={}
  debrief.present(report);await frames()
  check(debrief.replay_button.text=="Try again" and not debrief.replay_button.disabled,"Loss has a usable retry action")
  check(debrief.empty_label.visible and debrief.reward_grid.get_child_count()==0,"Loss does not retain stale win cards")
  check(viewport.gui_get_focus_owner()==debrief.replay_button,"Loss focuses retry after pending-save recovery")
  viewport.queue_free();await frames()
 print("Debrief layout/focus: ",failed," failed")
 quit(1 if failed else 0)
