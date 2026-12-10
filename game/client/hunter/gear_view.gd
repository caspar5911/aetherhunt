extends RefCounted
## Per-instance cosmetic presentation. Only known server/profile recipe identities enter this view.
const Gear := preload("res://simulation/gear_identity.gd")
const Recipes := preload("res://content/progression_content.gd")
const Styles := preload("res://client/hunter/gear_styles.gd")
const TEXTURES := {
 "bristleback":preload("res://assets/textures/equipment/gear_bristleback.png"),
 "moss_golem":preload("res://assets/textures/equipment/gear_moss_golem.png"),
 "bogfrog":preload("res://assets/textures/equipment/gear_bogfrog.png"),
 "gloomling":preload("res://assets/textures/equipment/gear_gloomling.png"),
 "emberwing":preload("res://assets/textures/equipment/gear_emberwing.png"),
 "sporeling":preload("res://assets/textures/equipment/gear_sporeling.png")}
var _owner: CharacterBody3D
var _skeleton: Skeleton3D
var _materials: Array=[]
var _crest: BoneAttachment3D
var _crest_meshes: Array[MeshInstance3D]=[]
var _identity := {}
var _recipes := Recipes.recipes()
func _init(actor: CharacterBody3D,model: Node3D,skeleton: Skeleton3D) -> void:
 _owner=actor;_skeleton=skeleton
 for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  for surface in mesh.mesh.get_surface_count():
   var mat := mesh.get_active_material(surface) as StandardMaterial3D
   if mat==null:continue
   var name := mat.resource_name;var slot := ""
   if name=="Craft_HelmAtlas":slot="helm"
   elif name=="Craft_BootsAtlas":slot="boots"
   elif name=="Craft_EquipmentAtlas":slot="body"
   elif name.begins_with("Weapon_"):slot="weapon"
   elif not name.begins_with("Skin") and not name.begins_with("Hair") and name!="Black":
    if String(mesh.name).ends_with("_Body") or String(mesh.name).ends_with("_Legs"):slot="body"
    elif String(mesh.name).ends_with("_Feet"):slot="boots"
   if slot.is_empty():continue
   _materials.append({material=mat,slot=slot,name=name,colour=mat.albedo_color,texture=mat.albedo_texture,
    emission=[mat.emission_enabled,mat.emission,mat.emission_energy_multiplier]})
func apply(identity: Dictionary,weapon: String) -> bool:
 if not Gear.valid(identity,weapon,_recipes):return false
 if identity==_identity:return true
 _identity=identity.duplicate(true)
 for entry: Dictionary in _materials:
  var mat: StandardMaterial3D=entry.material
  mat.albedo_color=entry.colour;mat.albedo_texture=entry.texture
  mat.emission_enabled=entry.emission[0];mat.emission=entry.emission[1];mat.emission_energy_multiplier=entry.emission[2]
  var recipe: String=identity[entry.slot]
  if not recipe.is_empty():
   var family: String=_recipes[recipe].species;var style: Dictionary=Styles.FAMILIES[family]
   if entry.name.begins_with("Craft_"):
    mat.albedo_texture=TEXTURES[family];mat.albedo_color=Color.WHITE
   else:
    var accent: bool=entry.name in ["Weapon_Bronze","Weapon_Aether","Weapon_IvorySteel","Gold","Orange"]
    mat.albedo_color=Color(style.accent if accent else style.primary)
   # (upgraded weapons glow, brighter with every level: an upgrade you can see)
   var level: int=preload("res://content/progression_content.gd").level_of(recipe)
   if entry.slot=="weapon" and level>=2 and entry.name=="Weapon_Aether":
    mat.emission_enabled=true;mat.emission=Color(style.accent);mat.emission_energy_multiplier=[0.0,0.0,.35,.7,1.2][mini(level,4)]
  _owner._base_emission[mat.get_instance_id()]=[mat.emission_enabled,mat.emission,mat.emission_energy_multiplier]
 _clear_crest()
 if not identity.helm.is_empty():_build_crest(String(_recipes[identity.helm].species))
 return true
