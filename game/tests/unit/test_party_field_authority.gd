extends "res://tests/test_case.gd"
const Session:=preload("res://network/authority_session.gd")
const Protocol:=preload("res://network/protocol.gd")
const Registry:=preload("res://content/content_registry.gd")

func test_field_authority_waits_then_locks_membership_and_validates_all_creatures()->void:
	var session:=Session.new({mode="field",world_id="emerald_forest",party_size=2})
	check(session.configured,"field authority configures")
	var a:=session.join("a")
	check(a.ok,"first party member joins")
	var state:=session.snapshot()
	check(state.get("mode")=="field","authority exposes a field snapshot")
	if state.get("mode")!="field":return
	check_eq(state.phase,"waiting","partial party waits")
	for tick in 10:session.step()
	check_eq(session.sim.tick,0,"field combat does not run before assembly")
	check(session.join("b","aether_staff").ok,"second member joins")
	session.set_ready(1,true);session.set_ready(2,true)
	check_eq(session.snapshot().phase,"active","ready assembled party starts")
	check(not session.join("late").ok,"late membership is locked before any field profile begins")
	state=JSON.parse_string(JSON.stringify(session.snapshot()))
	check_eq(state.creatures.size(),6,"six server-owned creatures")
	check(Protocol.valid_snapshot(state),"legitimate field snapshot validates")
	var bad:=state.duplicate(true)
	bad.creatures[1].spawn=bad.creatures[0].spawn
	check(not Protocol.valid_snapshot(bad),"duplicate spawn rejected")
	bad=state.duplicate(true);bad.creatures[0].monster.id="emberwing"
	check(not Protocol.valid_snapshot(bad),"species cannot be rebound")
	bad=state.duplicate(true);bad.targets[str(a.actor_id)]=99
	check(not Protocol.valid_snapshot(bad),"unknown per-player target rejected")
	bad=state.duplicate(true);bad.combat_tick=bad.tick+1
	check(not Protocol.valid_snapshot(bad),"future combat clock refused")
	session.step()
	state=JSON.parse_string(JSON.stringify(session.snapshot()))
	bad=state.duplicate(true)
	bad.creatures[0].monster.state="dead";bad.creatures[0].monster.hp=0
	bad.creatures[0].respawn_at=0
	for key in bad.targets:bad.targets[key]=2.0
	check(not Protocol.valid_snapshot(bad),"expired creature respawn deadline refused")
	bad.creatures[0].respawn_at=bad.combat_tick
	check(Protocol.valid_snapshot(bad),"deadline equal to current combat clock remains legal until next step")

func test_each_hunter_targets_locally_and_actor1_removal_is_safe()->void:
	var session:=Session.new({mode="field",world_id="emerald_forest",party_size=2})
	session.join("a");session.join("b")
	session.set_ready(1,true);session.set_ready(2,true)
	if not session.sim.has_method("target_for"):
		check(false,"shared rules expose per-hunter targets");return
	if not session.snapshot().has("creatures"):
		check(false,"authority uses actual FieldSim");return
	var one=session.sim.creatures[1]
	var four=session.sim.creatures[4]
	session.sim.hunters[1].pos=one.pos+Vector2(0,2)
	session.sim.hunters[2].pos=four.pos+Vector2(0,2)
	check(session.sim.target_for(session.sim.hunters[1])==one,"hunter1 assists its nearby creature")
	check(session.sim.target_for(session.sim.hunters[2])==four,"separated hunter2 assists its own nearby creature")
	var peak:int=session.sim.party_peak
	session.disconnect_actor(1)
	for tick in 5:session.step()
	check_eq(session.sim.party_peak,peak,"leaving cannot lower party difficulty")
	check(Protocol.valid_snapshot(JSON.parse_string(JSON.stringify(session.snapshot()))),"remaining party state still validates after actor1 leaves")

func test_field_configuration_refuses_unsupported_modes_sizes_and_worlds()->void:
	check(not Session.new({mode="unknown"}).configured,"unknown mode refuses")
	check(not Session.new({mode="field",party_size=5}).configured,"party larger than4 refuses")
	check(not Session.new({mode="field",party_size=2.5}).configured,"fractional party size refuses")
	check(not Session.new({mode="field",world_id="clearing"}).configured,"field cannot silently run on an incompatible world")

