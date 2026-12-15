extends "res://client/main.gd"
const ThemeKit:=preload("res://client/ui/theme_kit.gd")
## Town-to-field adventure: all creatures are real opponents; rewards wait for their saved receipts.
var enemy_views:Dictionary={}
const Content := preload("res://content/progression_content.gd")
var _awaiting_loot:Array=[]
var field_status:Control
var patrol_tracker:Control

func _create_controller() -> HuntController:
	return preload("res://client/field/field_controller.gd").new()

func _roaming_enabled() -> bool:return false

## Which ground this adventure runs on (the dungeon scene overrides it).
var field_world:="emerald_forest" # (the town picks the field: emerald_forest or ember_ridge)

func _configure() -> void:
	tier_id="field";species_id="bristleback";trial_id="";world_id=field_world

func _scene_path() -> String:return "res://client/field/field_scene.tscn"

func _ready() -> void:
	_configure()
	super._ready()
	if not is_instance_valid(controller):return
	var first_id:=int(controller.sim.spawn_table()[0].id)
	enemy_views[first_id]=monster_view
	monster_view.sim=controller.sim.creatures[first_id]
	_add_nameplate(monster_view)
	for id in controller.sim.creatures:
		if id!=first_id:_add_enemy(int(id))
	# (the base scene builds its first view from the visit's placeholder species; rebuild it when the field differs)
	if String(monster_view.definition.get("id",""))!=String(controller.sim.creatures[first_id].data.id):
		enemy_views.erase(first_id)
		monster_view.queue_free()
		_add_enemy(first_id)
		_sync_target()
	if is_instance_valid(coach):
		_safe_controls.erase(coach)
		coach.queue_free();coach=null
	_target_ring.scale=Vector3.ONE*.55
	field_status=preload("res://client/field/field_status.gd").new()
	field_status.name="FieldStatus"
	field_status.progression=progression
	field_status.weapon=weapon_id
	field_status.entry_level=preload("res://content/adventure_growth.gd").level(int(progression.profile.adventure.xp))
	field_status.ground_name=String(preload("res://content/worlds.gd").NAMES.get(StringName(world_id),"Emerald Forest"))
	get_node("UI").add_child(field_status)
	_safe_controls.append(field_status)
	if not preload("res://content/field_content.gd").spawns_for(StringName(world_id)).is_empty():
		patrol_tracker=preload("res://client/field/patrol_tracker.gd").new()
		patrol_tracker.name="PatrolTracker";patrol_tracker.source=_patrol_data
		get_node("UI").add_child(patrol_tracker)
		_safe_controls.append(patrol_tracker)
	controller.target_changed.connect(_sync_target)
	_sync_target()
	_sync_safe_ui()

func _patrol_data()->Dictionary:
	var encounters:=[]
	for id in controller.sim.creatures:
		var foe:RefCounted=controller.sim.creatures[id]
		encounters.append({id=int(id),name=String(foe.data.name),pos=foe.pos,alive=foe.state!=&"dead"})
	return {world=world_id,nodes=progression.profile.hunts.get(progression.hunt,{}).get("nodes",{}),
		pos=Vector2(hunter.global_position.x,hunter.global_position.z),encounters=encounters,saving=not progression.pending.is_empty()}

func _add_enemy(id:int)->void:
	var view:=BristlebackView.new()
	view.name="FieldCreature%d" % id
	view.sim=controller.sim.creatures[id]
	view.definition=view.sim.data
	view.position=Vector3(view.sim.pos.x,0,view.sim.pos.y)
	add_child(view)
	_add_nameplate(view)
	enemy_views[id]=view

const PLATE_RANGE:=14.0
const PLATE_HEIGHT:=3.6
const PlateLayout:=preload("res://client/field/nameplate_layout.gd")

