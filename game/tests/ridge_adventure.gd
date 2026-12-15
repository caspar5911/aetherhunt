extends SceneTree
## Ember Ridge from the town: locked below level 4, then the real field scene on the ridge, its own monsters, and a
## held-attack defeat saved for 30 XP. Run headless with --fixed-fps 60.
const Local:=preload("res://network/local_progression_store.gd")
const Rules:=preload("res://simulation/progression_rules.gd")
const Growth:=preload("res://content/adventure_growth.gd")
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:run.call_deferred()
func frames(n:int=3)->void:
	for i in n:await physics_frame

func town_at(level:int)->Node:
	var path:="/tmp/aetherhunt-ridge-scene-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var p:=Rules.fresh("solo-development")
	var xp:=0
	while Growth.level(xp)<level:xp+=10
	p.adventure.xp=xp
	check(Local.new(path).save_profile(p)==OK,"fixture saves a level %d profile" % level)
	var town=load("res://client/town/town.tscn").instantiate()
	town.profile_path=path
	root.add_child(town)
	return town

func run()->void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var low=town_at(3);await frames()
	var locked:Button=low.get_node_or_null("UI/RidgeButton")
	check(locked!=null and locked.disabled and locked.text.contains("Lv 4"),"below level 4 the ridge button says what to reach")
	low.start_fields("ember_ridge");await frames(3)
	check(is_instance_valid(low) and not low.is_queued_for_deletion(),"a locked ridge does not open")
	low.queue_free();await frames()
	var town=town_at(4);await frames()
	var entry:Button=town.get_node_or_null("UI/RidgeButton")
	check(entry!=null and not entry.disabled,"level 4 opens Ember Ridge")
	if entry==null:quit(1);return
	entry.pressed.emit()
	await frames(5)
	var fields=root.get_children().filter(func(n):return n.get_script()==load("res://client/field/field_scene.gd"))
	check(fields.size()==1,"the ridge opens the field scene once")
	if fields.is_empty():quit(1);return
	var field=fields[0]
	check(field.world_id=="ember_ridge" and field.field_status.ground_name=="Ember Ridge","the scene runs on Ember Ridge")
	var ids:Array=field.enemy_views.keys();ids.sort()
	check(ids==[11,12,13,14,15,16],"six ridge creature views: %s" % [ids])
	for id in ids:
		var view=field.enemy_views[id]
		check(String(view.definition.get("id",""))==String(field.controller.sim.creatures[id].data.id),"view %d shows its own species" % id)
	var xp:=int(field.progression.profile.adventure.xp)
	var foe=field.controller.sim.creatures[11]
	var controls=root.get_node("Controls")
	field.hunter.global_position=Vector3(foe.pos.x,0.2,foe.pos.y+2.4)
	controls.press(&"attack")
	for tick in 1200:
		await physics_frame
		if foe.state==&"dead":break
	controls.release_all()
	check(foe.state==&"dead","a Gloomkit falls to a held attack")
	for tick in 120:
		await physics_frame
		if int(field.progression.profile.adventure.xp)>=xp+30:break
	check(int(field.progression.profile.adventure.xp)==xp+30,"the ridge defeat saved 30 XP (%d -> %d)" % [xp,int(field.progression.profile.adventure.xp)])
	field.show_saved_defeat({spawn=11,generation=1,species="gloomling",at=Vector3(0,0,20)},{gloomling_common=1})
	check(field.fx.get_children().any(func(n):return n is Label3D and n.text=="+30 EXP"),"Ridge shows its authored 30 EXP instead of the forest's 20")
	field.queue_free();await frames()
	print("Ridge adventure: ",failed," failed");quit(1 if failed else 0)
