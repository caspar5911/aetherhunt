extends SceneTree
const Geometry := preload("res://tests/posed_geometry.gd")
const Catalog := preload("res://client/hunter/motion_catalog.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var actor: CharacterBody3D=load("res://client/hunter/hunter.gd").new()
 actor.combat=preload("res://simulation/hunter_combat.gd").new(preload("res://content/content_registry.gd").weapon("aether_staff"),1)
 root.add_child(actor);actor.set_physics_process(false);actor.set_process(false);actor.configure_appearance()
 var materials := [];var meshes: Array=actor._model.find_children("*","MeshInstance3D",true,false)
 for node: MeshInstance3D in meshes:
  for surface in node.mesh.get_surface_count():
   var material := node.get_active_material(surface) as StandardMaterial3D
   materials.append(material.resource_name)
   if material.resource_name.begins_with("Craft_"):
    check(material.albedo_texture!=null and material.roughness_texture!=null,"Staff physical maps retained")
    if material.albedo_texture!=null and material.roughness_texture!=null:
     check(material.albedo_texture.get_width()==512 and material.roughness_texture.get_height()==256,"Staff shared small atlas dimensions")
     check(material.albedo_texture.get_image().has_mipmaps() and material.roughness_texture.get_image().has_mipmaps(),"Staff material maps retain mipmaps")
   var arrays: Array=node.mesh.surface_get_arrays(surface);var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
   for i in vertices.size():check(vertices[i].is_finite() and normals[i].is_finite() and normals[i].length()>.95,"finite Staff geometry/normals")
   for i in range(0,indices.size(),3):
    var cross := (vertices[indices[i+1]]-vertices[indices[i]]).cross(vertices[indices[i+2]]-vertices[indices[i]])
    check(cross.length_squared()>1e-22,"no collapsed Staff triangle")
    check(cross.dot(normals[indices[i]]+normals[indices[i+1]]+normals[indices[i+2]])<0,"Staff winding agrees with normals: "+String(node.name)+" surface="+str(surface)+" triangle="+str(i/3))
 check("Craft_GloveAtlas" in materials,"Staff has fitted leather-glove material")
 check("Craft_StaffBootAtlas" in materials and "Craft_StaffClothAtlas" in materials,"Staff lower-body uses source-preserving material families")
 check(Catalog.DATA.aether_staff.equipment.get("visual_target","")=="staff-body-v1","authored Staff carries target revision")
 var player: AnimationPlayer=actor._model_player;var feet: MeshInstance3D=actor._model.find_child("Medieval_Feet",true,false);var legs: MeshInstance3D=actor._model.find_child("Medieval_Legs",true,false)
 var sword: MeshInstance3D=actor._model.find_child("Sword",true,false)
 var grip_surface := -1
 for surface in sword.mesh.get_surface_count():
  if sword.get_active_material(surface).resource_name=="Weapon_StaffHandGrip":grip_surface=surface
 check(grip_surface>=0,"Staff exports its real central handgrip")
 var maximum_support_miss := 0.0
 var minimum_head_clearance := INF
 var minimum_foot := INF;var maximum_foot := -INF
 for clip in ["Aether_Ready","Aether_Run","Aether_Run_Back","Aether_Run_Left","Aether_Run_Right","Aether_Walk","Aether_Bolt","Aether_Field","Aether_Pierce","Aether_Channel","Aether_Blink","Roll","Death"]:
  player.play(actor._model_anims[clip])
  var duration: float=player.get_animation(actor._model_anims[clip]).length
  var clip_min := INF
  for step in 241:
   player.seek(duration*step/240.0,true)
   for mesh: MeshInstance3D in [feet,legs]:
    var box := Geometry.bounds(mesh)
    check(box.position.is_finite() and box.size.is_finite() and box.size.length()<3.6,"new lower-body remains finite and attached in "+clip)
   for hand in [{mesh=sword,surface=grip_surface,bone="Middle2.R",label="staff",limit=.075}]:
    if hand.surface<0:continue
    var mesh: MeshInstance3D=hand.mesh
    var a: Array=mesh.mesh.surface_get_arrays(hand.surface);var vertices: PackedVector3Array=a[Mesh.ARRAY_VERTEX];var bones: PackedInt32Array=a[Mesh.ARRAY_BONES];var weights: PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var influences := bones.size()/vertices.size();var centre := Vector3.ZERO
    for v in vertices.size():
     for j in influences:
      var at := v*influences+j
      if weights[at]>0:centre+=Geometry.bind_transform(mesh,bones[at])*vertices[v]*weights[at]/vertices.size()
    var skeleton: Skeleton3D=mesh.get_node(mesh.skeleton)
    var palm := (skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone(hand.bone))).origin
    check(centre.distance_to(palm)<hand.limit,"actual "+hand.label+" grip stays in palm in "+clip+" at "+str(step)+" miss="+str(centre.distance_to(palm)))
   if grip_surface>=0 and clip not in ["Roll","Death"]:
    var arrays: Array=sword.mesh.surface_get_arrays(grip_surface)
    var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var bones: PackedInt32Array=arrays[Mesh.ARRAY_BONES];var weights: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
    var influences := bones.size()/vertices.size();var centre := Vector3.ZERO
    for v in vertices.size():
     for j in influences:
      var offset := v*influences+j
      if weights[offset]>0:centre+=Geometry.bind_transform(sword,bones[offset])*vertices[v]*weights[offset]/vertices.size()
    var axis := (Geometry.bind_transform(sword,bones[0]).basis*Vector3.BACK).normalized()
    var skeleton: Skeleton3D=sword.get_node(sword.skeleton)
    var palm := (skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Middle2.L"))).origin
    var along := (palm-centre).dot(axis)
    maximum_support_miss=maxf(maximum_support_miss,(palm-centre-axis*along).length())
    check((palm-centre-axis*along).length()<.075,"Left palm remains on actual shaft line in "+clip+" sample="+str(step)+" miss="+str((palm-centre-axis*along).length()))
    check(absf(along)<.8,"Supporting hand remains within wrapped shaft")
    if clip in ["Aether_Ready","Aether_Run","Aether_Run_Back","Aether_Run_Left","Aether_Run_Right","Aether_Walk"]:
     var head: MeshInstance3D=actor._model.find_child("Aether_Head_aether_staff",true,false)
     var head_box := Geometry.bounds(head);var head_centre := head_box.get_center();var head_along := (head_centre-centre).dot(axis)
     minimum_head_clearance=minf(minimum_head_clearance,(head_centre-centre-axis*head_along).length()-head_box.size.x*.5)
     check((head_centre-centre-axis*head_along).length()>head_box.size.x*.5+.05,"Ready/locomotion staff clears actual head "+clip+" sample="+str(step)+" distance="+str((head_centre-centre-axis*head_along).length())+" required="+str(head_box.size.x*.5+.05))
   if clip in ["Aether_Ready","Aether_Run","Aether_Run_Back","Aether_Run_Left","Aether_Run_Right","Aether_Walk"]:
    var box := Geometry.bounds(feet);clip_min=minf(clip_min,box.position.y);minimum_foot=minf(minimum_foot,box.position.y);maximum_foot=maxf(maximum_foot,box.position.y)
    check(box.position.y>=-.045,"boot sole does not bury in ground in "+clip+" at "+str(step)+" y="+str(box.position.y))
  if is_finite(clip_min):print("STAFF_CLIP_FLOOR ",clip," ",clip_min)
 player.play(actor._model_anims.Aether_Ready);player.seek(0,true)
 var sword_box := Geometry.bounds(sword)
 check(sword_box.size.length()<3.5,"Staff remains a hunter-scale weapon")
 check(sword_box.position.y>=-.02,"Ready staff ferrule clears ground")
 print("STAFF_POSED_GRIP max_support_miss=",maximum_support_miss," min_head_clearance=",minimum_head_clearance," poses=3133")
 print("STAFF_FOOT_BOUNDS min=",minimum_foot," max=",maximum_foot)
 actor.free();print("Staff visual target: ",failed," failed");quit(1 if failed else 0)
