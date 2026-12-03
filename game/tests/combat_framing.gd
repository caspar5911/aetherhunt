extends SceneTree
const Camera := preload("res://client/camera/hunt_camera.gd")
const Geometry := preload("res://tests/posed_geometry.gd")
const Profiles := preload("res://client/camera/monster_framing.gd")
var failed := 0
var metrics := {}
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func screen(camera: Camera3D,p: Vector3) -> Vector2:
 return camera.unproject_position(p)/camera.get_viewport().get_visible_rect().size
func in_region(camera: Camera3D,p: Vector3,region: Rect2,label: String) -> void:
 check(not camera.is_position_behind(p) and region.grow(.00004).has_point(screen(camera,p)),label+" "+str(screen(camera,p)))
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 for species in preload("res://content/progression_content.gd").SPECIES:
  var row := {near_min_px=INF,ranged_min_px=INF,max_distance=0.0}
  for weapon in ["sword_and_shield","aether_staff","crusher","marksman"]:
   var main: Node=load("res://client/main.tscn").instantiate();main.species_id=species;main.weapon_id=weapon;main.seed_value=7
   root.add_child(main);main.set_process(false);main.controller.set_physics_process(false);main.hunter.set_physics_process(false);main.hunter.set_process(false);main.camera.set_physics_process(false);main.camera.set_process(false)
   main.controller.sim.monster.pos=Vector2.ZERO;main.monster_view.sync(0,0)
   main.monster_view._player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
   main.monster_view._player.advance(0)
   await process_frame;await process_frame
   var view: Node3D=main.monster_view
   check(FileAccess.get_sha256(view.MODELS[StringName(species)].path)==Profiles.DATA[species].model_sha256,species+" framing cache matches current art")
   # Independent posed-vertex boxes must fit cached bounds through locomotion and attack poses.
   var rest_clip: String=view._player.current_animation
   var clip_names: Array=view._anim_map.values().duplicate()
   if view._quadruped:clip_names.append_array(["Graze","StompWindup","Stomp","Charge","Sweep","Rage"])
   var sampled := {}
   for name in clip_names:
    if name=="Death" or sampled.has(name) or not view._anims.has(name):continue
    sampled[name]=true
    view._player.play(view._anims[name])
    for phase in [0.0,.3,.6]:
     view._player.seek(phase,true);view._skeleton.force_update_all_bone_transforms();await process_frame
     var box: AABB=view._framing_bounds.world_bounds()
     for mesh in view._model.find_children("*","MeshInstance3D",true,false):
      if mesh.is_visible_in_tree():check(box.grow(.002).encloses(Geometry.bounds(mesh)),species+" cached envelope contains actual posed vertices in "+String(name))
   view._player.play(rest_clip);view._player.seek(.1,true);view._skeleton.force_update_all_bone_transforms()
   var hunter: Node=main.hunter
   check(FileAccess.get_sha256(preload("res://client/hunter/motion_catalog.gd").DATA[weapon].path)==Profiles.HUNTERS[weapon].model_sha256,"Hunter cache matches current art")
   for name in ["Aether_Ready","Aether_Run","Roll",preload("res://client/hunter/motion_catalog.gd").DATA[weapon].contacts.keys()[0]]:
    hunter._model_player.play(hunter._model_anims[name]);hunter._model_player.seek(.3,true)
    var box: AABB=hunter._framing_bounds.world_bounds()
    for mesh in hunter._model.find_children("*","MeshInstance3D",true,false):
     if mesh.is_visible_in_tree():check(box.grow(.002).encloses(Geometry.bounds(mesh)),weapon+" cached envelope contains actual posed equipment in "+String(name))
   hunter._model_player.play(hunter._model_anims["Aether_Ready"]);hunter._model_player.seek(0,true)
   for dimensions in [Vector2i(1280,720),Vector2i(1706,720)]:
    var viewport := SubViewport.new();viewport.size=dimensions;root.add_child(viewport)
    var camera := Camera.new();camera.follow=main.hunter;camera.target=view;camera.world=main.world;viewport.add_child(camera);camera.set_physics_process(false);camera.set_process(false)
    for separation in [4.0,14.0,17.0]:
     for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
      main.hunter.global_position=Vector3(direction.x*separation,0,direction.y*separation)
      camera._place(1)
      check(absf(camera.rotation.x-deg_to_rad(-camera.pitch_degrees))<.00001 and absf(camera.rotation.y)<.00001,"Fixed pitch/yaw preserves input orientation")
      for offset in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:in_region(camera,main.hunter.global_position+offset*.45,Camera.HERO_SAFE,species+" hunter feet avoid thumbs")
      for point in view.get_head_framing_points():in_region(camera,point,Camera.HEAD_SAFE,species+" current head stays clear of HUD")
      var standing := absf(camera.unproject_position(main.hunter.global_position+Vector3.UP*2.5).y-camera.unproject_position(main.hunter.global_position).y)
      if separation==4:
       row.near_min_px=minf(row.near_min_px,standing)
       check(standing>=40,species+" melee hunter standing height >=40 logical pixels ("+str(standing)+")")
      else:
       row.ranged_min_px=minf(row.ranged_min_px,standing)
       check(standing>=30,species+" ranged hunter standing height >=30 logical pixels ("+str(standing)+")")
      row.max_distance=maxf(row.max_distance,camera._dist)
    camera.hud_top_clearance=180
    for separation in [4.0,14.0,17.0]:
     main.hunter.global_position=Vector3(0,0,separation);camera._place(1)
     for point in view.get_head_framing_points():in_region(camera,point,camera._head_region(),"Visible coach reserves real HUD space")
    camera.hud_top_clearance=0
    # Actual world extrema must retain the same view basis and keep the hunter in safe space.
    var forest := preload("res://content/worlds.gd").make(&"emerald_forest")
    camera.world=forest
    for area in forest.areas:
     for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
      var at: Vector2=forest.clamp_point(area.centre+direction*(float(area.radius)-.6),.5)
      var target_at: Vector2=forest.clamp_point(at-direction*6,float(view.definition.body_radius))
      main.hunter.global_position=Vector3(at.x,0,at.y)
      view.global_position=Vector3(target_at.x,0,target_at.y)
      camera._place(1)
      check(absf(camera.rotation.x-deg_to_rad(-camera.pitch_degrees))<.00001 and absf(camera.rotation.y)<.00001,"Forest lens never tilts/rotates the input basis")
      in_region(camera,main.hunter.global_position,Camera.HERO_SAFE,"Forest-edge hunter remains in clear thumb space")
    view.global_position=Vector3.ZERO
    viewport.queue_free();await process_frame
   main.queue_free();await process_frame
  metrics[species]=row
 # A static target step should settle identically at different update rates.
 var owner := Node3D.new();root.add_child(owner)
 var follower := Node3D.new();owner.add_child(follower)
 var target := Node3D.new();target.position=Vector3(0,0,-6);owner.add_child(target)
 var settled := []
 for fps in [30,60,144]:
  follower.position=Vector3.ZERO
  var camera := Camera.new();camera.follow=follower;camera.target=target;owner.add_child(camera);camera.set_physics_process(false);camera.set_process(false)
  follower.position=Vector3(8,0,0)
  for frame in fps:camera._advance(1.0/fps)
  settled.append(camera.global_position)
  follower.position=Vector3(40,0,0);camera._advance(1.0/fps)
  check(absf(camera._dist-camera.desired_distance)<.0001,"Camp teleport resets camera without a long sweep")
  camera.queue_free();await process_frame
 check((settled[0] as Vector3).distance_to(settled[2])<.003,"Exponential camera follow agrees at30/144Hz")
 follower.position=Vector3(0,0,17.9)
 var camera := Camera.new();camera.follow=follower;camera.target=target;owner.add_child(camera);camera.set_physics_process(false);camera.set_process(false)
 target.position=Vector3.ZERO
 var previous := Vector3.ZERO;var first := true
 for step in 90:
  follower.position=Vector3(0,0,17.9+step*.05);camera._place(1)
  if not first:check(camera.global_position.distance_to(previous)<.8,"Tracking-range transition has no hard camera jump")
  previous=camera.global_position;first=false
 target.queue_free();await process_frame;camera._place(1)
 check(is_zero_approx(camera.target_weight) and camera.global_position.is_finite(),"Freed target safely returns to exploration")
 owner.queue_free();await process_frame
 var file := FileAccess.open("/tmp/aether-combat-framing-metrics.json",FileAccess.WRITE);file.store_string(JSON.stringify(metrics,"  "));file.close()
 print("Combat framing: ",failed," failed / ",metrics)
 quit(1 if failed else 0)
