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
	check_eq(Content.card_for("no_such_species"),"","unknown species have no card")

func test_a_visit_salt_hides_the_roll_from_anyone_who_knows_the_hunt_name() -> void:
	var p:=Rules.fresh("salted")
	var begun:=Rules.apply(p,"salted:s1:begin","begin",{hunt="s1",monster="s1:monster-1",species="bristleback",weapon="sword_and_shield",tier="field",trial="",salt="9f3a"})
	check(begun.ok and begun.profile.hunts.s1.salt=="9f3a","the visit records its salt")
	var op:=kill_op("salted","s1",3,1)
	var r:=kill(begun.profile,"s1",3)
	var dropped:=int(r.profile.inventory.get("bogfrog_card",0))>0
	check_eq(dropped,Rules.card_roll(op+"9f3a")<Content.CARD_PERCENT,"the drop follows the salted roll")
	check(not Rules.apply(p,"salted:s2:begin","begin",{hunt="s2",monster="s2:monster-1",species="bristleback",weapon="sword_and_shield",tier="field",trial="",salt="x".repeat(65)}).ok,"an oversized salt is refused")
	var progression:=preload("res://network/hunt_progression.gd")
	var salts:={}
	for i in 3:
		var payload:Dictionary=progression.begin_payload("solo:h%d" % i,"bristleback","sword_and_shield","field","")
		salts[String(payload.salt)]=true
		check(String(payload.salt).length()>=16,"each visit gets a long random salt")
	check_eq(salts.size(),3,"salts differ per visit")
	var legacy:=Rules.fresh("legacy")
	legacy=Rules.apply(legacy,"legacy:old:begin","begin",{hunt="old",monster="old:monster-1",species="bristleback",weapon="sword_and_shield",tier="field",trial=""}).profile
	legacy.hunts.old.erase("salt")
	var migrated:=Rules.migrate(legacy)
	check(migrated.ok and migrated.profile.hunts.old.salt=="","a saved visit from before salts reads as unsalted")

func test_the_roll_matches_its_documented_definition() -> void:
	# (fixed vectors: SHA-256 hex, first 8 digits as an integer, mod 100; tools/test_party_barrow.py checks saved
	# online drops with the same definition, so the two must agree)
	check_eq(Rules.card_roll("a:b:kill:3:1"),41,"vector 1")
	check_eq(Rules.card_roll("barrow-0:party-barrow-trusted-1:kill:7:100ff"),88,"vector 2")
	check_eq(Rules.card_roll("x"),86,"vector 3")

func boss_win(p:Dictionary,hunt:String,species:String,salt:String,tier:String="") -> Dictionary:
	var b:=Rules.apply(p,"%s:%s:begin" % [p.owner,hunt],"begin",{hunt=hunt,monster=hunt+":monster-1",species=species,weapon="sword_and_shield",tier=tier,trial="",salt=salt})
	if not b.ok:return b
	return Rules.apply(b.profile,"%s:%s:finish" % [p.owner,hunt],"finish",{hunt=hunt,result="won",ticks=900,roll=5,date=""})

## A salt whose boss win drops (or not) for this owner and hunt.
func boss_salt(owner:String,hunt:String,drop:bool) -> String:
	for i in 5000:
		var salt:="s%d" % i
		if (Rules.card_roll("%s:%s:finish" % [owner,hunt]+salt)<Content.BOSS_CARD_PERCENT)==drop:return salt
	return ""

