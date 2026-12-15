extends "res://tests/test_case.gd"
const Rules:=preload("res://simulation/progression_rules.gd")
const Field:=preload("res://content/field_content.gd")

func visit(p:Dictionary,hunt:String)->Dictionary:
	return Rules.apply(p,"%s:%s:begin" % [p.owner,hunt],"begin",{hunt=hunt,monster=hunt+":monster-1",species="bristleback",weapon="sword_and_shield",tier="field",trial="",salt="patrol-salt"}).profile

func defeat(p:Dictionary,spawn:int,generation:int=1)->Dictionary:
	return Rules.apply(p,"%s:%s:kill:%d:%d" % [p.owner,p.active,spawn,generation],"field_kill",{hunt=p.active,spawn=spawn,generation=generation,species=String(Field.spawn(spawn).species)})

func test_forest_circuit_pays_parts_and_bonus_once_atomically()->void:
	var p:=visit(Rules.fresh("patroller"),"one")
	for id in [3,1,6,2,4]:p=defeat(p,id).profile
	check_eq(p.adventure.xp,100,"five encounters pay ordinary XP only")
	check_eq(p.inventory.get("bristleback_part",0),0,"no patrol part before completion")
	p=defeat(p,1,2).profile
	check_eq(p.adventure.xp,120,"farming a respawn is not a sixth encounter")
	var last:=defeat(p,5)
	check(last.ok,"final encounter commits")
	p=last.profile
	check_eq(p.adventure.xp,200,"six unique encounters and one repeat pay 140+60 XP")
	for species in ["bristleback","bogfrog","sporeling"]:
		check_eq(p.inventory.get(species+"_part",0),1,"one guaranteed %s part" % species)
		check_eq(last.receipt.rewards.get(species+"_part",0),1,"parts are in the final defeat's receipt")
	check_eq(defeat(p,5).profile,p,"lost ACK exact retry cannot pay twice")
	p=defeat(p,5,2).profile
	check_eq(p.adventure.xp,220,"respawns after completion pay ordinary XP only")
	check_eq(p.inventory.get("bogfrog_part",0),1,"completed patrol never pays twice")
	var closed:=Rules.apply(p,"patroller:one:finish","finish",{hunt="one",result="failed",ticks=900,roll=0,date=""})
	p=visit(closed.profile,"two")
	for id in [6,5,4,3,2,1]:p=defeat(p,id).profile
	check_eq(p.adventure.xp,400,"fresh circuit pays its own 120+60 XP")
	check_eq(p.inventory.get("bristleback_part",0),2,"fresh visit grants its own crafting parts")
	check_eq(p.wins,0,"patrols never count as boss wins")
	check(Rules.valid(p),"completed circuit leaves a valid existing-schema save")

func test_ridge_patrol_has_its_own_completion_and_reward()->void:
	var p:=Rules.fresh("ridge-patroller");p.adventure.xp=600
	p=visit(p,"ridge")
	# Forest progress must never substitute for a Ridge encounter.
	p=defeat(p,1).profile
	for id in [16,13,12,15,11]:p=defeat(p,id).profile
	check_eq(p.inventory.get("gloomling_part",0),0,"five Ridge encounters plus a forest kill is incomplete")
	p=defeat(p,14).profile
	check_eq(p.adventure.xp,890,"ridge circuit pays 180+90 XP plus the separate forest kill")
	check_eq(p.inventory.get("gloomling_part",0),1,"Ridge guarantees a Gloomling part")
	check_eq(p.inventory.get("emberwing_part",0),1,"Ridge guarantees a Cinderwing part")
	check_eq(p.inventory.get("bristleback_part",0),0,"incomplete forest does not pay")

func test_dungeon_clears_do_not_pay_field_patrols()->void:
	var p:=Rules.fresh("barrow-patroller");p.adventure.xp=300
	p=Rules.apply(p,"barrow-patroller:b:begin","begin",{hunt="b",monster="b:monster-1",species="moss_golem",weapon="sword_and_shield",tier="dungeon",trial="",salt="barrow"}).profile
	var table:Array=preload("res://content/dungeon_content.gd").SPAWNS
	for entry in table:
		p=Rules.apply(p,"barrow-patroller:b:kill:%d:1" % int(entry.id),"field_kill",{hunt="b",spawn=int(entry.id),generation=1,species=String(entry.species)}).profile
	check_eq(p.adventure.xp,480,"nine ordinary barrow kills keep their own XP")
	check_eq(p.inventory.get("bristleback_part",0),0,"barrow is not a forest patrol")
