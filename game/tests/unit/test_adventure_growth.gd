extends "res://tests/test_case.gd"
const Rules := preload("res://simulation/progression_rules.gd")
const Registry := preload("res://content/content_registry.gd")

func field_profile() -> Dictionary:
	var p := Rules.fresh("explorer")
	var result := Rules.apply(p,"start","begin",{hunt="walk",monster="walk:monster-1",species="bristleback",weapon="sword_and_shield",tier="field",trial=""})
	check(result.ok,"an ordinary field visit can begin")
	return result.get("profile",{})

func defeat(p: Dictionary, generation: int) -> Dictionary:
	return Rules.apply(p,"explorer:walk:kill:1:%d" % generation,"field_kill",{hunt="walk",spawn=1,generation=generation,species="bristleback"})

func test_legacy_save_migrates_without_losing_progress() -> void:
	var legacy := Rules.fresh("explorer")
	legacy.schema = 3
	legacy.erase("adventure")
	legacy.inventory["bristleback_common"] = 7
	legacy.revision = 12
	var result := Rules.migrate(legacy)
	check(result.ok,"legacy profile migrates")
	if not result.ok:return
	check_eq(result.profile.schema,Rules.SCHEMA,"migrates to the current schema (3 → 4 → 5)")
	check_eq(result.profile.inventory.bristleback_common,7,"existing materials survive")
	check_eq(result.profile.revision,12,"migration does not fake a transaction")
	check(result.profile.has("adventure"),"migration adds character growth")
	if result.profile.has("adventure"):check_eq(result.profile.adventure.xp,0,"no invented retrospective experience")
	legacy.schema = 99
	check_eq(Rules.migrate(legacy).reason,"newer_schema","future saves still refuse")

func test_field_kills_are_sequential_exactly_once_and_not_boss_wins() -> void:
	var p := field_profile()
	if p.is_empty():return
	for generation in range(1,6):
		var result := defeat(p,generation)
		check(result.ok,"field defeat is acknowledged")
		if not result.ok:return
		p = result.profile
		var retry := defeat(p,generation)
		check(retry.ok and retry.retry,"the same defeat retries its original receipt")
		check_eq(retry.profile.revision,p.revision,"retry creates no extra grant")
	check_eq(p.adventure.xp,100,"five ordinary kills earn100XP")
	check_eq(p.inventory.bristleback_common,5,"one common per ordinary kill")
	check_eq(p.wins,0,"ordinary enemies are not boss wins")
	check(p.essences.is_empty() and p.book.is_empty(),"no boss essence or pity inflation")
	check(not defeat(p,7).ok,"a skipped generation is refused")
	check(not Rules.apply(p,"forged","field_kill",{hunt="walk",spawn=1,generation=6,species="bristleback"}).ok,"arbitrary operation identity refused")
	check(not Rules.apply(p,"explorer:walk:kill:1:6","field_kill",{hunt="walk",spawn=1,generation=6,species="bogfrog"}).ok,"spawn species cannot be rebound")
	check(not Rules.apply(p,"carve","carve",{hunt="walk",monster="walk:monster-1"}).ok,"field visits have no boss carve")
	var closed := Rules.apply(p,"close","finish",{hunt="walk",result="failed",ticks=1500,roll=0,date="2026-12-12"})
	check(closed.ok,"interrupted field closes safely")
	if closed.ok:
		check_eq(closed.profile.active,"","field no longer owns profile")
		check_eq(closed.profile.adventure.xp,100,"closing keeps earnedXP")
		check(closed.profile.book.is_empty(),"closing does not invent failed boss hunts")

func test_level_and_specialization_change_real_stats_without_drift() -> void:
	var p := field_profile()
	if p.is_empty():return
	for generation in range(1,6):
		var result := defeat(p,generation)
		if not result.ok:
			check(false,"experience grant exists before specialization")
			return
		p = result.profile
	check(not Rules.apply(p,"job-in-field","specialize",{weapon="sword_and_shield",id="guardian"}).ok,"specialization is preparation only")
	p = Rules.apply(p,"close","finish",{hunt="walk",result="failed",ticks=30,roll=1,date=""}).profile
	var changed := Rules.apply(p,"job","specialize",{weapon="sword_and_shield",id="guardian"})
	check(changed.ok,"level2 may specialize")
	if not changed.ok:return
	var base := Registry.weapon("sword_and_shield")
	var kit := Rules.resolve(changed.profile,"sword_and_shield")
	check_near(kit.hunter_hp,base.hunter_hp+15.0,0.001,"level2 grants3HP and Guardian grants12HP")
	check_eq(Rules.canonical(kit),Rules.canonical(Rules.resolve(changed.profile,"sword_and_shield")),"repeated resolution never stacks")
	check_near(Registry.weapon("sword_and_shield").hunter_hp,base.hunter_hp,0.001,"immutable base kit")
	check(not Rules.apply(Rules.fresh("explorer"),"early-job","specialize",{weapon="sword_and_shield",id="guardian"}).ok,"specialization needs level2")
	check(not Rules.apply(p,"wrong-job","specialize",{weapon="aether_staff",id="guardian"}).ok,"jobs are bound to their kit")

func test_field_variants_are_small_and_spawn_on_clear_ground() -> void:
	var d := Registry.monster("bristleback","field")
	check(not d.is_empty(),"field creature content exists")
	if d.is_empty():return
	check_near(d.hp,100.0,0.001,"ordinary fight health")
	check_near(d.body_radius,Registry.monster("bristleback").body_radius*.55,0.001,"body matches reduced visual scale")
	var path := "res://content/field_content.gd"
	check(ResourceLoader.exists(path),"field spawn catalogue exists")
	if not ResourceLoader.exists(path):return
	var content = load(path)
	var world := preload("res://content/worlds.gd").make(&"emerald_forest")
	check_eq(content.SPAWNS.size(),6,"six creatures across the connected field")
	for spawn in content.SPAWNS:
		var radius: float = Registry.monster(spawn.species,"field").body_radius
		check(world.inside(spawn.pos,radius) and not world.in_camp(spawn.pos),"spawn is on ground outside safe camp")
		check(not world.obstacles.any(func(o):return spawn.pos.distance_to(o.centre)<radius+float(o.radius)),"spawn clears scenery")
