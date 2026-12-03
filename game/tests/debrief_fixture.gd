extends RefCounted
static func win(hunt: Node) -> bool:
 hunt.controller.set_physics_process(false)
 var sim: RefCounted=hunt.controller.sim
 sim.monster.paused=true
 sim.monster.hp=1
 for tick in 180:
  var events: Array=sim.step({1:{pos=Vector2(0,-6),facing=Vector2(0,-1),actions=[&"attack"] if tick==0 else [],guard=false,attack_held=true}})
  for event in events:hunt._on_sim_event(event)
  if sim.result!=&"":break
 hunt._process(0)
 hunt.hud.won_screen_delay_ms=0
 hunt.hud._process(0)
 return sim.result==&"won"
