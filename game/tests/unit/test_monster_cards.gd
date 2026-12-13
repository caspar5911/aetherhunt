extends "res://tests/test_case.gd"
## Monster cards (RPG-11): a 4% drop from ordinary defeats, rolled from the operation id; socketed into crafted gear
## in preparation; kept through upgrades; effects apply with their item; profile schema 5.
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")
const Field := preload("res://content/field_content.gd")

func field_begin(p:Dictionary,hunt:String) -> Dictionary:
	return Rules.apply(p,"%s:%s:begin" % [p.owner,hunt],"begin",{hunt=hunt,monster=hunt+":monster-1",species="bristleback",weapon="sword_and_shield",tier="field",trial=""})

func kill_op(owner:String,hunt:String,spawn:int,generation:int) -> String:
	return "%s:%s:kill:%d:%d" % [owner,hunt,spawn,generation]

func kill(p:Dictionary,hunt:String,spawn:int,generation:int=1) -> Dictionary:
	return Rules.apply(p,kill_op(p.owner,hunt,spawn,generation),"field_kill",{hunt=hunt,spawn=spawn,generation=generation,species=String(Field.spawn(spawn).species)})

## A visit name whose first defeat of `spawn` drops a card (or, with drop=false, does not).
func visit_where(owner:String,spawn:int,drop:bool) -> String:
	for i in 5000:
		var hunt:="f%d" % i
		if (Rules.card_roll(kill_op(owner,hunt,spawn,1))<Content.CARD_PERCENT)==drop:return hunt
	return ""

func stocked(owner:String="carder") -> Dictionary:
	var p:=Rules.fresh(owner)
	for species in ["bristleback","bogfrog","sporeling"]:
		p.inventory[species+"_common"]=20;p.inventory[species+"_part"]=10;p.inventory[species+"_rare"]=5
	return p

func craft(p:Dictionary,op:String,recipe:String,source:String="") -> Dictionary:
	var r:=Rules.apply(p,op,"craft",{recipe=recipe,source=source})
	check(r.ok,"crafts "+recipe+" "+str(r.get("reason","")))
	return r.profile if r.ok else p

func socket(p:Dictionary,op:String,item:String,card:String) -> Dictionary:
	return Rules.apply(p,op,"socket",{item=item,card=card})

func test_the_roll_is_spread_evenly_and_has_no_streaks() -> void:
	var drops:=0;var both:=0;var first:=0
	for i in 4000:
		var a:=Rules.card_roll(kill_op("o","h%d" % i,1,1))<Content.CARD_PERCENT
		var b:=Rules.card_roll(kill_op("o","h%d" % i,1,2))<Content.CARD_PERCENT
		if a:first+=1
		if a and b:both+=1
		drops+=int(a)+int(b)
	var rate:=float(drops)/8000.0*100.0
	check(rate>2.5 and rate<5.5,"about 4%% of defeats drop a card (%.2f%%)" % rate)
	check(first>0 and float(both)/float(first)<0.15,"a drop does not make the next respawn's drop likely (%d of %d)" % [both,first])
	check_eq(Rules.card_roll("same-op"),Rules.card_roll("same-op"),"the roll is deterministic")

func test_an_ordinary_defeat_can_drop_its_species_card() -> void:
	var p:=Rules.fresh("dropper")
	var hunt:=visit_where(p.owner,3,true) # (spawn 3 is a bogfrog)
	check(hunt!="","a dropping visit exists")
	p=Dictionary(field_begin(p,hunt).profile)
	var r:=kill(p,hunt,3)
	check(r.ok,"defeat saved")
	check_eq(int(r.profile.inventory.get("bogfrog_card",0)),1,"the bogfrog card is in the inventory")
	check_eq(int(r.receipt.rewards.get("bogfrog_card",0)),1,"and in the receipt's rewards")
	check_eq(int(r.profile.last_rewards.get("bogfrog_card",0)),1,"and shown as a last reward")
	var again:=Rules.apply(p,kill_op(p.owner,hunt,3,1),"field_kill",{hunt=hunt,spawn=3,generation=1,species="bogfrog"})
	check(again.ok and Rules.canonical(again.receipt)==Rules.canonical(r.receipt),"the same defeat always rolls the same")
	var dry:=Rules.fresh("dropper")
	var plain:=visit_where(dry.owner,3,false)
	dry=field_begin(dry,plain).profile
	check(not kill(dry,plain,3).profile.inventory.has("bogfrog_card"),"most defeats drop no card")

func test_socketing_rules() -> void:
	var p:=craft(stocked(),"helm-1","bogfrog_helm")
	var helm:String=p.owner+":helm-1"
	check(not socket(p,"s0",helm,"bogfrog_card").ok and socket(p,"s0",helm,"bogfrog_card").reason=="card_missing","a card must be owned")
	p.inventory["bogfrog_card"]=1;p.inventory["bristleback_card"]=1
	check_eq(socket(p,"s1",helm,"bristleback_card").reason,"card_slot","a weapon card does not fit a helm")
	check_eq(socket(p,"s1",p.owner+":nothing","bogfrog_card").reason,"ownership","only owned items take cards")
	check_eq(socket(p,"s1",helm,"unknown_card").reason,"card_missing","unknown cards refused")
	var r:=socket(p,"s2",helm,"bogfrog_card")
	check(r.ok,"a fitting card is socketed")
	if not r.ok:return
	check_eq(r.profile.items[helm].card,"bogfrog_card","the helm holds the card")
	check(r.profile.inventory.has("bogfrog_card") and int(r.profile.inventory.bogfrog_card)==0,"the card is consumed by count, its key kept")
	check(Rules.valid(r.profile),"the profile stays valid")
	r.profile.inventory["bogfrog_card"]=1
	check_eq(socket(r.profile,"s3",helm,"bogfrog_card").reason,"socket_full","one card per item")
	var hunting:Dictionary=field_begin(r.profile,"busy").profile
	check_eq(socket(hunting,"s4",helm,"bogfrog_card").reason,"preparation_only","no socketing during a hunt")

