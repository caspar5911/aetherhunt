extends "res://network/authority_enet_server.gd"
## Test-only barrow authority: creature health is cut (WEAKEN) so two scripted peers can clear the barrow in a
## short run. Every defeat, the Warden's waking and the win still come from real attacks through the session.
const WEAKEN:=0.05
var _weakened:={}

func _observe_step(events:Array)->void:
	super._observe_step(events)
	for id in session.sim.creatures:
		var foe:RefCounted=session.sim.creatures[id]
		if _weakened.get(id)==foe:continue
		foe.max_hp=maxf(1.0,foe.max_hp*WEAKEN);foe.hp=minf(foe.hp,foe.max_hp);_weakened[id]=foe
	for event in events:
		if event.type in [&"field_kill",&"boss_awakened"]:print("BARROW ",JSON.stringify({type=String(event.type),spawn=int(event.spawn),tick=session.sim.tick}))
	if session.sim.result!=&"" and not has_meta("reported"):
		set_meta("reported",true);print("BARROW ",JSON.stringify({type="result",result=String(session.sim.result),tick=session.sim.tick}))
