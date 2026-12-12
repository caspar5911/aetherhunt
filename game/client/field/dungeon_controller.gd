extends "res://client/field/field_controller.gd"
const DungeonSim:=preload("res://simulation/dungeon_sim.gd")

func setup(_monster_data:Dictionary,kit:Dictionary,the_hunter:Node3D,seed_value:int,the_world:RefCounted) -> void:
	world=the_world
	sim=DungeonSim.new(kit,world,seed_value)
	hunter=the_hunter
	hunter.combat=sim.hunters[HUNTER_ID]
	hunter.controller=self
