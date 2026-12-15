extends RefCounted
## Per-visit circuits use existing saved encounter nodes. Respawns count once; each field is independent.
const Field:=preload("res://content/field_content.gd")
const WORLDS:=[&"emerald_forest",&"ember_ridge"]
const BONUS_XP:={&"emerald_forest":60,&"ember_ridge":90}

static func world_for_spawn(spawn:int)->StringName:
	for world_id in WORLDS:
		for entry in Field.spawns_for(world_id):
			if int(entry.id)==spawn:return world_id
	return &""

static func progress(world_id:StringName,nodes:Dictionary)->Dictionary:
	var table:=Field.spawns_for(world_id)
	var cleared:=[]
	var rewards:={}
	for entry in table:
		if int(nodes.get(str(int(entry.id)),0))>0:cleared.append(int(entry.id))
		rewards[String(entry.species)+"_part"]=1
	return {cleared=cleared,have=cleared.size(),total=table.size(),complete=not table.is_empty() and cleared.size()==table.size(),
		xp=int(BONUS_XP.get(world_id,0)),rewards=rewards}
