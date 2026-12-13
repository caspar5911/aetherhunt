extends SceneTree
var suffix := ""
var capture_size := Vector2i(1280,720)
const Rules := preload("res://simulation/progression_rules.gd")
func _initialize() -> void:run.call_deferred()
func frames() -> void:
 for i in 6:await process_frame
func shot(label: String) -> void:
 if root.size!=capture_size:root.size=capture_size
 await frames();await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/gear-integrated-"+label+suffix+".png")
 var screenshot := root.get_texture().get_image()
 if screenshot.get_size()!=capture_size:push_error("Integrated capture resized");quit(1);return
 if screenshot.save_png(path)!=OK:push_error("Integrated capture save failed");quit(1);return
 print("Saved ",path)
func fixture(role: String,crafted: bool) -> Dictionary:
 var profile := Rules.fresh("gear-capture");profile.wins=5;profile.rank=2
 if crafted:
  var gear := {weapon="emberwing_"+role+"_2",helm="moss_golem_helm",body="gloomling_body",boots="bogfrog_boots"}
  for slot in gear:
   var id: String="gear-capture:"+slot;profile.items[id]={owner="gear-capture",recipe=gear[slot],card=""};profile.equipped[slot]=id
 return profile
func run() -> void:
 var size := Vector2i(1706,720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280,720)
 if size.x>1280:suffix="-wide"
 if "--compat" in OS.get_cmdline_user_args():suffix+="-compat"
 if "--head-craft" in OS.get_cmdline_user_args():suffix+="-head-craft"
 if "--vanguard-target" in OS.get_cmdline_user_args():suffix+="-vanguard-target"
 capture_size=size
 preload("res://tests/capture_setup.gd").prepare(root,size);root.content_scale_size=size;root.unresizable=true
 var only := ""
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--only="):only=arg.trim_prefix("--only=")
 if only!="":suffix+="-staff-target" if only=="aether_staff" else "-"+only
 for role in preload("res://client/hunter/motion_catalog.gd").DATA:
  if only!="" and role!=only:continue
  if "--vanguard-target" in OS.get_cmdline_user_args() and role!="sword_and_shield":continue
  var path := "/tmp/aether-gear-capture-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
  var store := preload("res://network/local_progression_store.gd").new(path)
  if store.save_profile(fixture(role,false))!=OK:push_error("invalid starter capture fixture");quit(1);return
  var menu: Node=load("res://client/launcher.tscn").instantiate();menu.profile_path=path;menu.weapon_id=role;root.add_child(menu);await frames()
  menu._showcase.hunter.set_process(false);await shot(role+"-starter-preparation")
  menu.profile=fixture(role,true);menu.refresh();await shot(role+"-crafted-preparation")
  menu.free();await frames()
  if store.save_profile(fixture(role,true))!=OK:push_error("invalid crafted capture fixture");quit(1);return
  var hunt: Node=load("res://client/main.tscn").instantiate();hunt.weapon_id=role;hunt.progress_path=path;hunt.world_id="emerald_forest";hunt.seed_value=7;root.add_child(hunt)
  hunt._debug.hide()
  hunt.controller.set_physics_process(false);hunt.hunter.set_physics_process(false);hunt.hunter.set_process(false);hunt.camera.set_process(false);hunt.camera.set_physics_process(false)
  hunt.hunter.global_position=hunt.monster_view.global_position+Vector3(0,0,5);hunt.camera._place(1)
  await shot(role+"-crafted-hunt");hunt.free();await frames()
 quit()
