extends RefCounted
## Cumulative experience and preparation-only specialization data. No IO and no mutable definition state.
const MAX_XP := 4500
const JOBS := {
	"sword_and_shield":[{id="guardian",name="Guardian",text="+12 maximum HP",hp=12.0},{id="duelist",name="Duelist",text="+10% basic damage",basic=1.1}],
	"aether_staff":[{id="arcanist",name="Arcanist",text="First skill cooldown -10%",cooldown=.9},{id="battlemage",name="Battlemage",text="+12 maximum HP",hp=12.0}],
	"marksman":[{id="ranger",name="Ranger",text="+10% basic damage",basic=1.1},{id="scout",name="Scout",text="Dodge recharge -0.1s",dodge=.1}],
	"crusher":[{id="breaker",name="Breaker",text="First skill stagger +20%",stagger=1.2},{id="juggernaut",name="Juggernaut",text="+12 maximum HP",hp=12.0}],
}

static func level(xp: int) -> int:
	return int(progress(xp).level)

static func progress(xp: int) -> Dictionary:
	var have := clampi(xp,0,MAX_XP)
	var current := 1
	while current<10 and have>=100*current:
		have-=100*current
		current+=1
	return {level=current,have=have if current<10 else 0,need=100*current if current<10 else 0}

static func job(weapon: String,id: String) -> Dictionary:
	for entry in JOBS.get(weapon,[]):
		if entry.id==id:return entry.duplicate(true)
	return {}

static func apply(kit: Dictionary,adventure: Dictionary,weapon: String) -> void:
	kit.hunter_hp+=3.0*(level(int(adventure.xp))-1)
	var selected := job(weapon,String(adventure.jobs.get(weapon,"")))
	kit.hunter_hp+=float(selected.get("hp",0))
	for move in kit.chain:move.damage*=float(selected.get("basic",1))
	kit.cleave.cooldown*=float(selected.get("cooldown",1))
	kit.cleave.stagger*=float(selected.get("stagger",1))
	kit.dodge.recharge=maxf(.6,float(kit.dodge.recharge)-float(selected.get("dodge",0)))
