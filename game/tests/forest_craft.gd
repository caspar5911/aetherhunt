extends SceneTree
const Placement := preload("res://client/art/landmark_placement.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:
  failed+=1
  push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var world := preload("res://content/worlds.gd").make(&"emerald_forest")
 for area in world.areas:
  var a := Placement.find_anchor(world,area.centre,float(area.radius)+5,3.0,-PI/2)
  var b := Placement.find_anchor(world,area.centre,float(area.radius)+5,3.0,-PI/2)
  check(a==b,"Landmark placement repeats deterministically")
  check(a.found,"Every named clearing has an eligible landmark edge")
  if a.found:
   check(not world.inside(a.at,-3.0),"Landmark footprint stays outside walkable union")
   for i in range(64):check(not world.inside(a.at+Vector2.from_angle(TAU*i/64)*3.0,0),"Footprint samples never intrude on a route")
 check(not Placement.find_anchor(world,world.camp,1,3,0).found,"No legal placement returns no prop")
 check(not Placement.find_anchor(world,world.camp,10,3,NAN).found,"Invalid angles are rejected")
 check(not Placement.find_anchor(world,world.camp,10,3,0,0).found,"Invalid attempt count is rejected")
 var shelter := {}
 for obstacle in world.obstacles:
  if obstacle.get("kind")==&"camp_shelter":shelter=obstacle
 check(not shelter.is_empty(),"Solid shelter has shared authority blocker")
 if not shelter.is_empty():
  var start: Vector2=shelter.centre+Vector2(4,0)
  var end: Vector2=world.sweep(start,Vector2(-4,0),.45,world.obstacles)
  check(end.distance_to(shelter.centre)>=float(shelter.radius)+.44,"Authority stops a hunter entering the shelter")
 for seed_value in range(1,161):
  var definition: Dictionary=preload("res://content/content_registry.gd").monster("bristleback")
  var monster := preload("res://simulation/monster_sim.gd").new(definition,seed_value,world.monster_start)
  monster.world=world
  var events: Array=monster.step(0,[])
  for event in events:
   if event.type==&"roaming":
    check(world._blocking(event.to,float(definition.body_radius),world.obstacles).is_empty(),"Selected roaming destination is clear for the monster body")
 var view := preload("res://client/world/forest_view.gd").new(world)
 root.add_child(view)
 await process_frame
 var physical := view.find_child("CampShelterBlocker",true,false) as StaticBody3D
 check(physical!=null,"Shelter blocker exists in real physics scene")
 if physical!=null and not shelter.is_empty():
  var shape: CylinderShape3D=physical.get_child(0).shape
  check(is_equal_approx(shape.radius,float(shelter.radius)),"Scene and authority shelter radii agree")
  check(Vector2(physical.position.x,physical.position.z)==shelter.centre,"Scene and authority shelter centres agree")
 var layer := view.find_child("Landmarks",true,false)
 check(layer!=null,"Authored landmark layer is present")
 check(layer.islands.size()==4,"Four primary landmarks are authored into actual encounter areas")
 for data in world.landmarks:
  check(world.inside(data.centre,float(data.radius)),"Landmark island fits within its clearing")
  for component in data.blockers:
   var matching := false
   for obstacle in world.obstacles:
    if obstacle.get("kind")==&"landmark" and obstacle.centre==data.centre+component.offset and is_equal_approx(float(obstacle.radius),float(component.radius)):matching=true
   check(matching,"Every solid landmark component has its shared authority blocker")
 var grove_point := Vector2(-40,-11.5)
 check(world._blocking(grove_point,.45,world.obstacles).is_empty(),"Visible empty ground in front of the old tree remains passable")
 var probe := CharacterBody3D.new()
 var capsule := CapsuleShape3D.new()
 capsule.radius=.45
 capsule.height=1.8
 var probe_shape := CollisionShape3D.new()
 probe_shape.shape=capsule
 probe.add_child(probe_shape)
 root.add_child(probe)
 await physics_frame
 for obstacle in world.obstacles:
  if obstacle.get("kind") not in [&"landmark",&"camp_shelter"]:continue
  if obstacle.get("kind")==&"landmark" and obstacle.centre not in [Vector2(-40,-14),Vector2(2,-54)]:continue
  probe.position=Vector3(obstacle.centre.x+float(obstacle.radius)+.9,.91,obstacle.centre.y)
  await physics_frame
  var hit := probe.move_and_collide(Vector3(-1.5,0,0))
  check(hit!=null,"Real physics stops the body entering the visible structure")
  check(Vector2(probe.position.x,probe.position.z).distance_to(obstacle.centre)>=float(obstacle.radius)+.44,"Physical collision respects authority footprint")
 probe.queue_free()
 # The real gameplay camera must reveal the hunter behind the old tree, then restore the landmark.
 var observer := Node3D.new()
 root.add_child(observer)
 var camera := Camera3D.new()
 root.add_child(camera)
 observer.position=Vector3(-40,.2,-18.3)
 camera.position=Vector3(-40,14,-6)
 view.set_observer(observer,camera)
 layer._update_occlusion(.2)
 check(float(layer._occluders[1].amount)>.9,"Tall tree cuts away when it blocks the hunter")
 observer.position=Vector3(-40,.2,-9.7)
 camera.position=Vector3(-40,14,2.3)
 layer._update_occlusion(.2)
 check(is_zero_approx(float(layer._occluders[1].amount)),"Tree restores when hunter is in front")
 observer.queue_free()
 camera.queue_free()
 check(view.find_child("ForestTreeBatch*",true,false)!=null,"Forest uses licensed batched tree meshes")
 view.queue_free()
 await process_frame
 print("Forest craft/clearance/authority: ",failed," failed")
 quit(1 if failed else 0)
