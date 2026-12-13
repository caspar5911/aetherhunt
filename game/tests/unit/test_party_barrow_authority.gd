extends "res://tests/test_case.gd"
## The party Thornveil Barrow through the authority: the real DungeonSim on the barrow world, a level-3 gate at join,
## barrow snapshots that validate (no respawns, the Warden as spawn 100, a won ending) and saved party rewards.
const Session:=preload("res://network/authority_session.gd")
const Protocol:=preload("res://network/protocol.gd")
const Rules:=preload("res://simulation/progression_rules.gd")
const Dungeon:=preload("res://content/dungeon_content.gd")

class MemoryStore extends RefCounted:
	var profiles:={}
	func load_owner(owner:String)->Dictionary:
		return {"ok":true,"profile":profiles.get(owner,Rules.fresh(owner)).duplicate(true)}
	func transact(p:Dictionary,op:String,type:String,payload:Dictionary)->Dictionary:
		var r:Dictionary=Rules.apply(p,op,type,payload)
		if r.ok:profiles[p.owner]=r.profile.duplicate(true)
		return r

func store_with(levels:Dictionary)->MemoryStore:
	var store:=MemoryStore.new()
	for owner in levels:
		var p:=Rules.fresh(owner)
		p.adventure.xp=int(levels[owner])
		store.profiles[owner]=p
	return store

func barrow(store:RefCounted=null,size:int=2)->RefCounted:
	var config:={mode="field",world_id="thornveil_barrow",party_size=size,hunt_id="party-barrow-1"}
	if store!=null:config.progression_store=store
	return Session.new(config)

func valid(session:RefCounted)->bool:
	return Protocol.valid_snapshot(JSON.parse_string(JSON.stringify(session.snapshot())))

func test_a_barrow_session_runs_the_real_dungeon()->void:
	var session:=barrow()
	check(session.configured,"the barrow world configures a party session")
	if not session.configured:return
	check(session.sim.get("boss_awake")!=null,"the authority runs DungeonSim")
	check_eq(session.sim.creatures.size(),Dungeon.SPAWNS.size(),"nine Barrow monsters and a dormant Warden")
	check(session.join("a").ok and session.join("b").ok,"two members join")
	session.set_ready(1,true);session.set_ready(2,true)
	var state:Dictionary=session.snapshot()
	check_eq(state.world_id,"thornveil_barrow","the snapshot names the barrow")
	check(valid(session),"a barrow snapshot validates")
	check(not Session.new({mode="field",world_id="moonlit_ruins",party_size=2}).configured,"unknown worlds are still refused")

func test_the_warden_wakes_after_nine_kills_and_a_win_validates()->void:
	var session:=barrow()
	session.join("a");session.join("b")
	session.set_ready(1,true);session.set_ready(2,true)
	for id in session.sim.creatures.keys():
		var foe:RefCounted=session.sim.creatures[id]
		foe.hp=0.0;foe.state=&"dead";session.sim.defeated[id]=true # (as FieldSim records a defeat that never respawns)
	session.sim.dead_until.clear()
	session.step()
	check(session.sim.boss_awake,"clearing the chambers wakes the Warden")
	check(valid(session),"dead Barrow monsters without respawn deadlines validate, Warden included")
	var bad:Dictionary=JSON.parse_string(JSON.stringify(session.snapshot()))
	for c in bad.creatures:
		if int(c.spawn)==Dungeon.BOSS_SPAWN:c.monster.id="bristleback"
	check(not Protocol.valid_snapshot(bad),"the Warden's species cannot be rebound")
	var warden:RefCounted=session.sim.boss()
	warden.hp=0.0;warden.state=&"dead"
	for tick in 3:session.step()
	check_eq(String(session.sim.result),"won","the Warden's defeat wins the barrow")
	check(valid(session),"a won barrow snapshot validates")
	var forest:Dictionary=JSON.parse_string(JSON.stringify(session.snapshot()))
	forest.world_id="emerald_forest"
	check(not Protocol.valid_snapshot(forest),"a forest snapshot cannot carry barrow creatures or a win")

func test_join_enforces_the_level_gate_with_saved_profiles()->void:
	var store:=store_with({"veteran":300,"novice":200})
	var session:=barrow(store)
	var low:Dictionary=session.join("novice")
	check(not low.ok and low.get("reason")=="level_gate","a level-2 adventurer is refused before taking a slot")
	check(session.members.is_empty(),"the refused member holds no slot")
	var ok:Dictionary=session.join("veteran")
	check(ok.ok,"a level-3 adventurer enters")
	if ok.ok:
		var hunt:Dictionary=session.members[ok.actor_id].progression.profile.hunts.get("party-barrow-1",{})
		check_eq(hunt.get("tier",""),"dungeon","the party visit is saved as a dungeon")

func test_the_party_client_builds_the_barrow_from_the_snapshot()->void:
	var session:=barrow()
	session.join("a");session.join("b")
	session.set_ready(1,true);session.set_ready(2,true)
	session.step()
	var State:=preload("res://client/party/party_state.gd")
	var state:RefCounted=State.new()
	var wire:Dictionary=JSON.parse_string(JSON.stringify(session.snapshot()))
	check(state.apply_snapshot(wire,1),"the party client accepts a barrow snapshot")
	check_eq(state.world_id,&"thornveil_barrow","the client builds the barrow world")
	check_eq(state.world.id,Dungeon.WORLD,"the barrow walls come from content")
	check(String(state.creatures[1].data.name).begins_with("Barrow "),"creatures use the Barrow tier")
	var forged:Dictionary=wire.duplicate(true)
	forged.world_id="moonlit_ruins";forged.tick=int(forged.tick)+1
	check(not state.apply_snapshot(forged,1),"an unknown world is refused")
