extends "res://simulation/hunt_sim.gd"
## A freely explored field. All six monsters share one combat clock and the same hunter state.
const Field := preload("res://content/field_content.gd")
const Registry := preload("res://content/content_registry.gd")
var creatures := {}
var generations := {}
var dead_until := {}
var world:RefCounted
var selected_id:=1
var _seed:int

func _init(kit:Dictionary,the_world:RefCounted,seed_value:int,hunter_ids:Array=[1]) -> void:
	super(Registry.monster("bristleback","field"),kit,hunter_ids,seed_value,Field.SPAWNS[0].pos)
	world=the_world
	_seed=seed_value
	camp=world.camp
	for entry in Field.SPAWNS:
		generations[entry.id]=1
		creatures[entry.id]=_spawn(entry)
	monster=creatures[1]

func _spawn(entry:Dictionary) -> RefCounted:
	var foe:=MonsterSim.new(Registry.monster(entry.species,"field"),_seed+int(entry.id)*71+int(generations[entry.id]),entry.pos)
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
			creatures[id]=_spawn(Field.spawn(int(id)))
			dead_until.erase(id)
			surge_states.erase(id)
	if not hunters.is_empty():
		var first:int=hunters.keys()[0]
		choose_target(inputs.get(first,{}).get("pos",hunters[first].pos))
	var events:Array=super.step(inputs)
	var routed:=[]
	for event in events:
		routed.append(event)
		if event.type==&"monster_dead" and not dead_until.has(event.spawn):
			dead_until[event.spawn]=tick+Field.RESPAWN_TICKS
			var kill:Dictionary=event.duplicate()
			kill.type=&"field_kill"
			routed.append(kill) # Settle each defeat before any same-tick terminal hunt_over closes its scope.
	return routed
