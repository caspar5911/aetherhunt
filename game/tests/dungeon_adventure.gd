extends SceneTree
## Real town → Thornveil Barrow: the level gate, real held-attack defeats of every Barrow monster, the Warden
## waking, a real Warden defeat, saved rewards and the way back to town.
const Local:=preload("res://network/local_progression_store.gd")
const Rules:=preload("res://simulation/progression_rules.gd")
const Dungeon:=preload("res://content/dungeon_content.gd")
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:run.call_deferred()
func frames(n:int=3)->void:
	for i in n:await physics_frame

func town_at(path:String)->Node:
	var town=load("res://client/town/town.tscn").instantiate()
	town.profile_path=path
	root.add_child(town)
	return town

## Moves the hunter beside `foe` and holds ATTACK until it falls (real controls and combat).
func defeat(scene:Node,foe:RefCounted,limit:int=1800)->void:
	var controls=root.get_node("Controls")
	for tick in limit:
		if foe.state==&"dead":break
		if tick%30==0:
			scene.hunter.global_position=Vector3(foe.pos.x,.2,foe.pos.y+float(foe.data.body_radius)+1.6)
			scene.hunter.combat.hp=scene.hunter.combat.max_hp # (this test is about the dungeon flow, not survival)
		controls.press(&"attack")
		await physics_frame
	controls.release_all()

func run()->void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var path:="/tmp/aetherhunt-dungeon-scene-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	# A new adventurer sees the gate but cannot enter.
	var town=town_at(path)
	await frames()
	var gate=town.get_node_or_null("UI/BarrowButton")
	check(gate!=null,"town has a real Thornveil Barrow action")
	if gate==null:quit(1);return
	check(gate.disabled and "Lv %d" % Dungeon.MIN_LEVEL in gate.text,"the barrow says which level opens it")
	gate.pressed.emit()
	await frames(3)
	check(root.get_children().filter(func(n):return n.get_script()==load("res://client/field/dungeon_scene.gd")).is_empty(),"a locked barrow does not open")
	town.queue_free()
	await frames()
	# A level 3 adventurer enters.
	var p:=Rules.fresh("solo-development")
	p.adventure.xp=300
	check(Local.new(path).save_profile(p)==OK,"level 3 profile saved")
	town=town_at(path)
	await frames()
	gate=town.get_node("UI/BarrowButton")
	check(not gate.disabled and gate.text==Dungeon.NAME,"level 3 opens the barrow")
	gate.pressed.emit()
	await frames(5)
	var found=root.get_children().filter(func(n):return n.get_script()==load("res://client/field/dungeon_scene.gd"))
	check(found.size()==1,"the barrow opens once from town")
	if found.is_empty():quit(1);return
	var dungeon=found[0]
	check(dungeon.world.id==Dungeon.WORLD,"the barrow world is loaded")
	check(dungeon.enemy_views.size()==Dungeon.SPAWNS.size(),"one real view per Barrow monster")
	for id in dungeon.enemy_views:
		check(String(dungeon.enemy_views[id].definition.id)==String(dungeon.controller.sim.creatures[id].data.id),"view %d shows its own species" % id)
	check(dungeon.progression.profile.hunts[dungeon.progression.hunt].tier=="dungeon","the visit is saved as a dungeon")
	# A refused press is shown, through the real sim and event path: first in the safe camp, then on cooldown.
	var me:RefCounted=dungeon.controller.sim.hunters[1]
	var reasons:=[]
	for at in [me.pos,Vector2(0,10)]:
		if at!=me.pos:check(me.cleave_cd.try_use(),"Cleave goes on cooldown")
		dungeon.touch._denied.clear()
		for event in dungeon.controller.sim.step({1:{pos=at,facing=Vector2.UP,actions=[{action=&"skill_1"}]}}):
			dungeon._on_sim_event(event)
			if event.type==&"refused" and event.action==&"skill_1":reasons.append(String(event.reason))
		check(dungeon.touch._denied.has(&"skill_1"),"the Cleave button shows the refusal at %s" % at)
	check(reasons==["camp","cooldown"],"camp and cooldown refusals reach the scene: %s" % [reasons])
	var ids:Array=Dungeon.SPAWNS.map(func(e):return int(e.id))
	for id in ids:
		await defeat(dungeon,dungeon.controller.sim.creatures[id])
		check(dungeon.controller.sim.creatures[id].state==&"dead","Barrow monster %d defeated with real attacks" % id)
		check(dungeon.controller.sim.result==&"","the visit continues after an ordinary defeat")
	await frames(5)
	check(dungeon.controller.sim.boss_awake,"clearing the chambers wakes the Warden")
	check(dungeon.enemy_views.has(Dungeon.BOSS_SPAWN),"the Warden has a real view")
	check(dungeon.progression.profile.adventure.xp==300+20*ids.size(),"every ordinary defeat is saved exactly once")
	var warden:RefCounted=dungeon.controller.sim.boss()
	await defeat(dungeon,warden,9000)
	await frames(10)
	check(warden.state==&"dead" and dungeon.controller.sim.result==&"won","the Warden falls to real attacks and the barrow is won")
	var saved:Dictionary=Local.new(path).load_profile()
	check(saved.ok and saved.profile.active=="","the won visit is closed in the save")
	if saved.ok:
		check(saved.profile.adventure.xp==300+20*ids.size()+40+Dungeon.CLEAR_XP,"boss and clear bonus experience saved")
		check(int(saved.profile.inventory.get("moss_golem_rare",0))>=1,"guaranteed rare saved")
		check(saved.profile.wins==1,"the Warden counts as a boss win")
	var report:Dictionary=dungeon._debrief_report()
	check(report.outcome=="won" and report.ground_name==Dungeon.NAME,"the debrief names the cleared barrow")
	dungeon.return_to_selection()
	await frames(5)
	var towns=root.get_children().filter(func(n):return n.get_script()==load("res://client/town/town.gd"))
	check(towns.size()==1,"the way home opens one town")
	for node in towns:node.queue_free()
	await frames()
	root.get_node("Controls").release_all()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	print("Dungeon adventure: %d failed" % failed)
	quit(0 if failed==0 else 1)
