extends SceneTree
const Geo := preload("res://simulation/geometry.gd")
var failed := 0
var shape_checks := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var definition := preload("res://content/content_registry.gd").monster("bristleback")
 var view := preload("res://client/monster/bristleback_view.gd").new();view.definition=definition
 view.sim=preload("res://simulation/monster_sim.gd").new(definition,7,Vector2.ZERO);root.add_child(view)
 view.sim.state=&"windup";view.sim.attack=&"charge";view.sim.attack_data=definition.attacks.charge.duplicate(true)
 view.on_sim_event({type=&"telegraph",attack=&"charge",ticks=100},0);view.sync(50,0)
 check(view._telegraph.has_method("update_shape"),"warning uses a reusable full-footprint renderer with uniform progress")
 var main: Node=load("res://client/main.tscn").instantiate()
 var target: MeshInstance3D=main._make_target_ring()
 var vertices: PackedVector3Array=target.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var indices = target.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
 check((indices.size() if indices!=null and not indices.is_empty() else vertices.size())<=1536,"target marker is bounded to512 triangles")
 check(target.mesh.get_aabb().size.y<.01,"target marker is a ground-flat graphic")
 target.free();main.free()
 view.free()
 for species in preload("res://content/content_registry.gd").SPECIES:
  var d := preload("res://content/content_registry.gd").monster(species)
  var actual := preload("res://client/monster/bristleback_view.gd").new();actual.definition=d
  actual.sim=preload("res://simulation/monster_sim.gd").new(d,7,Vector2.ZERO);root.add_child(actual)
  for attack in d.attacks:
   actual.sim.attack=attack;actual.sim.attack_data=d.attacks[attack].duplicate(true);actual.sim.state=&"windup"
   actual.sim.pos=Vector2(-4,7);actual.sim.facing=Vector2.DOWN
   actual.on_sim_event({type=&"telegraph",attack=attack,ticks=100},10)
   var marker: MeshInstance3D=actual._telegraph
   check(marker.visible and marker.mesh!=null,"full footprint available on first telegraph event: "+species+"/"+String(attack))
   var old_mesh: Mesh=marker.mesh;var count: int=marker.build_count
   for phase in [0,50,100]:
    actual.sim.facing=Vector2.DOWN.rotated(float(phase)*.021);actual.sim.pos=Vector2(-4+phase*.01,7);actual.sim.marked_target=Vector2(11-phase*.01,-2)
    actual.sync(10+phase,0)
    check(marker.mesh==old_mesh and marker.build_count==count,"movement/facing/progress reuse existing geometry")
    check(is_equal_approx(marker.progress,float(phase)/100),"progress follows authoritative event tick")
    check(is_equal_approx(float(marker.material_override.get_shader_parameter("progress")),marker.progress),"GPU uniform receives same progress")
    verify_footprint(marker,actual.sim.attack_shape(attack))
   for event in [&"attack_active",&"interrupted",&"staggered",&"monster_dead"]:
    actual.on_sim_event({type=event},110);check(not marker.visible,"warning clears on "+String(event))
    actual.on_sim_event({type=&"telegraph",attack=attack,ticks=100},110)
   actual.sim.state=&"recover";actual.sync(120,0);check(not marker.visible,"missing cancellation event still clears outside windup")
  if d.attacks.has(&"tusk_sweep"):
   actual.sim.attack=&"tusk_sweep";actual.sim.attack_data=d.attacks.tusk_sweep.duplicate(true);actual.sim.state=&"windup"
   actual.on_sim_event({type=&"telegraph",attack=&"tusk_sweep",ticks=100},0)
   var count: int=actual._telegraph.build_count
   actual.sim.broken[&"tusks"]=0;actual.sync(50,0)
   check(actual._telegraph.build_count==count+1,"broken-part source radius rebuilds warning")
   verify_footprint(actual._telegraph,actual.sim.attack_shape())
  if d.attacks.has(&"root_line"):
   actual.sim.attack=&"root_line";actual.sim.attack_data=d.attacks.root_line.duplicate(true);actual.sim.attack_data.cross=true;actual.sim.state=&"windup"
   actual.on_sim_event({type=&"telegraph",attack=&"root_line",ticks=100},0);actual.sync(50,0)
   var cross_mesh: Mesh=actual._telegraph.mesh
   for angle in [.3,1.4,2.5]:
    actual.sim.facing=Vector2.DOWN.rotated(angle);actual.sync(50,0)
    check(actual._telegraph.mesh==cross_mesh,"turning cross reuses union mesh")
    verify_footprint(actual._telegraph,actual.sim.attack_shape())
   check(actual._telegraph.mesh.get_surface_count()==1,"cross union uses one surface")
  actual.free()
 var first := preload("res://client/fx/ground_warning.gd").new();var second := preload("res://client/fx/ground_warning.gd").new()
 root.add_child(first);root.add_child(second)
 first.update_shape(Geo.circle(Vector2.ZERO,3),.2);second.update_shape(Geo.circle(Vector2.ZERO,3),.8)
 check(first.material_override!=second.material_override,"simultaneous warnings isolate progress materials")
 check(is_equal_approx(float(first.material_override.get_shader_parameter("progress")),.2),"second warning cannot change first progress")
 first.update_shape(Geo.circle(Vector2.ZERO,-1),.5);check(not first.visible,"invalid footprint hides instead of drawing stale mesh")
 first.update_shape(Geo.circle(Vector2.ZERO,-1),.5);check(not first.visible,"repeated invalid footprint stays hidden")
 var bad_cross := {kind=&"cross",centre=Vector2.ZERO,arms=[Geo.lane(Vector2.ZERO,Vector2.DOWN,1,2),Geo.lane(Vector2.ZERO,Vector2.LEFT,1,2),Geo.lane(Vector2.ZERO,Vector2.UP,1,2),Geo.lane(Vector2.ZERO,Vector2.RIGHT,1,2)]}
 first.update_shape(bad_cross,.5);check(not first.visible,"invalid cross hides")
 first.update_shape(bad_cross,.5);check(not first.visible,"repeated invalid cross cannot revive stale footprint")
 first.free();second.free()
 print("Ground indicators: ",failed," failed; shape samples=",shape_checks);quit(1 if failed else 0)
