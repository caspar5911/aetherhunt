extends Node3D
## Original metre-scale landmarks with shared component collision and view-aware cutaway.
const Placement := preload("res://client/art/landmark_placement.gd")
const Meshes := preload("res://client/art/landmark_meshes.gd")
const Props := preload("res://client/art/forest_props.gd")
var world: RefCounted
var placements: Array[Dictionary] = []
var islands: Array[Dictionary] = []
var _materials := {}
var _occluders: Array[Dictionary] = []
var _observer: Node3D
var _camera: Camera3D

func _ready() -> void:
 process_priority=120 # camera framing updates at100 after actor poses
 # Primary landmarks live inside each clearing as shared, collidable islands.
 for data in world.landmarks:
  var group := Node3D.new()
  group.name=String(data.area).capitalize()+"Landmark"
  group.position=Vector3(data.centre.x,0,data.centre.y)
  islands.append({at=data.centre,radius=data.radius,area=data.area})
  add_child(group)
  match data.kind:
   &"arch":_broken_arch(group)
   &"old_tree":_old_tree(group)
   &"spring":_spring_ruin(group)
   &"stump":_uprooted_stump(group)
  _register_occluder(group)
 # The camp banner remains beyond the edge; the GLM helper rejects route-overlapping anchors.
 var camp_area: Dictionary=world.area(world.camp_area)
 var anchor := Placement.find_anchor(world,camp_area.centre,float(camp_area.radius)+4.0,3.0,PI/2)
 if anchor.found:
  var beacon := Node3D.new()
  beacon.name="CampBeacon"
  beacon.position=Vector3(anchor.at.x,0,anchor.at.y)
  add_child(beacon)
  placements.append({at=anchor.at,radius=3.0,area=world.camp_area})
  _camp_beacon(beacon)
 _camp_paving()
 _nest_litter()

func set_observer(observer: Node3D, camera: Camera3D) -> void:
 _observer=observer
 _camera=camera

func _process(delta: float) -> void:
 _update_occlusion(delta)

func _register_occluder(group: Node3D) -> void:
 var boxes: Array[AABB] = []
 var materials := {}
 for part in group.find_children("*","MeshInstance3D",true,false):
  var mesh := part as MeshInstance3D
  boxes.append((mesh.global_transform*mesh.get_aabb()).grow(.2))
  var original := mesh.material_override as StandardMaterial3D
  if original==null:continue
  var key := original.get_instance_id()
  if not materials.has(key):
   var shader := ShaderMaterial.new()
   shader.shader=preload("res://client/art/scenery_cutaway.gdshader")
   shader.set_shader_parameter("cut_height",group.global_position.y+1.1)
   shader.set_shader_parameter("base_color",original.albedo_color)
   shader.set_shader_parameter("roughness_value",original.roughness)
   shader.set_shader_parameter("specular_value",original.metallic_specular)
   shader.set_shader_parameter("use_surface",original.albedo_texture!=null)
   if original.albedo_texture!=null:shader.set_shader_parameter("surface_map",original.albedo_texture)
   shader.set_shader_parameter("use_normal",original.normal_enabled and original.normal_texture!=null)
   if original.normal_texture!=null:shader.set_shader_parameter("normal_map",original.normal_texture)
   shader.set_shader_parameter("normal_strength",original.normal_scale)
   shader.set_shader_parameter("glow_color",original.emission*original.emission_energy_multiplier if original.emission_enabled else Color.BLACK)
   materials[key]=shader
  mesh.material_override=materials[key]
 _occluders.append({boxes=boxes,materials=materials.values(),amount=0.0})

func _update_occlusion(delta: float) -> void:
 if not is_instance_valid(_observer) or not is_instance_valid(_camera):return
 var body := _observer.global_position+Vector3.UP*.9
 var head := _observer.global_position+Vector3.UP*1.8
 var origin := _camera.global_position
 for group in _occluders:
  var blocked := false
  for box: AABB in group.boxes:
   if box.intersects_segment(origin,body)!=null or box.intersects_segment(origin,head)!=null:blocked=true;break
  var next_amount := move_toward(float(group.amount),1.0 if blocked else 0.0,maxf(0,delta)*8.0)
  if is_equal_approx(next_amount,float(group.amount)):continue
  group.amount=next_amount
  for material: ShaderMaterial in group.materials:material.set_shader_parameter("cutaway",group.amount)


