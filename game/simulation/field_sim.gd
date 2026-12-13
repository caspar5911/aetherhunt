extends "res://simulation/hunt_sim.gd"
## A freely explored field. All six monsters share one combat clock and the same hunter state.
const Field := preload("res://content/field_content.gd")
const Registry := preload("res://content/content_registry.gd")
var creatures := {}
var generations := {}
var dead_until := {}
var defeated := {} # (spawns that stay down for the rest of the visit)
var world:RefCounted
var selected_id:=1
var _seed:int

func _init(kit:Dictionary,the_world:RefCounted,seed_value:int,hunter_ids:Array=[1]) -> void:
	var first:Dictionary=spawn_entry(int(spawn_table()[0].id))
	super(Registry.monster(first.species,String(first.tier)),kit,hunter_ids,seed_value,first.pos)
	world=the_world
	_seed=seed_value
	camp=world.camp
	for entry in spawn_table():
		generations[entry.id]=1
		creatures[entry.id]=_spawn(spawn_entry(int(entry.id)))
	monster=creatures[int(spawn_table()[0].id)]
	# Build each creature size's path grid now, not on the first chase (that once stalled the authority's first
	# active tick for ~160 ms, so an input arriving then waited for it).
	if world.has_method("prewarm_navigation"):
		for entry in navigation_entries():
			world.prewarm_navigation(float(Registry.monster(entry.species,String(entry.tier)).body_radius))

## Every creature that can walk this ground during a visit (a dungeon adds the one that appears later).
func navigation_entries() -> Array:
	return spawn_table().map(func(entry):return spawn_entry(int(entry.id)))

## The ordinary spawns of this ground (a dungeon overrides these three).
func spawn_table() -> Array:
	var table:=Field.spawns_for(StringName(world.id)) if world!=null else []
	return table if not table.is_empty() else Field.SPAWNS
func spawn_entry(id:int) -> Dictionary:
	var entry:=Field.spawn(id)
	if not entry.is_empty():entry.tier="field"
	return entry
## Ticks until a defeated creature returns; negative = never during this visit.
func respawn_ticks() -> int:return Field.RESPAWN_TICKS

func _spawn(entry:Dictionary) -> RefCounted:
	var foe:=MonsterSim.new(Registry.monster(entry.species,String(entry.tier)),_seed+int(entry.id)*71+int(generations[entry.id]),entry.pos)
	foe.entity_id=int(entry.id)
	foe.world=world
	var scale:float=1.0+0.7*(maxi(1,party_peak)-1)
	foe.hp*=scale;foe.max_hp*=scale;foe.stagger_threshold*=scale
	return foe

func opponents() -> Array:
	# Called during base construction before this field's catalogue exists.
	return creatures.values() if not creatures.is_empty() else [monster]

func monster_event(event:Dictionary,foe:RefCounted) -> Dictionary:
	var tagged:=event.duplicate(true)
	tagged.spawn=foe.entity_id
	tagged.generation=int(generations.get(foe.entity_id,1))
	tagged.species=String(foe.data.id)
	return tagged

func victory(_events:Array) -> bool:
	return false

func choose_target(at:Vector2) -> void:
	var nearest:=INF
	selected_id=0
	for id in creatures:
		var foe:RefCounted=creatures[id]
		if foe.state==&"dead":continue
		var distance:float=at.distance_squared_to(foe.pos)
		if distance<nearest:
			nearest=distance
			selected_id=int(id)
	if selected_id!=0:monster=creatures[selected_id]

func target_for(hunter:RefCounted)->RefCounted:
	var target:RefCounted=monster
	var nearest:=INF
	for foe in creatures.values():
		if foe.state==&"dead":continue
		var distance:float=hunter.pos.distance_squared_to(foe.pos)
		if distance<nearest:
			nearest=distance;target=foe
	return target

func step(inputs:Dictionary) -> Array:
	if result!=&"":return []
	for id in dead_until.keys():
		if tick>=int(dead_until[id]):
			generations[id]=int(generations[id])+1
			creatures[id]=_spawn(spawn_entry(int(id)))
			dead_until.erase(id)
			surge_states.erase(id)
	if not hunters.is_empty():
		var first:int=hunters.keys()[0]
		choose_target(inputs.get(first,{}).get("pos",hunters[first].pos))
	var events:Array=super.step(inputs)
	var routed:=[]
	for event in events:
		routed.append(event)
		if event.type==&"monster_dead" and not dead_until.has(event.spawn) and not defeated.has(event.spawn):
			if respawn_ticks()>=0:dead_until[event.spawn]=tick+respawn_ticks()
			else:defeated[event.spawn]=true
			var kill:Dictionary=event.duplicate()
			kill.type=&"field_kill"
			routed.append(kill) # Settle each defeat before any same-tick terminal hunt_over closes its scope.
	return routed
