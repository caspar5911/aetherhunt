extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1706,720))
 for world_id in ["clearing","emerald_forest"]:
  for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
   var main: Node=load("res://client/main.tscn").instantiate();main.world_id=world_id;main.species_id=species;root.add_child(main)
   main.set_process(false);main.controller.set_physics_process(false);main.hunter.set_physics_process(false);main.hunter.set_process(false);main.camera.set_physics_process(false);main.camera.set_process(false)
   await process_frame;await process_frame
   var surface: MeshInstance3D
   for mesh in main.get_node("World").get_children():
    if mesh is MeshInstance3D and mesh.mesh is PlaneMesh:surface=mesh;break
   check(surface!=null,"Forest has its visual ground plane")
   var bounds: AABB=surface.global_transform*surface.get_aabb()
   var rectangle := Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z))
   var areas: Array=main.world.areas if main.world.open else [{id=&"clearing",centre=Vector2.ZERO,radius=24.0}]
   for area in areas:
    for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
     var at: Vector2=main.world.clamp_point(area.centre+direction*(float(area.radius)-.6),.5)
     var target_at: Vector2=main.world.clamp_point(at-direction*17,float(main.monster_view.definition.body_radius))
     main.hunter.global_position=Vector3(at.x,0,at.y)
     main.monster_view.global_position=Vector3(target_at.x,0,target_at.y)
     for zoom in [.7,1.0,1.4]:
      main.camera.zoom=zoom;main.camera._place(1)
      for corner in [Vector2.ZERO,Vector2(1705,0),Vector2(0,719),Vector2(1705,719)]:
       var origin: Vector3=main.camera.project_ray_origin(corner)
       var ray: Vector3=main.camera.project_ray_normal(corner)
       check(ray.y<-.001,"Fixed view always reaches the ground")
       var hit: Vector3=origin+ray*(-origin.y/ray.y)
       check(rectangle.grow(.01).has_point(Vector2(hit.x,hit.z)),String(area.id)+" rendered ground covers wide-camera corner at zoom"+str(zoom))
   main.queue_free();await process_frame
 print("Camera ground coverage: ",failed," failed")
 quit(1 if failed else 0)