func verify_footprint(marker: MeshInstance3D,shape: Dictionary) -> void:
 var arrays: Array=marker.mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 check(vertices.size()<=2700,"warning geometry below900 triangles")
 for vertex in vertices:
  var world: Vector3=marker.global_transform*vertex
  check(Geo.touches(shape,Vector2(world.x,world.z),.003),"rendered footprint vertex remains within source shape tolerance")
  shape_checks+=1
 for i in range(0,vertices.size(),3):
  var centre: Vector3=marker.global_transform*((vertices[i]+vertices[i+1]+vertices[i+2])/3)
  check(Geo.touches(shape,Vector2(centre.x,centre.z),.003),"triangle interiors stay within authoritative footprint")

 # Independently sample source shape occupancy; containment alone would accept an incorrectly shrunken warning.
 var polygon := PackedVector2Array()
 for point in marker.outline:
  var world: Vector3=marker.global_transform*Vector3(point.x,0,point.y);polygon.append(Vector2(world.x,world.z))
 var bounds := Rect2(polygon[0],Vector2.ZERO)
 for point in polygon:bounds=bounds.expand(point)
 for x in 15:
  for y in 15:
   var point := bounds.position+bounds.size*Vector2((x+.37)/15.0,(y+.37)/15.0)
   var expected := Geo.touches(shape,point,0)
   var rendered := Geometry2D.is_point_in_polygon(point,polygon)
   if expected==rendered:continue
   var distance := INF
   for i in polygon.size():distance=minf(distance,point.distance_to(Geometry2D.get_closest_point_to_segment(point,polygon[i],polygon[(i+1)%polygon.size()])))
   check(distance<.01,"full source occupancy agrees within1cm curved tessellation tolerance")
