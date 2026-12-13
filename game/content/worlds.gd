extends RefCounted
## The hunting grounds by id. The client and the authority build the same world from the id alone (snapshots carry
## the id, never geometry), so they always agree on walls.

const WorldRules := preload("res://simulation/world_rules.gd")
const Clearing := preload("res://simulation/world_clearing.gd")
const Forest := preload("res://simulation/world_forest.gd")
const EmeraldForest := preload("res://content/emerald_forest.gd")
const ThornveilBarrow := preload("res://content/thornveil_barrow.gd")
const EmberRidge := preload("res://content/ember_ridge.gd")

const IDS: Array[StringName] = [&"clearing", &"emerald_forest", &"thornveil_barrow", &"ember_ridge"]
const NAMES := {&"clearing": "Training clearing", &"emerald_forest": "Emerald Forest", &"thornveil_barrow": "Thornveil Barrow", &"ember_ridge": "Ember Ridge"}


static func make(world_id: StringName) -> RefCounted:
	match world_id:
		&"clearing":
			return Clearing.new(24.0, WorldRules.clearing_layout().rocks)
		&"emerald_forest":
			return Forest.new(EmeraldForest.DEF)
		&"thornveil_barrow":
			return Forest.new(ThornveilBarrow.DEF)
		&"ember_ridge":
			return Forest.new(EmberRidge.DEF)
	return null
