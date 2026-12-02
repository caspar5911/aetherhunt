extends RefCounted
## Today's Trial: a date-seeded hunt modifier — the daily reason to come back. A fiercer version
## of any monster that pays extra loot on a win. Sim-pure: each trial overrides monster fields;
## the reducer pays the loot bonus. The client shows which trial today brings.

const MODIFIERS := {
	# (a faster monster: it closes distance sooner and rages sooner — dodge timing matters)
	swift = {name = "Swift Prey", text = "The monster moves and rages 20% faster", loot_text = "+2 common materials on a win",
		speed = 1.2, loot = {"commons": 2}},
	# (a tougher monster: more health, harder to stagger)
	armored = {name = "Armored Prey", text = "The monster has 15% more health and resists staggering", loot_text = "+1 rare material on a win",
		hp = 1.15, stagger = 1.5, loot = {"rares": 1}},
	# (a wary monster: it notices you from much farther away — approach matters)
	sly = {name = "Wary Prey", text = "The monster spots you from far away", loot_text = "+1 monster part on a win",
		notice = 1.6, loot = {"parts": 1}},
}


## Today's trial id, from a "YYYY-MM-DD" date string (deterministic; the same day is the same trial everywhere).
static func for_date(date: String) -> String:
	var ids: Array = MODIFIERS.keys()
	ids.sort()
	var h: int = date.hash()
	return ids[h % ids.size()]


## A monster's data under a trial: multiplier overrides on the tuning fields.
static func apply(data: Dictionary, trial: String) -> Dictionary:
	if trial.is_empty() or not MODIFIERS.has(trial):
		return data
	var m: Dictionary = MODIFIERS[trial]
	var d: Dictionary = data.duplicate(true)
	if m.has("speed"):
		d.walk_speed = float(d.walk_speed) * float(m.speed)
		d.rage_speed = float(d.rage_speed) * float(m.speed)
	if m.has("hp"):
		d.hp = int(ceil(float(d.hp) * float(m.hp)))
	if m.has("stagger"):
		d.stagger_threshold = float(d.stagger_threshold) * float(m.stagger)
	if m.has("notice"):
		d.notice_range = float(d.notice_range) * float(m.notice)
		d.aware_range = float(d.aware_range) * minf(float(m.notice), 1.4) # (a wary monster still stays aware once hit)
	return d