func test_blink_respects_a_creature_far_from_the_other_players_target()->void:
	var session:=Session.new({mode="field",party_size=2})
	session.join("a");session.join("b","aether_staff")
	session.set_ready(1,true);session.set_ready(2,true)
	var hunter:RefCounted=session.sim.hunters[2]
	var foe:RefCounted=session.sim.creatures[4]
	hunter.pos=foe.pos+Vector2(0,3.5)
	var reply:=session.submit(2,{seq=1,move=[0,-1],aim=[0,0],action="dodge",guard=false,attack_held=false})
	check(reply.ok,"separated player can Blink")
	session.step()
	check(hunter.pos.distance_to(foe.pos)>=float(foe.data.body_radius)+.45-.001,"Blink ends outside an unselected creature's body")
	var bad:Dictionary={seq=2,move=[0,0],aim=[0,0],action="",guard=false,attack_held=false,pos=[0,0]}
	check(not session.submit(2,bad).ok,"field client cannot supply an authoritative position")

func test_separated_players_assist_actual_attacks_at_their_own_creatures()->void:
	var session:=Session.new({mode="field",party_size=2})
	session.join("a");session.join("b","aether_staff")
	session.set_ready(1,true);session.set_ready(2,true)
	var near_one:RefCounted=session.sim.creatures[1]
	var near_two:RefCounted=session.sim.creatures[4]
	for foe in session.sim.opponents():foe.paused=true
	session.sim.hunters[1].pos=near_one.pos+Vector2(0,3)
	session.sim.hunters[2].pos=near_two.pos+Vector2(0,3)
	session.sim.hunters[2].facing=Vector2.DOWN
	for frame in 60:
		session.submit(2,{seq=frame+1,move=[0,0],aim=[0,0],action="attack" if frame==0 else "",guard=false,attack_held=true})
		session.step()
	check(near_two.hp<near_two.max_hp,"actor2's real assisted projectile reaches its local target")
	check_near(near_one.hp,near_one.max_hp,.001,"actor2 does not attack actor1's distant target")

func test_respawn_keeps_peak_scaling_after_actor1_leaves()->void:
	var session:=Session.new({mode="field",party_size=2})
	session.join("a");session.join("b")
	session.set_ready(1,true);session.set_ready(2,true)
	session.disconnect_actor(1)
	var foe:RefCounted=session.sim.creatures[1]
	foe.hp=1;foe.paused=true
	var strike:Dictionary={hunter=2,family=&"field",move=&"fixture",shape={kind=&"circle",centre=foe.pos,radius=4.0},damage=10.0,stagger=0.0,cast="",definition={facing=Vector2.UP,duration_ticks=2,interval_ticks=1}}
	var events:=[]
	session.sim._schedule(strike,session.sim.hunters[2],events)
	session.step()
	check(foe.state==&"dead","a real lingering hit defeats the creature")
	for tick in 1801:session.step()
	check_near(session.sim.creatures[1].max_hp,170,.001,"respawn preserves the original two-player health scale")

func test_leap_lands_outside_creatures_that_converge_during_flight()->void:
	var session:=Session.new({mode="field",party_size=4})
	for id in 4:session.join(str(id))
	for id in session.members:session.set_ready(int(id),true)
	for foe in session.sim.opponents():foe.paused=true
	var hunter:RefCounted=session.sim.hunters[1]
	var one:RefCounted=session.sim.creatures[1]
	var two:RefCounted=session.sim.creatures[2]
	hunter.pos=Vector2(4,25);hunter.aether=100
	one.pos=Vector2(4,10)
	check(session.submit(1,{seq=1,move=[0,0],aim=[0,-1],action="ultimate",guard=false,attack_held=false}).ok,"real leap command accepted")
	session.step()
	check_eq(hunter.state,&"dash","leap enters airborne state")
	one.pos=Vector2(4,19);two.pos=Vector2(4,19.1)
	session.world.obstacles.append({centre=Vector2(5.1,19),radius=.5})
	for tick in 27:session.step()
	check_eq(hunter.state,&"recover","leap actually lands")
	for foe in session.sim.opponents():
		check(foe.state!=&"dead","clustered landing is tested against surviving creatures")
		check(hunter.pos.distance_to(foe.pos)>=float(foe.data.body_radius)+.45-.001,"landing clears every live creature")
	check(session.world.inside(hunter.pos,.45),"corrected landing remains in the world")
	for obstacle in session.world.obstacles:
		check(hunter.pos.distance_to(obstacle.centre)>=float(obstacle.radius)+.45-.001,"corrected landing clears scenery")
	var swept:Vector2=session.world.sweep(Vector2(4,19),hunter.pos-Vector2(4,19),.45,session.world.obstacles)
	check(swept.distance_to(hunter.pos)<.001,"cluster correction does not pass through scenery")