func _mat(color: String, glow: bool=false, kind: String="plain") -> StandardMaterial3D:
 var key := color+str(glow)+kind
 if not _materials.has(key):
  var material := Props.material(color,glow)
  material.cull_mode=BaseMaterial3D.CULL_DISABLED
  material.metallic_specular=.12
  if kind in ["stone","bark","water","foliage","endgrain"]:
   material.roughness=1.0
   material.albedo_texture=load("res://assets/textures/landmarks/"+kind+"_surface.png")
   material.normal_enabled=true
   material.normal_texture=load("res://assets/textures/landmarks/"+kind+"_normal.png")
   material.normal_scale=.55
   material.roughness_texture=material.albedo_texture
   material.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
   material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  _materials[key]=material
 return _materials[key]

func _part(parent: Node3D, mesh: Mesh, at: Vector3, color: String, glow: bool=false, kind: String="plain") -> MeshInstance3D:
 var part := MeshInstance3D.new()
 part.mesh=mesh
 part.position=at
 part.material_override=_mat(color,glow,kind)
 parent.add_child(part)
 return part

func _stone(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
 var variant := absi(roundi(at.x*7+at.y*11+at.z*13))%7
 return _part(parent,Meshes.stone(size,variant),at,color,false,"stone")

func _beam(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: String, bend: float=0.0, tip_ratio: float=.6) -> void:
 var part := _part(parent,Meshes.timber(a.distance_to(b),radius,radius*tip_ratio,bend),a,color,false,"bark")
 part.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _rune(parent: Node3D, at: Vector3, size: float) -> void:
 var mark := _part(parent,Meshes.sigil(),at,"76bdb8",true)
 mark.scale=Vector3(size,size,1)

func _broken_arch(parent: Node3D) -> void:
 for side in [-1.0,1.0]:
  _stone(parent,Vector3(side*2,0,0),Vector3(1.7,.38,1.8),"819380")
  _stone(parent,Vector3(side*2,.38,0),Vector3(1.42,.18,1.46),"b3baa0")
  for tier in range(2):
   var block := _stone(parent,Vector3(side*2,.56+tier*1.07,0),Vector3(1.18,1.03,1.18),"a6b49e" if tier%2==0 else "8c9e88")
   block.rotation.z=side*.025*float(tier)
   # Shallow sunken joints and narrow raised front mouldings make purposeful masonry.
   for edge in [-1.0,1.0]:_stone(parent,Vector3(side*2+edge*.43,.63+tier*1.07,.575),Vector3(.11,.87,.07),"b6bea1")
  _stone(parent,Vector3(side*2,2.7,0),Vector3(1.5,.25,1.44),"bdc5a8")
  for segment in range(3):_part(parent,Meshes.arch_segment(side,segment),Vector3.ZERO,"abb99d" if segment%2==0 else "95a88b",false,"stone")
  _rune(parent,Vector3(side*2,2.35,.64),.72)
 var fallen := _stone(parent,Vector3(.1,0,.8),Vector3(1.4,.56,1.3),"83947c")
 fallen.rotation.y=.65
 for side in [-1.0,1.0]:
  var rubble := _stone(parent,Vector3(side*.42,0,-.6),Vector3(1.3,1.25,1.5),"778e76")
  rubble.rotation.z=side*.12

func _old_tree(parent: Node3D) -> void:
 _beam(parent,Vector3.ZERO,Vector3(-.1,8,-.3),.77,"897650",.36,.38)
 for side in [-1.0,1.0]:
  _beam(parent,Vector3(.25,4.7,-.16),Vector3(side*2.2,7.2,.4),.32,"938056",side*.12,.3)
  _beam(parent,Vector3(0,.65,0),Vector3(side*1.2,.24,.45),.27,"80704c",side*.08,.25)
  _beam(parent,Vector3(side*1.2,.24,.45),Vector3(side*2.7,.04,1),.1,"80704c",side*.05,.12)
 # Interlocked, asymmetrical foliage masses; opaque faceted lobes avoid alpha overdraw.
 var crown := Meshes.foliage()
 var crowns := [Vector3(-1.7,7.3,.05),Vector3(1.6,7.65,.25),Vector3(-.3,9,-.4),Vector3(-2.45,7.1,-.5),Vector3(2.25,7.5,-.65),Vector3(.2,7.9,1.1),Vector3(-1.3,8.55,-1.1),Vector3(1.05,8.6,-.8),Vector3(-2,7.8,.8),Vector3(1.5,8.15,1),Vector3(-.35,9.65,-.3)]
 var colors := ["3b5944","466345","486c49","304d3c"]
 for i in range(crowns.size()):
  var leaves := _part(parent,crown,crowns[i],colors[i%colors.size()],false,"foliage")
  leaves.scale=Vector3(1.25+.25*sin(i*1.7),.8+.17*cos(i),1.12)
  leaves.rotation.y=i*1.7
 # An inset stone votive at the old root, rather than a floating luminous marker.
 _stone(parent,Vector3(.1,1.95,.72),Vector3(.56,1.2,.19),"9aa88a")
 _rune(parent,Vector3(.1,2.55,.87),.68)

func _spring_ruin(parent: Node3D) -> void:
 _stone(parent,Vector3(-1,0,-.3),Vector3(2.35,1.15,1.75),"7c9882")
 _stone(parent,Vector3(.65,0,-.25),Vector3(1.4,.35,1.45),"a8b99c")
 for tier in range(3):_stone(parent,Vector3(.65,.35+tier*1.04,-.25),Vector3(1.32,1.0,1.4),"9aac92" if tier%2==0 else "b0bda0")
 _stone(parent,Vector3(.65,3.48,-.25),Vector3(1.7,.32,1.8),"c3cbaa")
 _stone(parent,Vector3(.78,3.8,-.25),Vector3(1.6,.25,1.65),"8fa58b")
 for edge in [-1.0,1.0]:_stone(parent,Vector3(.65+edge*.49,.6,.46),Vector3(.11,2.6,.08),"c1c8a6")
 _rune(parent,Vector3(.65,2.3,.52),.9)
 _part(parent,Meshes.basin(),Vector3(0,0,1),"96ad94",false,"stone")
 var water := CylinderMesh.new()
 water.top_radius=1.5;water.bottom_radius=1.5;water.height=.025;water.radial_segments=32
 var pool := _part(parent,water,Vector3(0,.36,1),"ffffff",false,"water")
 var water_material := (pool.material_override.duplicate() as StandardMaterial3D)
 water_material.roughness=1.0;water_material.metallic_specular=.55;water_material.normal_scale=.22
 pool.material_override=water_material
 # Concentric low inlays are geometry above water, still below the containing lip.
 var ring := TorusMesh.new()
 ring.inner_radius=1.17;ring.outer_radius=1.2;ring.rings=32;ring.ring_segments=6
 _part(parent,ring,Vector3(0,.384,1),"72b9a8")

func _uprooted_stump(parent: Node3D) -> void:
 for i in range(7):
  var angle := TAU*i/7
  _beam(parent,Vector3(cos(angle)*.6,.12,sin(angle)*.6),Vector3(cos(angle)*2.3,.025,sin(angle)*2.3),.045,"9d8356",.1,.38)
 _part(parent,Meshes.stump(),Vector3.ZERO,"8d7952",false,"bark")
 _part(parent,Meshes.stump_rim(),Vector3.ZERO,"b69a69",false,"endgrain")
 var hollow := CylinderMesh.new()
 hollow.top_radius=.44;hollow.bottom_radius=.44;hollow.height=.02;hollow.radial_segments=16
 _part(parent,hollow,Vector3(.18,2.44,-.12),"292e23")
 for side in [-1.0,1.0]:_beam(parent,Vector3(.2,2.5,0),Vector3(side*1.6,3.1,.4),.28,"a38b5c",side*.1)
 _stone(parent,Vector3(0,0,1.8),Vector3(1.8,.15,1),"66835c")

func _camp_beacon(parent: Node3D) -> void:
 _stone(parent,Vector3.ZERO,Vector3(2.2,.35,2.2),"a1ac8b")
 _stone(parent,Vector3(0,.35,0),Vector3(1.95,.16,1.9),"c0bd96")
 for side in [-1.0,1.0]:
  _beam(parent,Vector3(side*.75,.5,0),Vector3(side*.75,4.2,0),.12,"9b8153")
 _beam(parent,Vector3(-.85,4.13,0),Vector3(.85,4.13,0),.085,"b5a075")
 var flag := _part(parent,Meshes.cloth(),Vector3(0,4.03,.07),"ffffff")
 var canvas := (_mat("ffffff").duplicate() as StandardMaterial3D)
 canvas.albedo_texture=preload("res://assets/textures/landmarks/camp_banner.png")
 flag.material_override=canvas

func _camp_paving() -> void:
 for i in range(7):
  var at: Vector2=world.camp+Vector2(-.2 if i%2==0 else .2,3-float(i)*1.6)
  if not world.inside(at,1):continue
  var paver := _stone(self,Vector3(at.x,-.15,at.y),Vector3(1.6,.18,1.2),"89907b")
  paver.rotation.y=.08*sin(float(i)*2)

func _nest_litter() -> void:
 # Low scrape litter follows the real nest centre; no raised circular floor or fake rock blockers.
 for i in range(23):
  var angle := i*2.39996
  var dist := 2.4+fmod(float(i)*1.37,4.8)
  var at: Vector2=world.nest+Vector2.from_angle(angle)*dist
  if not world.inside(at,.7):continue
  _beam(self,Vector3(at.x,.015,at.y),Vector3(at.x+.65*cos(angle),.025,at.y+.65*sin(angle)),.025,"675735")