func test_a_dropped_card_can_be_socketed_and_the_profile_stays_valid() -> void:
	var p:=craft(stocked("drop-socket"),"helm-1","bogfrog_helm")
	var hunt:=visit_where(p.owner,3,true)
	p=Dictionary(field_begin(p,hunt).profile)
	p=kill(p,hunt,3).profile
	p=Rules.apply(p,p.owner+":"+hunt+":finish","finish",{hunt=hunt,result="failed",ticks=60,roll=0,date=""}).profile
	check(p.active=="","the visit is closed")
	var r:=socket(p,"s1",p.owner+":helm-1","bogfrog_card")
	check(r.ok and Rules.valid(r.profile) and r.profile.last_rewards.has("bogfrog_card"),"socketing a just-dropped card keeps a valid profile")

func test_a_card_survives_an_upgrade() -> void:
	var p:=craft(stocked(),"w1","bristleback_sword_and_shield")
	var weapon:String=p.owner+":w1"
	p.inventory["bristleback_card"]=1
	p=socket(p,"s1",weapon,"bristleback_card").profile
	p=craft(p,"w2","bristleback_sword_and_shield_2",weapon)
	check_eq(p.items[p.owner+":w2"].card,"bristleback_card","the upgraded weapon keeps its card")
	check(not p.items.has(weapon),"the old item is replaced")

func test_card_effects_apply_with_their_item() -> void:
	var p:=stocked()
	for slot in ["helm","body","boots"]:
		p=craft(p,slot,"bogfrog_"+slot)
		p=Rules.apply(p,"eq-"+slot,"equip",{slot=slot,item=p.owner+":"+slot}).profile
	var plain:=Rules.resolve(p,"sword_and_shield")
	for slot in ["helm","body","boots"]:
		p.inventory["bogfrog_card"]=1
		p=socket(p,"s-"+slot,p.owner+":"+slot,"bogfrog_card").profile
	var carded:=Rules.resolve(p,"sword_and_shield")
	check_eq(int(carded.hunter_hp)-int(plain.hunter_hp),54,"three bogfrog cards stack: +54 health")
	p=craft(p,"w1","bristleback_sword_and_shield")
	p=Rules.apply(p,"eq-w","equip",{slot="weapon",item=p.owner+":w1"}).profile
	var before:=Rules.resolve(p,"sword_and_shield")
	p.inventory["bristleback_card"]=1
	p=socket(p,"s-w",p.owner+":w1","bristleback_card").profile
	var after:=Rules.resolve(p,"sword_and_shield")
	var base:float=float(Rules.resolve(Rules.fresh("x"),"sword_and_shield").chain[0].damage)
	check(absf(float(after.chain[0].damage)-float(before.chain[0].damage)-base*0.08)<0.001,"the weapon card adds 8% damage")
	check_eq(float(Rules.resolve(p,"aether_staff").chain[0].damage),float(Rules.resolve(Rules.fresh("y"),"aether_staff").chain[0].damage),"a sword card does nothing for the staff")
	var q:=craft(stocked("dodger"),"b","sporeling_boots")
	q=Rules.apply(q,"eq","equip",{slot="boots",item=q.owner+":b"}).profile
	var slow:=Rules.resolve(q,"sword_and_shield")
	q.inventory["sporeling_card"]=1
	q=socket(q,"s",q.owner+":b","sporeling_card").profile
	var quick:=Rules.resolve(q,"sword_and_shield")
	check(absf(float(slow.dodge.recharge)-float(quick.dodge.recharge)-minf(0.15,float(slow.dodge.recharge)-minf(0.6,float(slow.dodge.recharge))))<0.001,"the sporeling card shortens dodge recharge (floor 0.6 s)")

func test_schema_4_profiles_migrate_and_bad_cards_are_refused() -> void:
	var p:=craft(stocked("old"),"h","bogfrog_helm")
	var v4:Dictionary=p.duplicate(true)
	v4.schema=4
	for id in v4.items:v4.items[id].erase("card")
	var migrated:=Rules.migrate(v4)
	check(migrated.ok and migrated.profile.schema==5 and migrated.profile.items[p.owner+":h"].card=="","schema 4 gains empty sockets")
	var bad:Dictionary=p.duplicate(true)
	bad.items[p.owner+":h"].card="bristleback_card"
	check(not Rules.valid(bad),"a card in a slot it does not fit is invalid")
	bad.items[p.owner+":h"].card="made_up_card"
	check(not Rules.valid(bad),"an unknown card is invalid")
	check_eq(Content.card_for("moss_golem"),"","bosses drop no card")
