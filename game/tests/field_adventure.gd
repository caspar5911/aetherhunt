extends SceneTree
const Local:=preload("res://network/local_progression_store.gd")
const Rules:=preload("res://simulation/progression_rules.gd")
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:run.call_deferred()
func frames(n:int=3)->void:
	for i in n:await physics_frame
func run()->void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var path:="/tmp/aetherhunt-field-scene-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var town=load("res://client/town/town.tscn").instantiate()
	town.profile_path=path
	root.add_child(town)
	await frames()
	var entry=town.get_node_or_null("UI/ExploreFieldsButton")
	check(entry!=null,"town has a real Explore fields action")
	if entry==null:
		town.queue_free();await frames();quit(1);return
	entry.pressed.emit()
	await frames(5)
	var fields=root.get_children().filter(func(n):return n.get_script()==load("res://client/field/field_scene.gd"))
	check(fields.size()==1,"field opens once from the town action")
	if fields.is_empty():quit(1);return
	var field=fields[0]
	check(field.enemy_views.size()==6,"six real creature views")
	check(field.controller.sim.opponents().size()==6,"all creatures belong to combat")
	var original=field.get_instance_id()
	var controls=root.get_node("Controls")
	for id in [1,2,3,4,5]:
		var foe=field.controller.sim.creatures[id]
		field.hunter.global_position=Vector3(foe.pos.x,0.2,foe.pos.y+2.4)
		controls.press(&"attack")
		for tick in 900:
			await physics_frame
			if foe.state==&"dead":break
		controls.release_all()
		if foe.state!=&"dead":
			# (evidence for a CI-only failure seen once on 2026-12-13; the check below is unchanged)
			var at:=Vector2(field.hunter.global_position.x,field.hunter.global_position.z)
			printerr("FIELD_DIAG ",JSON.stringify({enemy=id,hp=foe.hp,state=String(foe.state),pos=[foe.pos.x,foe.pos.y],
				hunter=[at.x,at.y],distance=at.distance_to(foe.pos),tick=field.controller.sim.tick,
				selected=int(field.controller.sim.selected_id),hunter_state=String(field.hunter.combat.state)}))
		check(foe.state==&"dead","ordinary enemy%d defeated through actual held attack" % id)
		check(field.get_instance_id()==original and field.controller.sim.result==&"","field continues without replacing scene")
		check(not field.hud.debrief.visible,"ordinary defeat has no result modal")
		if field.controller.sim.result!=&"":break
	await frames(5)
	check(field.progression.profile.adventure.xp>=100,"five real defeats save level2 experience")
	var piles:int=field.loot.pending()
	var shown:Dictionary=field.show_saved_defeat({spawn=3,generation=9,species="bogfrog",at=Vector3(0,0,30)},{bogfrog_common=1,bogfrog_card=1})
	check(shown.has("bogfrog_card") and field.loot.pending()==piles+1,"a saved card drop is shown on the ground with its pile")
	check(not field.show_saved_defeat({spawn=3,generation=10,species="bogfrog",at=Vector3(0,0,31)},{bogfrog_common=1}).has("bogfrog_card"),"no card is shown unless the receipt has one")
	check(field.hunter.combat.max_hp==150,"level-up does not refill or change health during a fight")
	field.return_to_selection()
	field.return_to_selection()
	await frames(5)
	var towns=root.get_children().filter(func(n):return n.get_script()==load("res://client/town/town.gd"))
	check(towns.size()==1,"duplicate Home opens one town")
	if not towns.is_empty():
		town=towns[0]
		town.open_overlay("loadout")
		await frames()
		check(town.overlay.profile.active=="","field closed its active save")
		check(town.overlay.specialization_buttons.size()==2,"two real specialization choices")
		check(town.overlay.specialization_buttons[0].get_global_rect().end.y<=town.overlay._page_scrolls.loadout.get_global_rect().end.y,"specialization benefits fit fully in the standard loadout viewport")
		town.overlay.specialization_buttons[0].pressed.emit()
		await frames()
		var saved:Dictionary=Local.new(path).load_profile()
		check(saved.ok and saved.profile.adventure.jobs.get("sword_and_shield","")=="guardian","choice persists after reloading the save")
		check(Rules.resolve(saved.profile,"sword_and_shield").hunter_hp==165,"level and specialization change actual resolved health")
		town.close_overlay()
		town.start_fields()
		await frames(5)
		fields=root.get_children().filter(func(n):return n.get_script()==load("res://client/field/field_scene.gd"))
		field=fields[0]
		check(field.hunter.combat.max_hp==165,"saved specialization is applied to the next real visit")
		field.progression.store.path="/proc/aetherhunt-field-write-denied.json"
		var foe=field.controller.sim.creatures[1]
		field.hunter.global_position=Vector3(foe.pos.x,.2,foe.pos.y+2.4)
		controls.press(&"attack")
		for tick in 900:
			await physics_frame
			if foe.state==&"dead":break
		controls.release_all()
		check(not field.progression.pending.is_empty(),"blocked write retains the real defeat")
		field.return_to_selection()
		check(not field.is_queued_for_deletion(),"blocked save prevents departure and lost progress")
		field.progression.store.path=path
		check(field.progression.retry(),"same queued defeat retries after recovery")
		check(field.progression.profile.adventure.xp>=120,"recovered defeat grants experience")
		field.return_to_selection()
		await frames(5)
		towns=root.get_children().filter(func(n):return n.get_script()==load("res://client/town/town.gd"))
		check(towns.size()==1,"recovered departure opens one town")
		town=towns[0]
		town.queue_free()
	await frames()
	controls.release_all()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	print("Field adventure: %d failed" % failed)
	quit(0 if failed==0 else 1)
