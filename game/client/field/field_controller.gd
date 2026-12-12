extends "res://client/hunt/hunt_controller.gd"
const FieldSim:=preload("res://simulation/field_sim.gd")
signal target_changed

func setup(_monster_data:Dictionary,kit:Dictionary,the_hunter:Node3D,seed_value:int,the_world:RefCounted) -> void:
	world=the_world
	sim=FieldSim.new(kit,world,seed_value)
	hunter=the_hunter
	hunter.combat=sim.hunters[HUNTER_ID]
	hunter.controller=self

func _physics_process(delta:float) -> void:
	if sim==null:return
	var old:int=sim.selected_id
	sim.choose_target(Vector2(hunter.global_position.x,hunter.global_position.z))
	if old!=int(sim.selected_id):target_changed.emit()
	super._physics_process(delta)
