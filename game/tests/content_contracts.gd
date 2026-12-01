extends SceneTree

const Session := preload("res://network/authority_session.gd")
const Registry := preload("res://content/content_registry.gd")
const Hunt := preload("res://simulation/hunt_sim.gd")
const Geo := preload("res://simulation/geometry.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _initialize() -> void:
	var s := Session.new({"species_id":"moss_golem","weapon_id":"aether_staff","obstacles":[]})
	var mage: int = s.join("mage").actor_id
	var tank: int = s.join("tank","sword_and_shield").actor_id
	check(s.sim.hunters[mage].kit.id != s.sim.hunters[tank].kit.id,"mixed kits")
	check(s.sim.monster.data.id == &"moss_golem" and s.sim.monster.hp == 3400 * 1.7,"party scaling")
	check(not s.join("bad","invented").ok and Registry.validate().is_empty(),"registry")
	var altered := Registry.weapon("aether_staff")
	altered.id = &"fixture_staff"
	altered.chain[0].damage = 70
	check(Registry.weapon("aether_staff").chain[0].damage == 22,"independent definitions")
	var h := Hunt.new(Registry.monster("bristleback"),altered,[1],7,Vector2.ZERO)
	h.monster.paused = true
	h.hunters[1].pos = Vector2(0,9)
	h.step({1:{attack_held=true}})
	check(h.hunters[1].state == &"windup","held ranged attack")
	for i in 80:
		h.step({})
	check(h.monster.hp < 2950,"fixture projectile reaches target")
	h.step({1:{actions=[&"skill_1"]}})
	for i in 205:
		h.step({})
	check(h.monster.status_counts.get("chill",0) == 1,"field pulses freeze")
	h.step({1:{actions=[&"skill_2"]}})
	var hits := 0
	for i in 60:
		for event in h.step({}):
			if event.type == &"part_hit":
				hits += 1
	check(hits >= 3,"piercing line hits multiple parts")
	h.hunters[1].aether = 100
	h.step({1:{actions=[&"ultimate"]}})
	var before: float = h.monster.hp
	for i in 89:
		h.step({})
	check(h.monster.hp == before,"Starfall waits 89 ticks")
	h.step({})
	check(h.monster.hp < before,"Starfall lands at tick 90")
	var monster = s.sim.monster
	for plate in monster.data.plates:
		var strike := {hunter=1,shape=Geo.circle(Vector2.ZERO,8),damage=500,stagger=0,only_part=plate}
		monster.take_strike(strike,1)
	check(monster.part_available(&"core"),"three broken plates expose core")
	monster.state = &"idle"
	monster.step(601,[])
	check(monster.attack == &"regrowth","regrowth advertises its windup")
	monster.step(721,[])
	monster.paused = true
	check(not monster.part_available(&"core") and monster.broken.is_empty(),"plates regrow")
	for status in [&"burn",&"chill",&"stun",&"topple"]:
		monster.build_status(status,100,1000,[],&"core")
		monster.build_status(status,100,2000,[],&"core")
		check(monster.status_counts[status] == 1,"resistance "+String(status))
		monster.build_status(status,40,2000,[],&"core")
		check(monster.status_counts[status] == 2,"higher threshold "+String(status))
	var down = s.sim.hunters[tank]
	down.state = &"downed"
	down.hp = 0
	down.downed_until = 900
	for i in 179:
		s.sim.step({mage:{revive=true}})
	check(down.is_downed(),"revive duration")
	s.sim.step({})
	for i in 180:
		s.sim.step({mage:{revive=true}})
	check(down.hp == 45 and s.sim.faints == 0,"revive restores 30 percent without faint")
	for i in 3:
		down.state = &"downed"
		down.downed_until = s.sim.tick + 1
		s.sim.step({})
	check(s.sim.result == &"failed" and s.sim.faints == 3,"third camp faint")
	test_surge()
	test_authority_edges()
	test_status_damage_and_regrowth()
	print("Content contract failures ",failures)
	quit(1 if failures else 0)

func test_surge() -> void:
	var h := Hunt.new(Registry.monster("bristleback"),Registry.weapon("sword_and_shield"),[1,2,3,4],7,Vector2.ZERO)
	h.monster.paused = true
	var events := []
	for id in h.hunters:
		h.hunters[id].aether = 100
		h.step({id:{actions=[&"ultimate"]}})
	for i in 40:
		events.append_array(h.step({}))
	check(events.filter(func(e): return e.type == &"surge_bonus").size() == 4,"one bonus per participating cast")
	check(events.filter(func(e): return e.type == &"team_surge").size() == 1,"subsequent impacts join initial surge")

func test_authority_edges() -> void:
	var s := Session.new({"obstacles":[{centre=Vector2(2,8),radius=0.5}],"roster":["a","b"]})
	check(s.sim.monster.hp == 5100 and not s.join("c").ok,"roster fixes scaling before joining")
	var id: int = s.join("a","aether_staff").actor_id
	var cmd := {"seq":1,"move":[1,0],"aim":[0,0],"guard":false,"attack_held":false,"action":"dodge","revive":false}
	s.submit(id,cmd)
	s.step()
	var x: float = s.sim.hunters[id].pos.x
	check(x > 0.9 and x < 1.1,"blink swept up to blocker immediately")
	cmd.revive = "yes"
	cmd.seq = 2
	check(not s.submit(id,cmd).ok,"reject nonboolean revive")
	var bad := Registry.weapon("aether_staff")
	bad.cleave.interval_ticks = 0
	check(not Registry.weapon_errors(bad).is_empty(),"reject zero pulse cadence")
	var golem := Registry.monster("moss_golem")
	golem.id = &"fixture_colossus"
	golem.geometry = &"fixture_stone"
	golem.parts[0].break_damage = 1
	var fixture := Session.new({"monster":golem,"kit":Registry.weapon("aether_staff")})
	fixture.sim.monster.take_strike({hunter=1,shape=Geo.circle(Vector2.ZERO,8),damage=2,stagger=0,only_part=&"left_plate"},1)
	check(fixture.sim.monster.broken.has(&"left_plate"),"definitions-only monster uses part pipeline")
	var m = fixture.sim.monster
	m.aware = true
	m._begin(10,&"root_line",1.2,[])
	check(m.state_until == 82,"root windup lasts 72 ticks")
	check(not m.step(81,[]).any(func(e): return e.type == &"attack_active"),"root cannot land early")
	check(m.step(82,[]).any(func(e): return e.type == &"attack_active"),"root active on advertised tick")

func test_status_damage_and_regrowth() -> void:
	var h := Hunt.new(Registry.monster("moss_golem"),Registry.weapon("sword_and_shield"),[1],7,Vector2.ZERO)
	var m = h.monster
	var strike := {hunter=1,shape=Geo.circle(Vector2.ZERO,8),damage=400,stagger=0,only_part=&"left_plate"}
	var first: Array = m.take_strike(strike,1)
	check(first.any(func(e):return e.type == &"part_broken" and e.first_break),"first plate records reward")
	m.state = &"idle"
	m.step(601,[])
	var interrupt := strike.duplicate()
	interrupt.only_part = &"right_plate"
	interrupt.damage = 1
	interrupt.stagger = 500
	m.take_strike(interrupt,610)
	m.step(721,[])
	check(m.broken.has(&"left_plate"),"stagger interrupts regrowth")
	m.state = &"idle"
	m.step(1201,[])
	m.step(1321,[])
	check(m.take_strike(strike,1322).any(func(e):return e.type == &"part_broken" and not e.first_break),"regrown plate cannot pay twice")
	m.build_status(&"burn",100,1322,[],&"right_plate")
	var hp: float = m.hp
	m.step(1380,[])
	check(m.hp == hp - 12,"burn DOT")