func _clear_crest() -> void:
 for mesh: MeshInstance3D in _crest_meshes:
  var mat := mesh.material_override as StandardMaterial3D
  _owner._model_mats.erase(mat);_owner._base_emission.erase(mat.get_instance_id())
 _crest_meshes.clear()
 if is_instance_valid(_crest):_crest.free()
 _crest=null
func _part(parent: Node3D,mesh: PrimitiveMesh,at: Vector3,rotation: Vector3,colour: Color) -> MeshInstance3D:
 var node := MeshInstance3D.new();node.mesh=mesh;node.position=at;node.rotation_degrees=rotation
 var mat := StandardMaterial3D.new();mat.albedo_color=colour;mat.roughness=.65;mat.rim_enabled=true;mat.rim=.2
 mat.next_pass=preload("res://client/monster/bristleback_view.gd")._ink_pass()
 node.material_override=mat;parent.add_child(node);_crest_meshes.append(node)
 _owner._model_mats.append(mat);_owner._base_emission[mat.get_instance_id()]=[false,Color.BLACK,1.0]
 return node
func _cone(radius: float,height: float,top: float=0.0) -> CylinderMesh:
 var mesh := CylinderMesh.new();mesh.top_radius=top;mesh.bottom_radius=radius;mesh.height=height;mesh.radial_segments=6;return mesh
func _build_crest(species: String) -> void:
 if _skeleton==null or _skeleton.find_bone("Head")<0 or _owner._framing_bounds==null:return
 var style: Dictionary=Styles.FAMILIES[species];var pale := Color(style.light);var accent := Color(style.accent)
 var box: AABB=_owner._framing_bounds.head_bounds()
 _crest=BoneAttachment3D.new();_crest.bone_name="Head";_skeleton.add_child(_crest)
 var holder := Node3D.new();_crest.add_child(holder)
 # Convert a metre-sized, actor-oriented crest into the imported bone's scaled local frame once.
 var bone: Transform3D=_skeleton.global_transform*_skeleton.get_bone_global_pose(_skeleton.find_bone("Head"))
 var origin: Vector3=box.get_center()+Vector3(0,box.size.y*.5-.19,0)+_owner.global_transform.basis*Vector3(0,0,-.10)
 holder.transform=bone.affine_inverse()*Transform3D(_owner.global_transform.basis.orthonormalized(),origin)
 match style.crest:
  "tusks":
   for side in [-1,1]:_part(holder,_cone(.075,.29),Vector3(side*.19,.07,0),Vector3(0,0,-side*24),pale)
  "leaves":
   for i in [-1,0,1]:
    var leaf := PrismMesh.new();leaf.size=Vector3(.12,.26,.08)
    _part(holder,leaf,Vector3(i*.12,.10,0),Vector3(-15,i*20,-i*25),accent)
  "eyes":
   for side in [-1,1]:
    var gem := SphereMesh.new();gem.radius=.095;gem.height=.15;gem.radial_segments=8;gem.rings=4
    _part(holder,gem,Vector3(side*.17,.06,-.01),Vector3.ZERO,accent)
  "thorns":
   for i in [-1,0,1]:_part(holder,_cone(.06,.31 if i==0 else .22),Vector3(i*.13,.10,0),Vector3(0,0,-i*30),accent)
  "wings":
   for side in [-1,1]:
    var wing := PrismMesh.new();wing.size=Vector3(.13,.31,.065)
    _part(holder,wing,Vector3(side*.17,.10,0),Vector3(0,side*20,-side*40),accent)
  "caps":
   for i in [-1,0,1]:
    _part(holder,_cone(.035,.12,.035),Vector3(i*.13,.03,0),Vector3.ZERO,pale)
    _part(holder,_cone(.095,.08),Vector3(i*.13,.12,0),Vector3.ZERO,accent)
func framing_points() -> Array[Vector3]:
 var points: Array[Vector3]=[]
 for mesh: MeshInstance3D in _crest_meshes:
  var box: AABB=mesh.global_transform*mesh.get_aabb()
  for i in 8:points.append(box.get_endpoint(i))
 return points