## Lifts overlapping nameplates apart on screen (the target keeps its place, nearer monsters come next).
func _stack_nameplates()->void:
	var cam:=get_viewport().get_camera_3d()
	if cam==null:return
	var plates:=[]
	var labels:={}
	for id in enemy_views:
		var view:Node3D=enemy_views[id]
		if not is_instance_valid(view):continue
		var label:Label3D=view.get_node_or_null("Nameplate")
		if label==null:continue
		label.position.y=PLATE_HEIGHT
		var base:=view.global_position+Vector3(0,PLATE_HEIGHT,0)
		if not label.visible or cam.is_position_behind(base):continue
		var at:=cam.unproject_position(base)
		var width:=label.text.length()*9.6+12.0 # (screen pixels: measured from the 22 px plate in a 720 p capture)
		labels[id]=label
		plates.append({id=id,rect=Rect2(at-Vector2(width*.5,12.0),Vector2(width,24.0)),
			priority=-1.0 if view==monster_view else view.global_position.distance_to(hunter.global_position)})
	var lifts:=PlateLayout.stack(plates)
	for id in labels:
		var lift:float=lifts.get(id,0.0)
		if lift<=0.0:continue
		# (screen pixels to metres at the plate: how far one metre up moves it on screen)
		var base:Vector3=enemy_views[id].global_position+Vector3(0,PLATE_HEIGHT,0)
		var per_metre:=cam.unproject_position(base).distance_to(cam.unproject_position(base+cam.global_transform.basis.y))
		if per_metre>0.5:labels[id].position.y=PLATE_HEIGHT+lift/per_metre

func _add_nameplate(view:Node3D)->void:
	var label:=Label3D.new()
	label.name="Nameplate"
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test=true;label.fixed_size=true;label.pixel_size=.0011
	label.font_size=22;label.outline_size=8
	label.position.y=PLATE_HEIGHT
	view.add_child(label)

func _sync_target()->void:
	if not is_instance_valid(controller) or not is_instance_valid(camera):return
	var id:int=controller.sim.selected_id
	var view:Node3D=enemy_views.get(id)
	if view==null or view.sim.state==&"dead":
		hunter.target=null;camera.target=null;_pointer.hide();hunter.approach=false
		return
	monster_view=view
	hunter.target=view
	camera.target=view if hunter.global_position.distance_to(view.global_position)<14.0 else null
	fx.monster_view=view
	_pointer.set("monster_view",view)
	_pointer.set("monster_name",String(view.sim.data.name))
	_pointer.show()
	var portrait_path:="res://assets/ui/portraits/"+String(view.sim.data.id)+".png"
	hud.set("_portrait",load(portrait_path) if ResourceLoader.exists(portrait_path) else null)

func _on_sim_event(event:Dictionary)->void:
	if progression!=null:progression.observe(event,controller.sim.tick)
	if event.type==&"refused" and int(event.get("hunter",-1))==1 and touch!=null:touch.deny(StringName(event.get("action",&"")))
	if event.type in HUNTER_EVENTS:hunter.on_sim_event(event)
	var view:Node3D=enemy_views.get(int(event.get("spawn",0)),monster_view)
	if is_instance_valid(view):
		view.on_sim_event(event,controller.sim.tick)
		fx.monster_view=view
	fx.on_sim_event(event)
	if is_instance_valid(ability_view):ability_view.on_sim_event(event)
	if event.type==&"monster_dead" and is_instance_valid(view):
		view.set_deferred("collision_layer",0)
		view.set_deferred("collision_mask",0)
	if event.type==&"field_kill":
		var foe:RefCounted=controller.sim.creatures[event.spawn]
		_awaiting_loot.append({spawn=int(event.spawn),generation=int(event.generation),species=String(event.species),at=Vector3(foe.pos.x,0,foe.pos.y)})
	if event.type==&"hunt_over":
		Controls.release_all();touch.set_process_input(false);touch.hide()
		if sound!=null:sound.play("lost")

