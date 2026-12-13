extends SceneTree
const Gear := preload("res://simulation/gear_identity.gd")
const Content := preload("res://content/progression_content.gd")
class FixtureStore extends RefCounted:
 var profiles := {}
 func load_owner(owner: String) -> Dictionary:return {ok=true,profile=profiles[owner].duplicate(true)}
 func transact(profile: Dictionary,op: String,type: String,payload: Dictionary) -> Dictionary:
  var result := preload("res://simulation/progression_rules.gd").apply(profile,op,type,payload)
  if result.ok:profiles[profile.owner]=result.profile.duplicate(true)
  return result
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:
 var recipes := Content.recipes()
 var profile := {equipped={weapon="a",helm="b",body="c",boots="d"},items={a={recipe="bristleback_aether_staff_2",cosmetics="forged"},b={recipe="moss_golem_helm"},c={recipe="bogfrog_body"},d={recipe="emberwing_boots"}}}
 var before := profile.duplicate(true);var library := recipes.duplicate(true)
 var expected := {weapon="bristleback_aether_staff_2",helm="moss_golem_helm",body="bogfrog_body",boots="emberwing_boots"}
 var result := Gear.from_profile(profile,"aether_staff",recipes)
 check(result==expected and Gear.valid(result,"aether_staff",recipes),"equipped owned recipes determine exact visible slots")
 check(Gear.from_profile(profile,"marksman",recipes).weapon=="","foreign-kit weapon never supplies appearance")
 check(not Gear.valid(expected,"marksman",recipes),"wire descriptor rejects wrong-kit weapon")
 check(profile==before and recipes==library,"descriptor never mutates profile or recipes")
 result.helm="";check(profile==before,"returned descriptor is independent")
 for bad in [null,[],42,{}, {weapon="",helm="",body="",boots="",extra=""},{weapon="",helm="not-a-recipe",body="",boots=""},{weapon="",helm=3,body="",boots=""},{weapon="",helm="bogfrog_body",body="",boots=""}]:check(not Gear.valid(bad,"aether_staff",recipes),"invalid descriptor rejected")
 for malformed in [{},{equipped=42,items={}},{equipped={},items=[]},{equipped={helm="absent"},items={}},{equipped={helm="x"},items={x={recipe="not-a-recipe"}}},{equipped={helm="x"},items={x=12}}]:
  check(Gear.from_profile(malformed,"aether_staff",recipes)==Gear.empty(),"malformed ownership never produces gear")
 check(Gear.valid(Gear.empty(),"aether_staff",recipes),"starter descriptor is valid")
 var rules := preload("res://simulation/progression_rules.gd")
 var owned := rules.fresh("gear-fixture")
 for slot in expected:
  var id: String="gear-fixture:"+slot;owned.items[id]={owner="gear-fixture",recipe=expected[slot],card=""};owned.equipped[slot]=id
 check(rules.valid(owned),"owned-item fixture obeys progression schema")
 var resolved := rules.resolve(owned,"aether_staff")
 check(resolved.get("gear",{})==expected,"resolved kit exposes equipped identity")
 var starter := preload("res://content/content_registry.gd").weapon("aether_staff")
 check(resolved.hunter_hp==starter.hunter_hp+36 and is_equal_approx(resolved.chain[0].damage,starter.chain[0].damage*1.3),"appearance metadata preserves equipped stats")
 var session := preload("res://network/authority_session.gd").new({kit=resolved,seed=7})
 var joined: Dictionary=session.join("gear-fixture")
 check(joined.ok,"trusted kit admits authority member")
 # Validate the actual JSON wire shape, including StringName simulation keys.
 var state: Dictionary=JSON.parse_string(JSON.stringify(session.snapshot()))
 var protocol := preload("res://network/protocol.gd")
 check(state.hunters[0].get("gear",{})==expected and protocol.valid_snapshot(state),"authority snapshot carries validated equipped identity")
 for malformed in [{},{weapon="unknown",helm="",body="",boots=""},{weapon="bristleback_marksman",helm="",body="",boots=""},{weapon="",helm=42,body="",boots=""}]:
  var bad := state.duplicate(true);bad.hunters[0].gear=malformed
  check(not protocol.valid_snapshot(bad),"malformed or foreign wire gear rejected")
 var injected := {seq=1,move=[0,0],aim=[0,0],action="",guard=false,attack_held=false,gear=expected}
 check(not protocol.valid_command(injected),"client command cannot choose appearance")
 var bad_kit := resolved.duplicate(true);bad_kit.gear={weapon="forged"}
 check(not preload("res://network/authority_session.gd").new({kit=bad_kit}).configured,"invalid trusted operator gear cannot create malformed authority")
 var store := FixtureStore.new();var actors := {};var kits := ["aether_staff","sword_and_shield","crusher","marksman"]
 var party := preload("res://network/authority_session.gd").new({progression_store=store,hunt_id="gear-party"})
 for i in 4:
  var owner := "gear-party-"+str(i);var p := rules.fresh(owner);var species: String=Content.SPECIES[i]
  var identity := {weapon=species+"_"+kits[i],helm=species+"_helm",body=species+"_body",boots=species+"_boots"}
  for slot in identity:
   var item: String=owner+":"+slot;p.items[item]={owner=owner,recipe=identity[slot],card=""};p.equipped[slot]=item
  check(rules.valid(p),"distinct party profile fixture is valid");store.profiles[owner]=p
  var admitted: Dictionary=party.join(owner,kits[i]);check(admitted.ok,"authority admits distinct owned profile")
  if admitted.ok:actors[int(admitted.actor_id)]=identity
 var wire: Dictionary=JSON.parse_string(JSON.stringify(party.snapshot()))
 check(wire.hunters.size()==4 and protocol.valid_snapshot(wire),"four-profile snapshot passes actual wire schema")
 for h in wire.hunters:check(h.gear==actors[int(h.id)],"each actor receives its own admitted profile identity")
 print("Gear identity: ",failed," failed");quit(1 if failed else 0)
