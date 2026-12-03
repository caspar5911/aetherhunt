extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:
  failed+=1
  push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var world: RefCounted=preload("res://content/worlds.gd").make(&"emerald_forest")
 var registry := preload("res://content/content_registry.gd")
 for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
  var definition: Dictionary=registry.monster(species)
  for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
   var start: Vector2=Vector2(-40,-14)+direction*5
   var goal: Vector2=Vector2(-40,-14)-direction*5
   var monster := preload("res://simulation/monster_sim.gd").new(definition,7,start)
   monster.world=world
   monster.use_world_sweep=true
   monster.facing=-direction
   var reached := false
   for tick in range(1200):
    if monster._walk_to(goal,1.0,tick):reached=true;break
   check(reached,species+" detours across old tree from "+str(direction))
   check(world._blocking(monster.pos,float(definition.body_radius),world.obstacles).is_empty(),"Detour never ends inside scenery")
 # Inter-area and cache isolation: independent callers/radii must not share a stale path head.
 for radius in [.45,1.5,2.0]:
  var from: Vector2=world.area(&"camp").centre
  var to: Vector2=world.area(&"nest").centre
  for i in range(500):
   var next: Vector2=world.next_waypoint(from,to,radius)
   from=world.sweep(from,(next-from).limit_length(.45),radius,world.obstacles)
   if from.distance_to(to)<1.0:break
  check(from.distance_to(to)<1.0,"Cached navigation reaches nest at radius "+str(radius))
 print("Forest obstacle navigation: ",failed," failed")
 quit(1 if failed else 0)