func _process(delta:float)->void:
	if not is_instance_valid(controller):return
	# The aimed-skill Cancel target uses this same screen space, including above the patrol on short screens.
	var show_information:=Controls.aiming.is_empty()
	if is_instance_valid(field_status):field_status.visible=show_information
	if is_instance_valid(patrol_tracker):patrol_tracker.visible=show_information
	for id in controller.sim.creatures:
		var view:Node3D=enemy_views.get(id)
		if view==null or view.sim!=controller.sim.creatures[id]:
			if is_instance_valid(view):view.queue_free()
			_add_enemy(int(id))
	controller.sim.choose_target(Vector2(hunter.global_position.x,hunter.global_position.z))
	_sync_target()
	for view in enemy_views.values():
		if view!=monster_view:view.sync(controller.sim.tick,delta)
		var label:Label3D=view.get_node("Nameplate")
		# (only the target and monsters near the hunter show a plate: a crowd of plates hides the fight)
		label.visible=view.sim.state!=&"dead" and (view==monster_view or view.global_position.distance_to(hunter.global_position)<PLATE_RANGE)
		label.text="%s  %d / %d" % [view.sim.data.name,ceili(view.sim.hp),ceili(view.sim.max_hp)]
		label.modulate=ThemeKit.GOLD if view==monster_view else Color("b5d8c7")
	_stack_nameplates()
	super._process(delta)
	if progression==null:return
	var record:Dictionary=progression.profile.hunts.get(progression.hunt,{})
	for entry in _awaiting_loot.duplicate():
		if int(record.get("nodes",{}).get(str(entry.spawn),0))<int(entry.generation):continue
		# (a monster card is rare: the saved receipt of this exact defeat says whether it dropped)
		var op:="%s:%s:kill:%d:%d" % [progression.profile.owner,progression.hunt,int(entry.spawn),int(entry.generation)]
		show_saved_defeat(entry,progression.profile.ledger.get(op,{}).get("receipt",{}).get("rewards",{}))
		_awaiting_loot.erase(entry)

## Shows a saved ordinary defeat: its loot pile, its experience and, when the receipt holds one, the card.
## Returns the dropped items shown.
func show_saved_defeat(entry:Dictionary,rewards:Dictionary)->Dictionary:
	var drops:Dictionary=rewards.duplicate(true)
	var card:=Content.card_for(String(entry.species))
	if card!="" and int(rewards.get(card,0))>0:
		drops[card]=1
		fx._banner(entry.at+Vector3(0,3,0),Content.CARDS[card].name.to_upper()+"!",Color("f2d16b"))
		if sound!=null:sound.play("rare")
		print("CARD_DROP ",card)
	loot.spawn(entry.at,drops,false)
	var xp:=int(preload("res://content/field_content.gd").spawn(int(entry.spawn)).get("xp",20)) if tier_id=="field" else 20
	var patrol:=preload("res://content/field_patrol.gd").progress(StringName(world_id),{})
	if not patrol.rewards.is_empty() and patrol.rewards.keys().all(func(material):return int(rewards.get(material,0))>0):
		xp+=int(patrol.xp)
		fx._banner(hunter.global_position+Vector3(0,3.4,0),"PATROL COMPLETE!  Crafting parts earned",ThemeKit.GOLD)
		if sound!=null:sound.play("rare")
	fx._banner(entry.at+Vector3(0,2,0),"+%d EXP" % xp,ThemeKit.GOLD)
	return drops

func restart()->void:
	if not _prepare_departure():return
	var fresh:Node3D=load(_scene_path()).instantiate()
	fresh.weapon_id=weapon_id;fresh.progress_path=progress_path;fresh.seed_value=seed_value
	if "field_world" in fresh:fresh.field_world=field_world
	var parent:=get_parent()
	Controls.release_all();queue_free();parent.add_child.call_deferred(fresh)

func return_to_selection(focus_upgrades:bool=false)->void:
	tier_id=""
	super.return_to_selection(focus_upgrades)

func _debrief_report()->Dictionary:
	return {outcome="failed",species="bristleback",monster_name="Field adventure",ground_name=String(preload("res://content/worlds.gd").NAMES.get(StringName(world_id),"Emerald Forest")),ticks=controller.sim.tick,parts=[],faints=controller.sim.faints,rewards={},practice=false,saving=progression!=null and not progression.pending.is_empty(),collecting=false,next_name="",chain=0,next_text="Your saved experience and materials are kept. Return to town to train or upgrade."}

func _update_safe_clearance()->void:
	super._update_safe_clearance()
	var top:float=patrol_tracker.panel_rect().end.y+8.0 if is_instance_valid(patrol_tracker) else 164.0
	if is_instance_valid(camera):camera.hud_top_clearance=_safe_rect.position.y+top
	if is_instance_valid(_pointer):_pointer.set("top_clearance",top)
