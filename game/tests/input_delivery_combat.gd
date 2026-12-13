extends SceneTree
const Session:=preload("res://network/authority_session.gd")
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:
	if not ResourceLoader.exists("res://network/input_delivery.gd"):
		check(false,"ordered delivery unavailable; current direct UDP submission can supersede a missing skill")
		quit(1);return
	for kit in ["sword_and_shield","aether_staff","marksman","crusher"]:exercise(kit)
	print("Input delivery actual four-kit combat: %d failed" % failed)
	quit(0 if failed==0 else 1)

func exercise(kit:String)->void:
	var session:=Session.new({weapon_id=kit,obstacles=[]})
	var reference:=Session.new({weapon_id=kit,obstacles=[]})
	check(session.configured,"real kit configured: "+kit)
	if not session.configured:return
	for authority in [session,reference]:
		authority.join("delivery-owner",kit)
		authority.sim.monster.paused=true
		authority.sim.hunters[1].pos=Vector2(0,3)
	var delivery:RefCounted=load("res://network/input_delivery.gd").new()
	var skill:={seq=1,move=[0,0],aim=[0,-1],action="skill_1",guard=false,attack_held=false,revive=false}
	var later:={seq=2,move=[1,0],aim=[0,0],action="",guard=false,attack_held=false,revive=false}
	var received:Array=[]
	delivery.push(later,0);delivery.push(later,0)
	check(session.sim.tick==0 and session.members[1].seq==0,"packets do not advance actual authority: "+kit)
	var start_events:=0;var strikes:=0;var skill_tick:=-1
	for frame in 90:
		if frame==4:
			# Four authority steps pass with a missing skill and newer movement.
			delivery.push(skill,session.tick);delivery.push(skill,session.tick)
		var applied:Dictionary=delivery.consume(func(c):return session.submit(1,c),session.tick)
		if applied.get("applied",false):
			received.append(applied.command.seq)
			reference.submit(1,skill if applied.command.seq==1 else later)
		var events:Array=session.step()
		var wanted:Array=reference.step()
		check(events==wanted,"same authored events as in-order reference at%d: %s" % [frame,kit])
		check(session.snapshot()==reference.snapshot(),"same canonical combat state at%d: %s" % [frame,kit])
		if frame<4:
			check(session.members[1].seq==0 and session.sim.hunters[1].cleave_cd.ready(),"movement cannot overtake delayed skill: "+kit)
		if frame==4:
			check(session.sim.hunters[1].cleave_cd.remaining>0,"actual skill consumes cooldown: "+kit)
			check(session.sim.hunters[1].move.get("facing")==Vector2(0,-1),"cast locks original aim before later movement: "+kit)
		for event in events:
			if event.type==&"move_started" and event.move==session.kit.cleave.get("id",&"cleave"):
				start_events+=1;skill_tick=frame
			if event.type==&"strike":strikes+=1
		if frame in [5,10,50]:
			check(delivery.push(skill,session.tick).get("status")=="replay","lost ACK retry is cached, not another cast: "+kit)
	check(received==[1,2],"exact ordered original commands consumed once: "+kit)
	check(start_events==1 and skill_tick==4,"one actual aimed skill starts at the consumed tick: "+kit)
	check(strikes>=1,"authored skill produces an actual strike: "+kit)
