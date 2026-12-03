extends SceneTree
const Catalog := preload("res://client/hunter/motion_catalog.gd")
const Geometry := preload("res://tests/posed_geometry.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 for role in Catalog.DATA:
  var hunt: Node=load("res://client/main.tscn").instantiate()
  hunt.weapon_id=role;root.add_child(hunt)
  hunt.controller.set_physics_process(false);hunt.hunter.set_physics_process(false);hunt.hunter.set_process(false)
  await process_frame
  var model: Node3D=hunt.hunter._model
  var gear: MeshInstance3D=model.find_child("Craft_Equipment_"+role,true,false)
  check(gear!=null,role+" has authored fitted equipment")
  if gear==null:hunt.queue_free();await process_frame;continue
  check(model.find_child("Aether_hunter",true,false)==null,role+" old round accessory shell is removed")
  check(gear.mesh.get_surface_count() in [2,3],role+" fitted armour has independently equipped regions")
  var blended := 0;var total_vertices := 0;var total_triangles := 0
  for surface in gear.mesh.get_surface_count():
   var material: StandardMaterial3D=gear.get_active_material(surface)
   check(material.albedo_texture!=null and material.roughness_texture!=null and material.metallic_texture!=null,role+" actual runtime retains textured material families")
   check(material.metallic>.9 and material.roughness>.9,role+" runtime does not overwrite the packed material factors")
   check(material.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN and material.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE,role+" ORM channels import correctly")
   var arrays: Array=gear.mesh.surface_get_arrays(surface)
   var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
   var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
   var bones: PackedInt32Array=arrays[Mesh.ARRAY_BONES]
   var weights: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
   var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
   var influences := bones.size()/maxi(1,vertices.size())
   for i in vertices.size():
    check(vertices[i].is_finite(),role+" finite vertex")
    check(uv[i].x>=0 and uv[i].x<=1 and uv[i].y>=0 and uv[i].y<=1,role+" UV remains in the atlas")
    var total := 0.0;var nonzero := 0
    for j in range(influences):
     var offset := i*influences+j
     check(weights[offset]>=0 and bones[offset]>=0 and bones[offset]<gear.skin.get_bind_count(),role+" valid skin index/weight")
     total+=weights[offset]
     if weights[offset]>.001:nonzero+=1
    check(absf(total-1)<.0001,role+" each vertex skin partitions one")
    if nonzero>1:blended+=1
   for i in range(0,indices.size(),3):
    var a := vertices[indices[i]];var b := vertices[indices[i+1]];var c := vertices[indices[i+2]]
    var cross := (b-a).cross(c-a)
    check(cross.length_squared()>1e-18,role+" no zero-area equipment triangles")
    # Godot front faces are clockwise; verified against its native BoxMesh indices/normals.
    check(cross.dot(normals[indices[i]])<0,role+" triangle winding agrees with its exported normal")
   total_vertices+=vertices.size();total_triangles+=indices.size()/3
  check(blended>40,role+" garment actually blends to the legs rather than remaining rigid")
  check(total_triangles<5000,role+" all equipment stays within 5000-triangle budget")
  var player: AnimationPlayer=hunt.hunter._model_player
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  var clips: Dictionary=hunt.hunter._model_anims
  for name in ["Aether_Ready","Aether_Run",Catalog.DATA[role].contacts.keys()[0],"Roll","Death"]:
   if not clips.has(name):continue
   player.play(clips[name])
   var duration: float=player.get_animation(clips[name]).length
   for time in [0.0,.25,.5,.75,1.0]:
    player.seek(duration*time,true)
    var bounds := Geometry.bounds(gear)
    check(bounds.position.is_finite() and bounds.size.is_finite(),role+" skinned garment remains finite in "+name)
    check(bounds.size.x<4.5 and bounds.size.y<4.5 and bounds.size.z<4.5,role+" no detached/stretched gear in "+name)
    if name in ["Aether_Ready","Aether_Run"]:check(bounds.position.y>-.035,role+" coat does not enter the ground in "+name)
  print("EQUIPMENT_QA ",role," vertices=",total_vertices," triangles=",total_triangles," blended=",blended," surfaces=",gear.mesh.get_surface_count())
  hunt.queue_free();await process_frame
 print("Hunter equipment: ",failed," failed")
 quit(1 if failed else 0)
