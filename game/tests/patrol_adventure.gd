extends SceneTree
## Original-HP combat through Controls, blocked final save, then a real Forge upgrade using patrol parts.
const Local:=preload("res://network/local_progression_store.gd")
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:run.call_deferred()
func frames(n:int=3)->void:
	for i in n:await physics_frame
func run()->void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var save:="/tmp/aetherhunt-patrol-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var town:Node=load("res://client/town/town.tscn").instantiate();town.profile_path=save
	root.add_child(town);await frames()
	town.get_node("UI/ExploreFieldsButton").pressed.emit();await frames(6)
	var field:Node=root.get_children().filter(func(n):return n.get_script()==load("res://client/field/field_scene.gd"))[0]
	var tracker:Control=field.get("patrol_tracker")
	check(tracker!=null,"field has a visible patrol objective")
	if tracker!=null:
		check(tracker.report().have==0 and tracker.report().total==6,"patrol starts with six uncompleted encounters")
		check(tracker.report().hint.contains("Bristleling"),"first objective names a nearby encounter")
	var controls:Node=root.get_node("Controls")
	for id in [1,2,3,5,4,6]:
		var foe:RefCounted=field.controller.sim.creatures[id]
		if id==6:field.progression.store.path="/proc/aetherhunt-patrol-write-denied.json"
		check(foe.max_hp==100.0,"encounter %d retains its authored HP" % id)
		field.hunter.global_position=Vector3(foe.pos.x,.2,foe.pos.y+2.4)
		controls.press(&"attack")
		for tick in 1200:
			await physics_frame
			if foe.state==&"dead":break
		controls.release_all()
		check(foe.state==&"dead","patrol encounter %d defeated by held attack" % id)
		check(field.controller.sim.result==&"" and not field.hud.debrief.visible,"patrol combat continues without a modal")
		if field.controller.sim.result!=&"":break
	await frames(5)
	check(not field.progression.pending.is_empty(),"final kill remains queued while saving is unavailable")
	check(field.progression.profile.inventory.get("bristleback_part",0)==0,"no part before final defeat saves")
	if tracker!=null:check(tracker.report().have==5 and tracker.report().saving,"objective shows committed five and pending save")
	field.return_to_selection()
	check(not field.is_queued_for_deletion(),"blocked final save prevents abandoning rewards")
	field.progression.store.path=save
	check(field.progression.retry(),"the same final kill saves after storage recovers")
	await frames(5)
	check(field.progression.profile.adventure.xp==180,"six kills and patrol bonus save exactly 180 XP")
	if tracker!=null:check(tracker.report().complete and tracker.report().hint.contains("Forge"),"completed patrol points to crafting")
	var completed:Dictionary=field.progression.profile.duplicate(true)
	check(field.progression.retry() and completed==field.progression.profile,"repeated save retry does not pay twice")
	field.return_to_selection();await frames(6)
	town=root.get_children().filter(func(n):return n.get_script()==load("res://client/town/town.gd"))[0]
	town.open_overlay("forge");await frames(6)
	var menu:Node=town.overlay
	check(not menu.weapon_row.button.disabled,"patrol materials make the first weapon craft available")
	menu.weapon_row.button.pressed.emit();await frames(6)
	var reloaded:Dictionary=Local.new(save).load_profile()
	check(reloaded.ok and reloaded.profile.equipped.has("weapon"),"real Forge craft/equip persists after reload")
	check(reloaded.profile.wins==0,"first field-crafted weapon needs no boss win")
	check(reloaded.profile.inventory.get("bristleback_part",0)==0,"Forge spends the earned patrol part")
	town.queue_free();await frames()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(save+suffix):DirAccess.remove_absolute(save+suffix)
	print("Patrol adventure: %d failed" % failed)
	quit(1 if failed else 0)
