extends "res://simulation/monster_sim.gd"
## Read model compatibility with existing original creature views. Never stepped.
var wire_shape:Dictionary={}
var wire_rage:=false

func attack_shape(_name:StringName=attack)->Dictionary:return wire_shape
func is_enraged(_tick:int)->bool:return wire_rage
