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
