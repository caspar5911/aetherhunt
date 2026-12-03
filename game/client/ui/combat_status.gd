extends RefCounted
## Read-only presentation snapshots. Damage, thresholds and breaks remain simulation-owned.
static func monster_fraction(monster: RefCounted) -> float:
 return clampf(monster.hp/maxf(float(monster.max_hp),1.0),0.0,1.0)
static func parts(monster: RefCounted) -> Array:
 var rows: Array=[]
 for part in monster.data.parts:
  if float(part.break_damage)<=0:continue
  var broken: bool=monster.broken.has(part.id)
  rows.append({id=part.id,label=String(part.id).replace("_"," ").capitalize(),broken=broken,progress=1.0 if broken else clampf(float(monster.part_taken.get(part.id,0))/float(part.break_damage),0.0,1.0)})
 return rows
static func snapshot(sim: RefCounted,hunter_id: int) -> Dictionary:
 var hunter=sim.hunters[hunter_id];var monster=sim.monster
 return {name=String(monster.data.name),species=String(monster.data.id),monster_fraction=monster_fraction(monster),rage=monster.is_enraged(sim.tick),parts=parts(monster),hp=int(hunter.hp),max_hp=int(hunter.max_hp),health=clampf(hunter.hp/maxf(hunter.max_hp,1),0,1),shield=clampf(hunter.shield_hp/maxf(hunter.max_hp,1),0,1) if sim.tick<hunter.shield_until else 0.0,resolve=int(hunter.resolve),resolve_max=int(hunter.kit.resolve_max) if hunter.kit.get("guard_enabled",true) else 0,faints=maxi(0,sim.faints_allowed-sim.faints),faints_allowed=sim.faints_allowed,downed=hunter.is_downed(),kit_id=String(hunter.kit.id),kit_name=String(hunter.kit.name)}
static func layout(view: Vector2) -> Dictionary:
 var width := minf(588,view.x-360)
 var x := maxf(348,(view.x-width)*.5)
 return {hunter=Rect2(12,14,320,82),boss=Rect2(x,8,width,76),boss_bar=Rect2(x+70,34,width-88,12),parts=Rect2(x+70,54,width-88,22),hunter_bar=Rect2(78,46,224,14)}
