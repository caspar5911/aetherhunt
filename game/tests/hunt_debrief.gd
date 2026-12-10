extends SceneTree
const Fixture := preload("res://tests/debrief_fixture.gd")
const Local := preload("res://network/local_progression_store.gd")
class FailingStore extends RefCounted:
 var inner: RefCounted
 var blocked := ""
 func _init(store: RefCounted) -> void:inner=store
 func transact(p: Dictionary,op: String,type: String,payload: Dictionary) -> Dictionary:
  if type==blocked:
   var original: String=inner.path
   inner.path=original+"/missing/profile.json"
   var result: Dictionary=inner.transact(p,op,type,payload)
   inner.path=original
   return result
  return inner.transact(p,op,type,payload)
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func frames(count: int=3) -> void:
 for i in count:await process_frame
func make_hunt(path: String,weapon: String="sword_and_shield",practice: bool=false) -> Node:
 var hunt: Node=load("res://client/main.tscn").instantiate()
 hunt.progress_path=path;hunt.weapon_id=weapon;hunt.training=practice;hunt.seed_value=7
 root.add_child(hunt)
 hunt.controller.set_physics_process(false)
 return hunt
func clean(path: String) -> void:
 for suffix in ["",".bak",".tmp"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 for weapon in ["sword_and_shield","aether_staff","crusher","marksman"]:
  var path := "/tmp/aether-debrief-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
  var hunt := make_hunt(path,weapon)
  check(Fixture.win(hunt),weapon+" actual simulation completes a victory")
  await frames()
  var debrief: Control=hunt.hud.debrief
  check(debrief.visible,weapon+" victory presents a real debrief")
  check(not hunt.touch.visible and not hunt.touch.is_processing_input(),"Results release and disable hidden touch controls")
  check(debrief.report.rewards==hunt.progression.profile.last_rewards,"Only actual saved rewards form cards")
  check(debrief.replay_button.disabled and debrief.upgrades_button.disabled,"Loot collection finishes before result actions enable")
  # Navigation is permitted through the existing Home even before the automatic loot flight.
  check(not hunt.progression.profile.hunts[hunt.progression.hunt].carved,"Fixture really has an unclaimed carve")
  hunt.return_to_upgrades()
  await frames(6)
  var loaded: Dictionary=Local.new(path).load_profile()
  check(loaded.ok and loaded.profile.hunts.values()[0].carved,"Early Home/upgrade departure commits once-per-hunt bonus")
  var town: Node=root.get_children().filter(func(n):return n.get_script()==load("res://client/town/town.gd"))[0]
  check(town.overlay!=null and town.overlay._home_page=="forge","Upgrade route arrives in town with the Forge open")
  var launcher: Node=town.overlay
  check(launcher.weapon_id==weapon,"Upgrade route preserves the selected weapon")
  check(launcher.focus_upgrades,"Upgrade route opens the actual upgrade destination")
  check(launcher.profile.inventory==loaded.profile.inventory,"Loaded bag equals durable victory plus carve")
  var before_damage: float=preload("res://simulation/progression_rules.gd").resolve(launcher.profile,weapon).chain[0].damage
  launcher.upgrade("weapon")
  var stronger: Dictionary=preload("res://simulation/progression_rules.gd").resolve(launcher.profile,weapon)
  check(float(stronger.chain[0].damage)>before_damage,"Actual upgrade action crafts/equips a stronger "+weapon)
  check(Local.new(path).load_profile().profile.equipped==launcher.profile.equipped,"Crafted equipment persists before another hunt")
  town.queue_free();await frames();clean(path)
 # Failed finish and failed carve must remain visible and block departure until real IO recovers.
 for operation in ["finish","carve"]:
  var path := "/tmp/aether-debrief-save-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
  var hunt := make_hunt(path)
  var store := FailingStore.new(hunt.progression.store)
  hunt.progression.store=store;store.blocked=operation
  check(Fixture.win(hunt),"Real victory while "+operation+" write fails")
  hunt._save_retry_at=9223372036854775807
  if operation=="carve":hunt.progression.carve()
  hunt._process(0);hunt.hud._process(0);await frames()
  var debrief: Control=hunt.hud.debrief
  check(debrief.report.saving and debrief.replay_button.disabled and debrief.upgrades_button.disabled,"Failed "+operation+" truthfully shows pending and disables result actions")
  check(debrief.save_label.text.contains("Saving"),"Pending save is readable")
  hunt.return_to_upgrades()
  check(not hunt.is_queued_for_deletion(),"Failed "+operation+" retains current hunt on attempted departure")
  store.blocked=""
  check(hunt.progression.retry(),"Same queued "+operation+" transaction retries")
  hunt.loot._process(2.0)
  await create_timer(.45).timeout
  hunt._process(0);hunt.hud._process(0);await frames()
  check(not debrief.report.saving and not debrief.report.collecting,"Recovered save/collection updates the existing report")
  check(not debrief.replay_button.disabled and not debrief.upgrades_button.disabled,"Actions unlock after durable reward settlement")
  check(debrief.report.rewards==hunt.progression.profile.last_rewards,"Carve amount appears in the saved reward cards")
  check(root.gui_get_focus_owner()==debrief.upgrades_button,"Ready result owns initial upgrade focus")
  # Real mouse input activates a real Button (old drawn end screen had no mouse handler).
  var old_hunt: String=hunt.progression.hunt
  var button: Button=debrief.replay_button
  var at := button.get_global_rect().get_center()
  for pressed in [true,false]:
   if operation=="finish":
    var event := InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;event.position=at
    root.push_input(event,true)
   else:
    var event := InputEventScreenTouch.new();event.index=0;event.pressed=pressed;event.position=at
    root.push_input(event,true)
  await frames(6)
  var hunts: Array=root.get_children().filter(func(n):return n.get_script()==load("res://client/main.gd"))
  check(hunts.size()==1 and hunts[0].progression.hunt!=old_hunt,operation+" mouse/touch replay creates exactly one fresh hunt")
  for node in hunts:node.queue_free()
  await frames();clean(path)
 # Practice must never report a previous real hunt's saved rewards.
 var path := "/tmp/aether-debrief-practice-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
 var real := make_hunt(path)
 Fixture.win(real);real._prepare_departure();real.queue_free();await frames()
 var practice := make_hunt(path,"marksman",true)
 Fixture.win(practice);await frames()
 check(practice.hud.debrief.report.practice and practice.hud.debrief.report.rewards.is_empty(),"Practice has no stale prior-hunt rewards")
 check(practice.hud.debrief.reward_grid.get_child_count()==0,"Practice renders no phantom loot cards")
 check(not practice.hud.debrief.replay_button.disabled,"Practice can replay without waiting for nonexistent loot")
 practice.queue_free();await frames();clean(path)
 # A real third-faint result uses keyboard-focused retry, not just a synthetic report dictionary.
 path="/tmp/aether-debrief-loss-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
 var loss := make_hunt(path)
 var sim: RefCounted=loss.controller.sim
 sim.monster.paused=true
 sim.faints=sim.faints_allowed-1
 loss.hunter.combat.receive_hit({damage=10000,knockback=0,name=&"test"},Vector2.ZERO,sim.tick)
 sim.tick=loss.hunter.combat.downed_until-1
 for event in sim.step({}):loss._on_sim_event(event)
 loss._process(0);loss.hud._process(0);await frames()
 check(sim.result==&"failed" and loss.hud.debrief.visible,"Actual final faint opens failed-hunt report")
 check(root.gui_get_focus_owner()==loss.hud.debrief.replay_button,"Actual loss focuses Try again")
 var original_hunt: String=loss.progression.hunt
 for pressed in [true,false]:
  var event := InputEventKey.new();event.keycode=KEY_ENTER;event.physical_keycode=KEY_ENTER;event.pressed=pressed
  root.push_input(event,true)
 await frames(6)
 var retries: Array=root.get_children().filter(func(n):return n.get_script()==load("res://client/main.gd"))
 check(retries.size()==1 and retries[0].progression.hunt!=original_hunt,"Keyboard retry starts exactly one hunt after an actual loss")
 for node in retries:node.queue_free()
 await frames();clean(path)
 print("Hunt debrief: ",failed," failed")
 quit(1 if failed else 0)
