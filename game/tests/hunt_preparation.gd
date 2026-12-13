extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func frames() -> void:
 for i in 6:await process_frame
func make_menu(forge := false,bad := false,rich := false) -> Node:
 var menu: Node=load("res://client/launcher.tscn").instantiate()
 menu.profile_path="/tmp/aether-home-ui-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json";menu.focus_upgrades=forge
 if rich or bad:
  var profile := preload("res://simulation/progression_rules.gd").fresh("home-ui-fixture")
  if rich:profile.inventory={"bristleback_common":30,"bristleback_part":20,"bristleback_rare":10};menu.weapon_id="aether_staff"
  var path: String=menu.profile_path+(".bak" if bad else "")
  var store := preload("res://network/local_progression_store.gd").new(path)
  check(store.save_profile(profile)==OK,"test fixture writes valid isolated profile")
 if bad:
  var file := FileAccess.open(menu.profile_path,FileAccess.WRITE);file.store_string("{broken");file.close()
 root.add_child(menu);return menu
func run() -> void:
 var preferences: Node=root.get_node("PlayerPreferences")
 preferences.settings_path="/tmp/aether-home-ui-preferences-"+Crypto.new().generate_random_bytes(8).hex_encode()+".cfg"
 preferences.values=preload("res://client/settings/preferences_store.gd").DEFAULTS.duplicate();preferences.load_error=OK;preferences.last_error=OK
 var menu := make_menu();await frames()
 check(menu.has_method("select_home_page"),"home separates loadout target forge and quests")
 check(menu._showcase._viewport.own_world_3d,"showcase uses an independent render world")
 var before: Dictionary=menu.profile.duplicate(true)
 for id in menu.WEAPONS:
  menu.weapon_cards[id].pressed.emit();await frames()
  var actor: CharacterBody3D=menu._showcase.hunter
  check(menu._showcase.weapon_id==id and String(actor.combat.kit.id)==id,"showcase matches chosen kit: "+id)
  check(not actor.is_physics_processing() and actor.collision_layer==0 and actor.collision_mask==0 and not actor.is_in_group(&"hunters"),"preview cannot act as gameplay hunter")
  check(menu._showcase._stage.find_children("*","CharacterBody3D",true,false).size()==1,"kit changes keep only one live preview actor")
 check(menu.profile==before,"preview and starter selection do not mutate saved progression")
 menu.tier_id="elder";menu.refresh();check(menu.tier_id=="" and menu.tier_cards[""].button_pressed and menu._hunt_summary.text.contains("Standard"),"rollback below unlock gate updates visible hunt difficulty truthfully")
 var gold := preload("res://client/ui/theme_kit.gd").GOLD.srgb_to_linear().get_luminance()
 var text: Color=menu.hunt_button.get_theme_color("font_focus_color")
 var luminance := text.srgb_to_linear().get_luminance()
 check((maxf(gold,luminance)+.05)/(minf(gold,luminance)+.05)>=4.5,"focused primary action keeps readable contrast")
 menu._choose_monster("sporeling");check(menu.species_id=="bristleback" and menu.monster_cards.sporeling.disabled,"locked target stays locked")
 for entry in [[Vector2i(1280,720),Rect2(0,0,1280,720)],[Vector2i(1706,720),Rect2(96,24,1514,660)],[Vector2i(1280,720),Rect2(96,0,1136,680)],[Vector2i(800,450),Rect2(24,0,752,426)],[Vector2i(600,900),Rect2(20,30,560,840)]]:
  root.content_scale_size=entry[0];root.size=entry[0];await frames()
  menu._safe_poll=INF;menu._apply_home_bounds(entry[1]);await frames()
  for page in ["loadout","target","forge","quests"]:
   menu.select_home_page(page);await frames()
   check(menu._home_page==page and menu._page_scrolls[page].is_visible_in_tree(),"selected home page visible")
   check(entry[1].encloses(menu.hunt_button.get_global_rect()),"HUNT stays inside safe bounds: "+str(entry[0]))
   for node in menu.find_children("*","Control",true,false):
    if not node.is_visible_in_tree() or not menu._home_margin.is_ancestor_of(node):continue
    var scrolling := false
    for scroll in menu._page_scrolls.values():
     if scroll.is_ancestor_of(node):scrolling=true;break
    if scrolling:continue
    check(entry[1].grow(.1).encloses(node.get_global_rect()),"fixed home control stays inside safe bounds: "+String(node.name)+" "+str(entry[0]))
  menu._choose_weapon("crusher" if menu.weapon_id=="aether_staff" else "aether_staff");await frames()
  if not menu._preview_panel.visible:check(not menu._showcase.hunter.is_processing(),"hidden preview stays stopped after kit change")
  menu._nav_buttons.forge.grab_focus();menu.player_settings_panel.open_panel();await frames()
  check(menu.player_settings_panel.is_ancestor_of(root.gui_get_focus_owner()),"settings takes modal focus")
  for control in menu.player_settings_panel.find_children("*","Control",true,false):
   if not control.is_visible_in_tree():continue
   var parent: Node=control.get_parent();var scrolling := false
   while parent!=menu.player_settings_panel:
    if parent is ScrollContainer:scrolling=true;break
    parent=parent.get_parent()
   if not scrolling:check(entry[1].grow(.1).encloses(control.get_global_rect()),"settings frame stays inside home safe bounds")
  for reverse in [false,true]:
   for i in 8:
    var key := InputEventKey.new();key.keycode=KEY_TAB;key.physical_keycode=KEY_TAB;key.pressed=true;key.shift_pressed=reverse;root.push_input(key);await frames()
    check(menu.player_settings_panel.is_ancestor_of(root.gui_get_focus_owner()),"settings keyboard focus cannot escape modal")
    check(menu.player_settings_panel._scroll.get_global_rect().grow(1).encloses(root.gui_get_focus_owner().get_global_rect()),"focused settings control scrolls into visible viewport")
  for control in menu.player_settings_panel.find_children("*","Control",true,false):
   if not (control is BaseButton or control is HSlider) or not control.is_visible_in_tree():continue
   for direction in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
    control.grab_focus();await frames()
    var arrow := InputEventKey.new();arrow.keycode=direction;arrow.physical_keycode=direction;arrow.pressed=true;root.push_input(arrow);await frames()
    check(menu.player_settings_panel.is_ancestor_of(root.gui_get_focus_owner()),"directional focus remains inside Settings")
  menu.player_settings_panel.close_panel();check(root.gui_get_focus_owner()==menu._nav_buttons.forge,"settings restores home focus")
 menu.free();await frames()
 root.content_scale_size=Vector2i(1280,720);root.size=Vector2i(1280,720)
 var forge := make_menu(true);await frames();check(forge._home_page=="forge" and root.gui_get_focus_owner()!=null,"upgrade route opens Forge with reachable focus");forge.free();await frames()
 var bad := make_menu(false,true);await frames()
 check(bad.profile.is_empty() and not bad.status.text.is_empty(),"unreadable save remains preserved and visible")
 check(bad.hunt_button.disabled and bad.weapon_row.button.disabled and bad.armor_row.button.disabled,"unreadable save cannot present live hunt or upgrade actions")
 check(root.gui_get_focus_owner()==bad.recover_button,"unreadable save focuses available recovery")
 bad.recover_button.pressed.emit();await frames()
 check(not bad.profile.is_empty() and not bad.hunt_button.disabled and FileAccess.get_file_as_string(bad.profile_path+".corrupt")=="{broken","recovery restores valid profile while preserving damaged primary")
 check(root.gui_get_focus_owner()==bad.hunt_button,"successful recovery returns focus to HUNT")
 bad.free();await frames()
 var rich := make_menu(true,false,true);await frames()
 check(rich._home_page=="forge" and root.gui_get_focus_owner()==rich.weapon_row.button,"upgrade-ready route focuses visible Forge action")
 var actor: Node=rich._showcase.hunter
 var plan := preload("res://client/ui/upgrade_plan.gd")
 var weapon_level := plan.weapon_level(rich.profile,rich.weapon_id);var armor_level := plan.armor_level(rich.profile)
 rich.weapon_row.button.pressed.emit();await frames();rich.armor_row.button.pressed.emit();await frames()
 check(plan.weapon_level(rich.profile,rich.weapon_id)==weapon_level+1 and plan.armor_level(rich.profile)==armor_level+1,"actual Forge button signals craft and equip both upgrades")
 check(actor._gear_view._identity==preload("res://simulation/progression_rules.gd").resolve(rich.profile,rich.weapon_id).gear,"real Forge actions refresh appearance on existing preview actor")
 check(rich.store.load_profile().profile==rich.profile,"UI upgrades persist exact current profile")
 check(rich._showcase.hunter==actor and rich.weapon_id=="aether_staff","stat refresh preserves selected model instance and kit")
 rich.profile.inventory["bristleback_card"]=1;check(rich.store.save_profile(rich.profile)==OK,"fixture saves a dropped card")
 rich.profile=rich.store.load_profile().profile;rich.refresh();await frames()
 var socket: Button=rich.card_box.find_child("Socket_weapon_bristleback_card",true,false)
 check(socket!=null and socket.is_visible_in_tree(),"an owned weapon card offers a Socket button on the equipped weapon")
 check(rich.card_box.find_child("Socket_helm_bristleback_card",true,false)==null,"a weapon card is not offered for armor")
 if socket!=null:
  socket.pressed.emit();await frames()
  var held: String=rich.profile.items[rich.profile.equipped.weapon].card
  check(held=="bristleback_card" and int(rich.profile.inventory.bristleback_card)==0,"pressing Socket puts the card in the weapon")
  var saved: Dictionary=rich.store.load_profile().profile
  check(saved==rich.profile,"the socketed card is saved")
  check(rich.card_box.find_child("Socket_weapon_bristleback_card",true,false)==null,"a full socket offers no more cards")
  var tile:Node=rich.album_grid.get_node_or_null("Album_bristleback_card")
  check(tile!=null and tile.find_children("*","Label",true,false).any(func(l):return l.text=="Bristleback Card"),"the album shows the socketed card as found")
  var unknown:Node=rich.album_grid.get_node_or_null("Album_moss_golem_card")
  check(unknown!=null and unknown.find_children("*","Label",true,false).any(func(l):return l.text=="???"),"an unfound card stays hidden in the album")
 rich.profile.active="ui-existing-hunt";rich.refresh();var prior: Dictionary=rich.profile.duplicate(true)
 rich.hunt_button.pressed.emit();check(rich.profile==prior and rich.abandon_button.visible and rich.status.text.contains("unfinished"),"unfinished hunt refuses a second session without changing profile")
 rich.free();await frames()
 print("Hunt preparation: ",failed," failed");quit(1 if failed else 0)
