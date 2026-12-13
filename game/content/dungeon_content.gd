extends RefCounted
## Thornveil Barrow: the first dungeon (docs/superpowers/specs/2026-12-13-thornveil-barrow-dungeon-design.md).
## Two chambers of tougher ordinary monsters that never respawn during a visit; clearing them wakes the
## Barrow Warden in the Sanctum. All numbers are first-playtest hypotheses.
const Field := preload("res://content/field_content.gd")
const WORLD := &"thornveil_barrow"
const NAME := "Thornveil Barrow"
const BOSS_SPECIES := "moss_golem"
const BOSS_TIER := "dungeon"
const ORDINARY_TIER := "barrow"
const BOSS_SPAWN := 100
const BOSS_POS := Vector2(0,-52)
const MIN_LEVEL := 3
const CLEAR_XP := 60
const HP := 140.0
const DAMAGE := 0.45 # (of the species' base attack damage; field variants use 0.35)
const SPAWNS := [
	{id=1,species="bristleback",pos=Vector2(-5,13)},
	{id=2,species="bogfrog",pos=Vector2(5,9)},
	{id=3,species="sporeling",pos=Vector2(0,3)},
	{id=4,species="bristleback",pos=Vector2(6,15)},
	{id=5,species="bogfrog",pos=Vector2(-11,-18)},
	{id=6,species="sporeling",pos=Vector2(-2,-27)},
	{id=7,species="bristleback",pos=Vector2(-12,-28)},
	{id=8,species="sporeling",pos=Vector2(2,-17)},
	{id=9,species="bogfrog",pos=Vector2(-6,-22)},
]

static func spawn(id: int) -> Dictionary:
	if id==BOSS_SPAWN:return {id=BOSS_SPAWN,species=BOSS_SPECIES,pos=BOSS_POS,tier=BOSS_TIER}
	for entry in SPAWNS:
		if int(entry.id)==id:
			var out:Dictionary=entry.duplicate(true)
			out.tier=ORDINARY_TIER
			return out
	return {}

## The Barrow variant of an ordinary species: field geometry, tougher and harder-hitting.
static func apply(base: Dictionary) -> Dictionary:
	var out:=Field.apply(base)
	if out.is_empty():return {}
	out.name="Barrow "+String(out.name)
	out.tier=ORDINARY_TIER
	out.hp=HP
	for attack in out.attacks.values():
		attack.damage=float(attack.damage)*DAMAGE/0.35
	return out
