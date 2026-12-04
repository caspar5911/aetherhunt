extends SceneTree
const Geometry := preload("res://tests/posed_geometry.gd")
const Catalog := preload("res://client/hunter/motion_catalog.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var actor: CharacterBody3D=load("res://client/hunter/hunter.gd").new()
 actor.combat=preload("res://simulation/hunter_combat.gd").new(preload("res://content/content_registry.gd").weapon("sword_and_shield"),1)
 root.add_child(actor);actor.set_physics_process(false);actor.set_process(false);actor.configure_appearance()
 var materials := [];var meshes: Array=actor._model.find_children("*","MeshInstance3D",true,false)
 for node: MeshInstance3D in meshes:
  for surface in node.mesh.get_surface_count():
   materials.append(node.get_active_material(surface).resource_name)
   var arrays: Array=node.mesh.surface_get_arrays(surface);var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
   for i in vertices.size():check(vertices[i].is_finite() and normals[i].is_finite() and normals[i].length()>.95,"finite Vanguard geometry/normals")
   for i in range(0,indices.size(),3):
    var cross := (vertices[indices[i+1]]-vertices[indices[i]]).cross(vertices[indices[i+2]]-vertices[indices[i]])
    check(cross.length_squared()>1e-22,"no collapsed Vanguard triangle")
    check(cross.dot(normals[indices[i]]+normals[indices[i+1]]+normals[indices[i+2]])<0,"Vanguard winding agrees with normals: "+String(node.name)+" surface="+str(surface)+" triangle="+str(i/3))
 check("Craft_GloveAtlas" in materials,"Vanguard has fitted leather-glove material")
 check("Craft_VanguardBootAtlas" in materials and "Craft_VanguardClothAtlas" in materials,"Vanguard lower-body uses source-preserving material families")
 check(Catalog.DATA.sword_and_shield.equipment.get("visual_target","")=="vanguard-body-v1","authored Vanguard carries target revision")
 var player: AnimationPlayer=actor._model_player;var feet: MeshInstance3D=actor._model.find_child("Medieval_Feet",true,false);var legs: MeshInstance3D=actor._model.find_child("Medieval_Legs",true,false)
 var sword: MeshInstance3D=actor._model.find_child("Sword",true,false)
 var shield: MeshInstance3D=actor._model.find_child("Shield",true,false)
 var shield_grip := -1
 for surface in shield.mesh.get_surface_count():
  if shield.get_active_material(surface).resource_name=="Weapon_ShieldGrip":shield_grip=surface
 check(shield_grip>=0,"Vanguard shield has a physical rear handgrip")
 var grip_surface := -1
 for surface in sword.mesh.get_surface_count():
  if sword.get_active_material(surface).resource_name=="Weapon_DarkGrip":grip_surface=surface
 check(grip_surface>=0,"Vanguard sword exports its leather grip for actual hand-contact QA")
 var minimum_foot := INF;var maximum_foot := -INF
 for clip in ["Aether_Ready","Aether_Run","Aether_Walk","Aether_Guard","Aether_SlashA","Aether_Bash","Roll","Death"]:
  player.play(actor._model_anims[clip])
  var duration: float=player.get_animation(actor._model_anims[clip]).length
  var clip_min := INF
  for step in 61:
   player.seek(duration*step/60.0,true)
   for mesh: MeshInstance3D in [feet,legs]:
    var box := Geometry.bounds(mesh)
    check(box.position.is_finite() and box.size.is_finite() and box.size.length()<3.6,"new lower-body remains finite and attached in "+clip)
   for hand in [{mesh=sword,surface=grip_surface,bone="Middle2.R",label="sword",limit=.075},{mesh=shield,surface=shield_grip,bone="Middle2.L",label="shield",limit=.065}]:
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
   if clip in ["Aether_Ready","Aether_Run","Aether_Walk","Aether_Guard"]:
    var box := Geometry.bounds(feet);clip_min=minf(clip_min,box.position.y);minimum_foot=minf(minimum_foot,box.position.y);maximum_foot=maxf(maximum_foot,box.position.y)
    check(box.position.y>=-.045,"boot sole does not bury in ground in "+clip+" at "+str(step)+" y="+str(box.position.y))
  if is_finite(clip_min):print("VANGUARD_CLIP_FLOOR ",clip," ",clip_min)
 player.play(actor._model_anims.Aether_Ready);player.seek(0,true)
 var sword_box := Geometry.bounds(sword);var head_box: AABB=actor._framing_bounds.head_bounds() if actor._framing_bounds!=null else AABB()
 check(sword_box.end.y<head_box.position.y,"Ready sword leaves the face unobstructed")
 check(sword_box.position.y>=-.02,"Ready sword tip clears ground")
 print("VANGUARD_FOOT_BOUNDS min=",minimum_foot," max=",maximum_foot)
 actor.free();print("Vanguard visual target: ",failed," failed");quit(1 if failed else 0)
