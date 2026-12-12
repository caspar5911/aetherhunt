extends SceneTree
var failed := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL " + label)
func _initialize() -> void:
	var script = load("res://simulation/progression_rules.gd")
	check(script != null,"progression reducer exists")
	if script == null:
		quit(1)
		return
	var p: Dictionary = script.fresh("test-owner")
	var begin := {"hunt":"hunt-1","monster":"monster-1","species":"bristleback","weapon":"sword_and_shield"}
	var r: Dictionary = script.apply(p,"begin-1","begin",begin)
	check(r.ok,"begin hunt")
	p = r.profile
	r = script.apply(p,"win-1","finish",{"hunt":"hunt-1","result":"won","ticks":3600,"roll":9})
	check(r.ok,"win transaction")
	p = r.profile
	check(p.inventory.get("bristleback_common",0) >= 3 and p.inventory.get("bristleback_part",0) >= 1,"first craft guaranteed")
	check(p.essences.has("rampage"),"first species essence")
	check(script.apply(p,"win-1","finish",{"hunt":"hunt-1","result":"failed","ticks":3600,"roll":9}).reason == "operation_conflict","retry payload bound")
	r = script.apply(p,"helm-1","craft",{"recipe":"bristleback_helm","source":""})
	check(r.ok,"first meaningful craft")
	p = r.profile
	r = script.apply(p,"equip-1","equip",{"slot":"helm","item":"test-owner:helm-1"})
	check(r.ok,"owned equip")
	p = r.profile
	var base: Dictionary = preload("res://content/content_registry.gd").weapon("sword_and_shield")
	var kit: Dictionary = script.resolve(p,"sword_and_shield")
	check(kit.hunter_hp > base.hunter_hp,"gear changes combat health")
	check(script.resolve(p,"sword_and_shield").hunter_hp == kit.hunter_hp,"resolver no drift")
	check(not script.apply(p,"foreign","equip",{"slot":"helm","item":"another-owner:helm-1"}).ok,"foreign ownership rejected")
	check(not script.apply(p,"upgrade","craft",{"recipe":"bristleback_sword_and_shield_2","source":"missing"}).ok,"upgrade requires owned base")
	var began: Dictionary = script.apply(p,"begin-2","begin",{"hunt":"hunt-2","monster":"monster-2","species":"bristleback","weapon":"sword_and_shield"})
	p = began.profile
	check(not script.apply(p,"during","essence",{"id":"rampage"}).ok,"essence preparation only")
	check(not script.apply(p,"during-craft","craft",{"recipe":"bristleback_helm","source":""}).ok,"craft preparation only")
	var part_id: String = String(preload("res://content/content_registry.gd").monster("bristleback").parts.filter(func(part): return part.break_damage > 0)[0].id)
	r = script.apply(p,"part-2","part",{"hunt":"hunt-2","monster":"monster-2","part":part_id})
	p = r.profile
	check(not script.apply(p,"part-duplicate","part",{"hunt":"hunt-2","monster":"monster-2","part":part_id}).ok,"part once across new op ids")
	r = script.apply(p,"gather-2","gather",{"hunt":"hunt-2","node":"camp-herb"})
	p = r.profile
	check(not script.apply(p,"gather-again","gather",{"hunt":"hunt-2","node":"camp-herb"}).ok,"gather node once")
	var kept: int = p.inventory.bristleback_part
	p = script.apply(p,"failed-2","finish",{"hunt":"hunt-2","result":"failed","ticks":120,"roll":9}).profile
	check(p.inventory.bristleback_part == kept and p.inventory.herb == 1,"failure keeps gathered and broken parts")
	check(p.wins == 1 and p.mastery.sword_and_shield == 1,"failure no win mastery")
	check(not script.apply(p,"failed-carve","carve",{"hunt":"hunt-2","monster":"monster-2"}).ok,"failure cannot carve")
	p = script.apply(p,"carve-1","carve",{"hunt":"hunt-1","monster":"monster-1"}).profile
	check(not script.apply(p,"carve-duplicate","carve",{"hunt":"hunt-1","monster":"monster-1"}).ok,"carve once across new op ids")
	for i in range(3,7):
		var id := "hunt-%d" % i
		p = script.apply(p,"begin-%d" % i,"begin",{"hunt":id,"monster":id+"-m","species":"bristleback","weapon":"sword_and_shield"}).profile
		p = script.apply(p,"win-%d" % i,"finish",{"hunt":id,"result":"won","ticks":1000+i,"roll":9}).profile
	check(p.inventory.bristleback_rare == 1 and p.book.bristleback.pity == 0,"fifth win rare pity")
	check(p.essences.count("rampage") == 1,"essence once")
	check(p.rank == 2 and p.book.bristleback.wins == 5 and p.book.bristleback.parts == 1,"rank book mastery progress")
	check(script.apply(p,"variant","variant",{"id":"focused","weapon":"sword_and_shield"}).ok,"mastery sidegrade unlocked")
	p = script.apply(p,"weapon-craft","craft",{"recipe":"bristleback_sword_and_shield","source":""}).profile
	p = script.apply(p,"weapon-equip","equip",{"slot":"weapon","item":"test-owner:weapon-craft"}).profile
	check(script.resolve(p,"sword_and_shield").chain[0].damage > base.chain[0].damage,"weapon changes actual move damage")
	p = script.apply(p,"weapon-upgrade","craft",{"recipe":"bristleback_sword_and_shield_2","source":"test-owner:weapon-craft"}).profile
	check(not p.items.has("test-owner:weapon-craft") and p.equipped.weapon == "test-owner:weapon-upgrade","upgrade consumes base and replaces equipped instance")
	p = script.apply(p,"rampage","essence",{"id":"rampage"}).profile
	kit = script.resolve(p,"sword_and_shield")
	check(is_equal_approx(kit.dodge.recharge,base.dodge.recharge+0.4) and kit.shield_charge.stagger > base.shield_charge.stagger,"Rampage effect and tradeoff")
	p = script.apply(p,"golem-begin","begin",{"hunt":"golem","monster":"golem-m","species":"moss_golem","weapon":"aether_staff"}).profile
	p = script.apply(p,"golem-win","finish",{"hunt":"golem","result":"won","ticks":1000,"roll":9}).profile
	p = script.apply(p,"mossguard","essence",{"id":"mossguard"}).profile
	var combat := preload("res://simulation/hunter_combat.gd").new(script.resolve(p,"sword_and_shield"))
	check(is_equal_approx(combat.move_scale(),0.92),"Mossguard speed tradeoff")
	combat.step(1,[&"dodge"],false)
	var hit := {"damage":20,"knockback":1,"attack":"fixture"}
	check(combat.receive_hit(hit,Vector2(0,-1),2).type == &"perfect_dodge","perfect creates shell")
	var hp: float = combat.hp
	check(combat.receive_hit(hit,Vector2(0,-1),100).type == &"shield_absorbed" and combat.hp == hp,"shell absorbs one hit")
	combat.receive_hit(hit,Vector2(0,-1),101)
	check(combat.hp == hp-20,"shell consumed exactly once")
	check(base.hunter_hp == preload("res://content/content_registry.gd").weapon("sword_and_shield").hunter_hp,"immutable base definition")
	var old := p.duplicate(true)
	old.schema = 1
	old.erase("variant")
	old.erase("adventure")
	check(script.migrate(old).ok,"v1 migration")
	old.schema = 99
	check(script.migrate(old).reason == "newer_schema","newer refused")
	old.schema = 1
	old.erase("items")
	check(script.migrate(old).reason == "migration_error","invalid migration refused")
	var path := "/tmp/aetherhunt-rules-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var store := preload("res://network/local_progression_store.gd").new(path)
	check(store.save_profile(p) == OK,"save local profile")
	check(store.save_profile(p) == OK,"backup local profile")
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string("{corrupt")
	file.close()
	check(store.load_profile().reason == "backup_recovery_required","corruption explicit backup recovery")
	check(store.recover_backup().ok and store.load_profile().ok,"explicit backup recovery")
	file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string('{"schema":99}')
	file.close()
	check(store.load_profile().reason == "newer_schema" and not store.recover_backup().ok,"newer never rolls back to backup")
	for suffix in ["",".bak",".tmp",".corrupt"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	var training_store := preload("res://network/local_progression_store.gd").new(path)
	var training := preload("res://network/hunt_progression.gd").new(training_store,script.fresh("training"))
	training.begin("training-hunt","bristleback","sword_and_shield",true)
	training.observe({"type":&"hunt_over","result":&"won"},100)
	check(training.profile.wins == 0 and not FileAccess.file_exists(path),"training never grants or saves")
	var client := preload("res://network/authority_client.gd").new()
	var view: Dictionary = script.view(p)
	check(client.receive_message({"type":"joined","ok":true,"actor_id":1,"next_seq":1,"resumed":false,"progress":view,"saving":false}),"online joined view validated")
	check(client.receive_message({"type":"progress","view":view,"saving":false}),"online progress view validated")
	view.inventory = {"forged":-1}
	check(not client.receive_message({"type":"progress","view":view,"saving":false}),"malformed profile view refused")
	check(not client.receive_message({"type":"progress","view":{},"grant":100}),"unexpected progress fields refused")
	print("Progression: %d failed" % failed)
	quit(0 if failed == 0 else 1)
