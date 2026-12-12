extends "res://tests/test_case.gd"
## Saved Thornveil Barrow visits: level gate, exactly-once ordinary kills, the Warden win bonus and safe failure.
const Rules := preload("res://simulation/progression_rules.gd")
const Dungeon := preload("res://content/dungeon_content.gd")

func begin(p:Dictionary,hunt:String="barrow") -> Dictionary:
	return Rules.apply(p,"%s:%s:begin" % [p.owner,hunt],"begin",{hunt=hunt,monster=hunt+":monster-1",species="moss_golem",weapon="sword_and_shield",tier="dungeon",trial=""})

func leveled(xp:int=200) -> Dictionary:
	var p:=Rules.fresh("delver")
	p.adventure.xp=xp # (level 3 needs 100 + 200 XP: level(200)=2, level(300)=3)
	return p

func kill(p:Dictionary,spawn:int,generation:int=1,hunt:String="barrow") -> Dictionary:
	var species:String=Dungeon.spawn(spawn).get("species","bristleback")
	return Rules.apply(p,"%s:%s:kill:%d:%d" % [p.owner,hunt,spawn,generation],"field_kill",{hunt=hunt,spawn=spawn,generation=generation,species=species})

func test_adventurer_level_gates_the_barrow() -> void:
	var low:=begin(leveled(0))
	check(not low.ok and low.reason=="level_gate","a level 1 adventurer cannot enter")
	var ready:=begin(leveled(300))
	check(ready.ok,"level 3 enters without any boss win")
	check(not Rules.apply(leveled(300),"delver:x:begin","begin",{hunt="x",monster="x:monster-1",species="bristleback",weapon="sword_and_shield",tier="dungeon",trial=""}).ok,"the barrow boss species is fixed")
	check(not Rules.apply(leveled(300),"delver:y:begin","begin",{hunt="y",monster="y:monster-1",species="moss_golem",weapon="sword_and_shield",tier="dungeon",trial="frenzy"}).ok,"no trial in the barrow")

func test_ordinary_kills_are_exactly_once_and_never_respawn() -> void:
	var started:=begin(leveled(300))
	if not started.ok:check(false,"barrow begins");return
	var p:Dictionary=started.profile
	for entry in Dungeon.SPAWNS:
		var result:=kill(p,int(entry.id))
		check(result.ok,"barrow kill %d saved" % entry.id)
		if not result.ok:return
		p=result.profile
		var retry:=kill(p,int(entry.id))
		check(retry.ok and retry.retry,"exact retry returns the original receipt")
	check_eq(p.adventure.xp,300+9*20,"nine ordinary kills pay 20 XP each")
	check(not kill(p,1,2).ok,"a barrow monster has no second generation")
	check(not kill(p,Dungeon.BOSS_SPAWN).ok,"the Warden is never an ordinary kill")
	check(not kill(p,42).ok,"unknown spawns refused")
	check(not Rules.apply(p,"delver:barrow:gather:camp-herb","gather",{hunt="barrow",node="camp-herb"}).ok,"no gathering inside the barrow")
	check(Rules.valid(p),"profile with barrow kills stays valid")

func test_warden_win_pays_the_boss_rewards_and_dungeon_bonus() -> void:
	var started:=begin(leveled(300))
	if not started.ok:check(false,"barrow begins");return
	var p:Dictionary=started.profile
	var won:=Rules.apply(p,"delver:barrow:finish","finish",{hunt="barrow",result="won",ticks=9000,roll=5,date=""})
	check(won.ok,"the Warden win is saved")
	if not won.ok:return
	p=won.profile
	check_eq(p.adventure.xp,300+40+Dungeon.CLEAR_XP,"boss XP plus the dungeon bonus")
	check(int(p.inventory.get("moss_golem_rare",0))>=1,"a guaranteed rare")
	check_eq(int(p.inventory.get("moss_golem_common",0)),3,"standard golem commons")
	check_eq(p.wins,1,"the Warden counts as a boss win")
	check_eq(p.active,"","the visit is closed")
	check(Rules.valid(p),"won profile stays valid")

func test_failure_keeps_saved_kills_without_boss_rewards() -> void:
	var started:=begin(leveled(300))
	if not started.ok:check(false,"barrow begins");return
	var p:Dictionary=kill(started.profile,1).profile
	var failed:=Rules.apply(p,"delver:barrow:finish","finish",{hunt="barrow",result="failed",ticks=4000,roll=1,date=""})
	check(failed.ok,"a failed visit closes")
	if not failed.ok:return
	check_eq(failed.profile.adventure.xp,320,"kill XP kept, no boss XP")
	check_eq(int(failed.profile.inventory.get("moss_golem_rare",0)),0,"no rare on failure")
	check_eq(failed.profile.wins,0,"no win on failure")
	var tampered:Dictionary=failed.profile.duplicate(true)
	tampered.hunts.barrow.nodes["100"]=1
	check(not Rules.valid(tampered),"a saved Warden kill node is invalid")

func test_the_barrow_can_be_cleared_again_on_a_new_visit() -> void:
	var p:=leveled(300)
	for visit in ["visit-a","visit-b"]:
		var started:=begin(p,visit)
		check(started.ok,"%s begins" % visit)
		if not started.ok:return
		p=started.profile
		for entry in Dungeon.SPAWNS:
			var result:=kill(p,int(entry.id),1,visit)
			check(result.ok and not result.get("retry",false),"%s kill %d pays" % [visit,entry.id])
			if not result.ok:return
			p=result.profile
		var won:=Rules.apply(p,"%s:%s:finish" % [p.owner,visit],"finish",{hunt=visit,result="won",ticks=9000,roll=5,date=""})
		check(won.ok,"%s Warden win saved" % visit)
		if not won.ok:return
		p=won.profile
	check_eq(p.adventure.xp,300+2*(9*20+40+Dungeon.CLEAR_XP),"both visits pay in full")
	check_eq(p.wins,2,"both Warden wins count")
	check(Rules.valid(p),"profile after two clears stays valid")