func test_boss_wins_can_drop_the_boss_card() -> void:
	for species in ["gloomling","emberwing","moss_golem","bristleback"]:
		var card:=Content.card_for(species)
		check(card!="","%s has a card" % species)
		var p:=Rules.fresh("boss-"+species);p.wins=10;p.rank=2
		var won:=boss_win(p,"b1",species,boss_salt(p.owner,"b1",true))
		check(won.ok and int(won.profile.inventory.get(card,0))==1 and int(won.receipt.rewards.get(card,0))==1,"a lucky %s win drops its card" % species)
		var plain:=boss_win(p,"b1",species,boss_salt(p.owner,"b1",false))
		check(plain.ok and not plain.profile.inventory.has(card),"an unlucky %s win drops none" % species)
	var p:=Rules.fresh("loser");p.wins=10;p.rank=2
	var b:=Rules.apply(p,"loser:l:begin","begin",{hunt="l",monster="l:monster-1",species="gloomling",weapon="sword_and_shield",tier="",trial="",salt=boss_salt("loser","l",true)})
	var lost:=Rules.apply(b.profile,"loser:l:finish","finish",{hunt="l",result="failed",ticks=900,roll=5,date=""})
	check(lost.ok and not lost.profile.inventory.has("gloomling_card"),"a failed hunt drops no card")
	var rate:=0
	for i in 2000:rate+=int(Rules.card_roll("o:h%d:finish" % i)<Content.BOSS_CARD_PERCENT)
	check(rate>140 and rate<260,"about 10%% of boss wins drop a card (%d of 2000)" % rate)

func test_boss_cards_fit_and_work() -> void:
	var p:=stocked("bosscards")
	for species in ["gloomling","emberwing","moss_golem"]:
		p.inventory[species+"_common"]=20;p.inventory[species+"_part"]=10;p.inventory[species+"_rare"]=5
	p.wins=10;p.rank=2
	p=craft(p,"boots","gloomling_boots");p=craft(p,"body","moss_golem_body");p=craft(p,"w","bristleback_sword_and_shield")
	for e in [["weapon","w"],["boots","boots"],["body","body"]]:
		p=Rules.apply(p,"eq-"+e[0],"equip",{slot=e[0],item=p.owner+":"+e[1]}).profile
	var before:=Rules.resolve(p,"sword_and_shield")
	p.inventory["gloomling_card"]=1;p.inventory["emberwing_card"]=1;p.inventory["moss_golem_card"]=1
	check_eq(socket(p,"x",p.owner+":w","gloomling_card").reason,"card_slot","the gloomling card is for boots")
	p=socket(p,"s1",p.owner+":boots","gloomling_card").profile
	p=socket(p,"s2",p.owner+":w","emberwing_card").profile
	p=socket(p,"s3",p.owner+":body","moss_golem_card").profile
	check(Rules.valid(p),"all three socketed")
	var after:=Rules.resolve(p,"sword_and_shield")
	check(absf(float(after.speed_scale)-float(before.speed_scale)*1.06)<0.001,"gloomling card: +6% move speed")
	check(absf(float(after.ultimate.per_damage)-float(before.ultimate.per_damage)*1.2)<0.0001,"emberwing card: ultimate charges 20% faster")
	check_eq(int(after.hunter_hp)-int(before.hunter_hp),36,"moss golem card: +36 health")

func test_a_begin_retry_must_resend_its_payload() -> void:
	# (salts are random per call: every retry path resends the queued payload; a second begin_payload is a new
	# operation body, so the same op id refuses it instead of silently re-rolling the visit's cards)
	var Hunt:=preload("res://network/hunt_progression.gd")
	var p:=Rules.fresh("retry")
	var payload:Dictionary=Hunt.begin_payload("retry:v","bristleback","sword_and_shield","field","")
	var first:=Rules.apply(p,"retry:v:begin","begin",payload)
	check(first.ok,"begin saved")
	var again:=Rules.apply(first.profile,"retry:v:begin","begin",payload)
	check(again.ok and again.retry,"the same payload is an exact retry")
	var fresh_salt:=Rules.apply(first.profile,"retry:v:begin","begin",Hunt.begin_payload("retry:v","bristleback","sword_and_shield","field",""))
	check(not fresh_salt.ok and fresh_salt.reason=="operation_conflict","a new salt for the same begin is refused")
