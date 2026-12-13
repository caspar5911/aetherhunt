extends "res://simulation/field_sim.gd"
## Thornveil Barrow: ordinary spawns never return during a visit; clearing all of them wakes the
## Barrow Warden. Defeating the Warden wins the visit. Ordinary defeats still settle as field_kill events.
const Dungeon := preload("res://content/dungeon_content.gd")
var boss_awake:=false

func spawn_table() -> Array:return Dungeon.SPAWNS
func spawn_entry(id:int) -> Dictionary:return Dungeon.spawn(id)
func respawn_ticks() -> int:return -1
func navigation_entries() -> Array:return super()+[Dungeon.spawn(Dungeon.BOSS_SPAWN)]

func boss() -> RefCounted:return creatures.get(Dungeon.BOSS_SPAWN)

func ordinary_left() -> int:
	var count:=0
	for entry in Dungeon.SPAWNS:
		if not defeated.has(entry.id):count+=1
	return count

func victory(_events:Array) -> bool:
	return boss_awake and boss()!=null and boss().state==&"dead"

func step(inputs:Dictionary) -> Array:
	if result!=&"":return []
	var events:Array=super.step(inputs)
	var routed:=[]
	for event in events:
		# The Warden's defeat is the visit's win, never an ordinary kill reward.
		if event.type==&"field_kill" and int(event.spawn)==Dungeon.BOSS_SPAWN:continue
		routed.append(event)
	if not boss_awake and result==&"" and ordinary_left()==0:
		boss_awake=true
		generations[Dungeon.BOSS_SPAWN]=1
		creatures[Dungeon.BOSS_SPAWN]=_spawn(Dungeon.spawn(Dungeon.BOSS_SPAWN))
		routed.append({type=&"boss_awakened",spawn=Dungeon.BOSS_SPAWN,generation=1,species=Dungeon.BOSS_SPECIES})
	return routed
