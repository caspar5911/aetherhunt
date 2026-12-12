extends SceneTree
## Expired projectile visuals must leave no parent mesh behind in a continuous field.
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:_run.call_deferred()
func _run()->void:
	var authority:=preload("res://network/authority_session.gd").new({mode="field",party_size=1})
	authority.join("visual-owner","aether_staff");authority.set_ready(1,true)
	var foe:RefCounted=authority.sim.creatures[1]
	authority.sim.hunters[1].pos=foe.pos+Vector2(0,3)
	check(authority.submit(1,{seq=1,move=[0,0],aim=[0,0],action="attack",guard=false,attack_held=false}).ok,"real staff intent accepted")
	for frame in 120:
		authority.step()
		if not authority.sim.effects.is_empty():break
	check(not authority.sim.effects.is_empty(),"real projectile is emitted")
	var state:=preload("res://client/party/party_state.gd").new()
	check(state.apply_snapshot(JSON.parse_string(JSON.stringify(authority.snapshot())),1),"actual projectile snapshot presents")
	var view:Node=load("res://client/fx/ability_view.gd").new();view.sim=state;root.add_child(view)
	await process_frame;await process_frame
	check(view.get_child_count()>0,"the actual visual is spawned before expiry")
	for frame in 180:authority.step()
	check(authority.sim.effects.is_empty(),"authoritative projectile has expired")
	check(state.apply_snapshot(JSON.parse_string(JSON.stringify(authority.snapshot())),1),"expiry snapshot presents")
	await process_frame
	await create_timer(.5).timeout
	check(view.get_child_count()==0,"expired projectile removes its shell and parent mesh")
	view.free()
	print("Ability cleanup: %d failed" % failed)
	quit(0 if failed==0 else 1)
