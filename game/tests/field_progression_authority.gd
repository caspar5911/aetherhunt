extends SceneTree
const Store:=preload("res://network/trusted_progression_store.gd")
const Progress:=preload("res://network/hunt_progression.gd")
const Rules:=preload("res://simulation/progression_rules.gd")
const Field:=preload("res://simulation/field_sim.gd")
const Registry:=preload("res://content/content_registry.gd")
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:
	var store:=Store.new()
	if OS.get_cmdline_user_args().has("--party"):
		party_run(store)
		quit(0 if failed==0 else 1)
		return
	var loaded:Dictionary=store.load_owner("fixture-field")
	check(loaded.ok,"trusted field profile loads")
	if not loaded.ok:quit(1);return
	var adapter:=Progress.new(store,loaded.profile)
	if OS.get_cmdline_user_args().has("--verify"):
		check(adapter.profile.adventure.xp==100 and adapter.profile.wins==0,"trusted restart keeps fieldXP separate from bosses")
		check(adapter.profile.adventure.jobs.get("sword_and_shield","")=="guardian","trusted restart keeps specialization")
		check(adapter.profile.active=="","field scope is closed")
	elif OS.get_cmdline_user_args().has("--interrupt"):
		check(adapter.begin("field-interrupted","bristleback","sword_and_shield",false,"field"),"interrupted field begins")
	else:
		check(adapter.begin("field-proof","bristleback","sword_and_shield",false,"field"),"authority begins a field scope")
		var sim:=Field.new(Rules.resolve(adapter.profile,"sword_and_shield"),preload("res://content/worlds.gd").make(&"emerald_forest"),7)
		for foe in sim.creatures.values():foe.paused=true
		var last:Dictionary={}
		for id in [1,2,3,4,5]:
			var target:RefCounted=sim.creatures[id]
			for tick in 900:
				for event in sim.step({1:{pos=target.pos+Vector2(0,2),facing=Vector2.UP,attack_held=true}}):
					adapter.observe(event,sim.tick)
					if event.type==&"field_kill":last=event
				if target.state==&"dead":break
			check(target.state==&"dead","actual field combat proves defeat")
		var deadline:=Time.get_ticks_msec()+5000
		while not adapter.pending.is_empty() and Time.get_ticks_msec()<deadline:
			adapter.retry()
			OS.delay_msec(10)
		check(adapter.profile.adventure.xp==100 and adapter.pending.is_empty(),"five actual defeats commit100XP after a lost ACK")
		if not last.is_empty():adapter.observe(last,sim.tick)
		check(adapter.profile.adventure.xp==100,"duplicate defeat receipt never grants twice")
		adapter.abandon(sim.tick)
		check(adapter.error=="" and adapter.profile.active=="","trusted field closes")
		var result:Dictionary=store.transact(adapter.profile,"fixture-field-specialize","specialize",{weapon="sword_and_shield",id="guardian"})
		check(result.ok,"trusted authority validates and commits specialization")
	print("Trusted field progression: %d failed" % failed)
	quit(0 if failed==0 else 1)

func party_run(store:RefCounted)->void:
	var session:=preload("res://network/authority_session.gd").new({mode="field",party_size=2,world_id="emerald_forest",progression_store=store,hunt_id="party-field-proof"})
	check(session.configured,"trusted party field configures")
	check(session.join("fixture-party-a","sword_and_shield").ok,"first trusted owner admitted")
	check(session.join("fixture-party-b","aether_staff").ok,"second trusted owner admitted")
	if session.members.size()!=2:return
	session.set_ready(1,true)
	session.suspend_actor(2)
	var waiting:=session.join("fixture-party-b","aether_staff")
	check(waiting.ok and waiting.resumed and waiting.actor_id==2,"waiting trusted owner resumes its admitted scope")
	check(session.members[2].progression.profile.revision==1,"waiting resume does not begin another scope")
	session.set_ready(2,true)
	check(not session.join("fixture-party-late").ok,"late join refused before profile admission")
	var late:Dictionary=store.load_owner("fixture-party-late")
	check(late.ok and late.profile.revision==0 and late.profile.active=="","late rejection never creates an active profile")
	var defeated:=false
	for frame in 1200:
		for id in session.members:
			var hunter:RefCounted=session.sim.hunters[id]
			var foe:RefCounted=session.sim.target_for(hunter)
			var gap:float=foe.reach_gap(hunter.pos)
			var toward:Vector2=foe.pos-hunter.pos
			var move:Vector2=toward.normalized() if gap>1.4 else Vector2.ZERO
			var accepted:Dictionary=session.submit(id,{seq=frame+1,move=preload("res://network/protocol.gd").pair(move),aim=[0,0],guard=false,attack_held=gap<2.0,action=""})
			check(accepted.ok,"authority accepts bounded movement/attack intent")
		var events:Array=session.step()
		if events.any(func(e):return e.type==&"field_kill"):
			defeated=true;break
	check(defeated,"party movement and combat defeat a real creature")
	for owner in ["fixture-party-a","fixture-party-b"]:
		var saved:Dictionary=store.load_owner(owner)
		check(saved.ok and saved.profile.adventure.xp==20 and saved.profile.wins==0,"each owner gets exactly one real field defeat without boss inflation")
	for id in session.members.keys():session.disconnect_actor(id)
	for owner in ["fixture-party-a","fixture-party-b"]:
		var saved:Dictionary=store.load_owner(owner)
		check(saved.ok and saved.profile.active=="" and saved.profile.adventure.xp==20,"disconnect closes each owner scope and keeps earned experience")
	print("Trusted party field: %d failed" % failed)
