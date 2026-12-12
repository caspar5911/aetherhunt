extends "res://client/field/field_scene.gd"
## Thornveil Barrow: clear two chambers of Barrow monsters, wake the Warden, defeat it, return to town.
const Dungeon:=preload("res://content/dungeon_content.gd")
var _cleared_banner:=false

func _configure() -> void:
	tier_id=Dungeon.BOSS_TIER;species_id=Dungeon.BOSS_SPECIES;trial_id="";world_id=String(Dungeon.WORLD)

func _scene_path() -> String:return "res://client/field/dungeon_scene.tscn"

func _ready() -> void:
	super._ready()
	if not is_instance_valid(controller):return
	# The base scene builds its first view from the visit's boss species; the first barrow spawn is ordinary.
	var first:Node3D=enemy_views.get(1)
	if first!=null and String(first.definition.get("id",""))!=String(controller.sim.creatures[1].data.id):
		enemy_views.erase(1)
		first.queue_free()
		_add_enemy(1)
		_sync_target()
	field_status.ground_name=Dungeon.NAME
	field_status.objective=func()->String:
		if controller.sim.boss_awake:return "Defeat the Warden"
		return "Barrow monsters left: %d" % controller.sim.ordinary_left()

func _create_controller() -> HuntController:
	return preload("res://client/field/dungeon_controller.gd").new()

func _on_sim_event(event:Dictionary)->void:
	super._on_sim_event(event)
	if event.type==&"boss_awakened":
		var at:=Vector3(Dungeon.BOSS_POS.x,0,Dungeon.BOSS_POS.y)
		fx._banner(at+Vector3(0,4,0),"The Warden awakens!",ThemeKit.GOLD)
		if sound!=null:sound.play("roar",0.0)
	if event.type==&"hunt_over" and String(event.get("result",""))=="won" and not _cleared_banner:
		_cleared_banner=true
		fx._banner(hunter.global_position+Vector3(0,3,0),"Barrow cleared!  +%d EXP" % (40+Dungeon.CLEAR_XP),ThemeKit.GOLD)

func _debrief_report()->Dictionary:
	var won:bool=controller.sim.result==&"won"
	var rewards:Dictionary={}
	if progression!=null and won:rewards=progression.profile.get("last_rewards",{}).duplicate()
	var left:int=controller.sim.ordinary_left()
	return {outcome="won" if won else "failed",species=Dungeon.BOSS_SPECIES,monster_name="Barrow Warden",ground_name=Dungeon.NAME,
		ticks=controller.sim.tick,parts=controller.sim.boss().broken.keys() if controller.sim.boss()!=null else [],faints=controller.sim.faints,
		rewards=rewards,practice=false,saving=progression!=null and not progression.pending.is_empty(),collecting=false,next_name="",chain=0,
		next_text="The barrow is cleared. Your rewards are saved; return to town to upgrade." if won else
			("Saved experience and materials are kept. %d Barrow monsters remained." % left if left>0 else "The Warden still stands. Saved experience and materials are kept.")}
