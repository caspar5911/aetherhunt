extends Node3D
## Original metre-scale landmarks with shared component collision and view-aware cutaway.
const Placement := preload("res://client/art/landmark_placement.gd")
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


func _mat(color: String, glow: bool=false) -> StandardMaterial3D:
 var key := color+str(glow)
 if not _materials.has(key):
  var material := Props.material(color,glow)
  material.cull_mode=BaseMaterial3D.CULL_DISABLED
  _materials[key]=material
 return _materials[key]

func _part(parent: Node3D, mesh: Mesh, at: Vector3, color: String, glow: bool=false) -> MeshInstance3D:
 var part := MeshInstance3D.new()
 part.mesh=mesh
 part.position=at
 part.material_override=_mat(color,glow)
 parent.add_child(part)
 return part

func _stone(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
 # Eight-corner stone prism, bevelled ring profile: light catches the crown and foot edges.
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var outline := [Vector2(-.38,-.5),Vector2(.38,-.5),Vector2(.5,-.38),Vector2(.5,.38),Vector2(.38,.5),Vector2(-.38,.5),Vector2(-.5,.38),Vector2(-.5,-.38)]
 var rings := []
 for spec in [Vector2(.9,0),Vector2(1,.07),Vector2(.96,.93),Vector2(.82,1)]:
  var ring := []
  for point in outline:ring.append(Vector3(point.x*size.x*spec.x,size.y*spec.y,point.y*size.z*spec.x))
  rings.append(ring)
 for i in range(3):
  for j in range(8):
   var k := (j+1)%8
   for v in [rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][j],rings[i+1][k],rings[i][k]]:st.add_vertex(v)
 for j in range(1,7):
  for v in [rings[3][0],rings[3][j+1],rings[3][j]]:st.add_vertex(v)
 st.generate_normals()
 return _part(parent,st.commit(),at,color)

func _beam(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: String) -> void:
 var cylinder := CylinderMesh.new()
 cylinder.top_radius=radius*.6
 cylinder.bottom_radius=radius
 cylinder.height=a.distance_to(b)
 cylinder.radial_segments=9
 var part := _part(parent,cylinder,(a+b)/2,color)
 part.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _rune(parent: Node3D, at: Vector3, size: float) -> void:
 var gem := PrismMesh.new()
 gem.size=Vector3(.3*size,1.0*size,.15)
 _part(parent,gem,at,"76bdb8",true)

func _broken_arch(parent: Node3D) -> void:
 for side in [-1.0,1.0]:
  _stone(parent,Vector3(side*2,0,0),Vector3(1.7,.5,1.8),"536c64")
  for tier in range(3):
   var block := _stone(parent,Vector3(side*2,.5+tier*1.15,0),Vector3(1.2,1.1,1.2),"788e81" if tier%2==0 else "647e75")
   block.rotation.z=side*.035*float(tier)
  _stone(parent,Vector3(side*1.65,3.85,0),Vector3(2.1,.65,1.3),"84998a")
  _rune(parent,Vector3(side*2,2.3,.64),.8)
 # A floating-free broken centre: fragments rest on the ground, never imply a traversable doorway.
 var fallen := _stone(parent,Vector3(.1,0,.8),Vector3(1.4,.6,1.3),"60766c")
 fallen.rotation.y=.65
 for side in [-1.0,1.0]:
  var rubble := _stone(parent,Vector3(side*.85,0,-.6),Vector3(1.8,1.3,1.8),"60766c")
  rubble.rotation.z=side*.16

func _old_tree(parent: Node3D) -> void:
 _beam(parent,Vector3.ZERO,Vector3(.4,4.5,0),.95,"514633")
 _beam(parent,Vector3(.4,4.2,0),Vector3(-.1,8.0,-.3),.65,"665b3c")
 for side in [-1.0,1.0]:
  _beam(parent,Vector3(.2,4.7,0),Vector3(side*2.2,6.1,.4),.4,"665b3c")
  _beam(parent,Vector3(0,.9,0),Vector3(side*2.7,.1,1),.36,"514633")
 var crown := SphereMesh.new()
 crown.radius=1
 crown.height=2
 crown.radial_segments=12
 crown.rings=5
 for at in [Vector3(-1.6,7.4,0),Vector3(1.4,7.8,.3),Vector3(0,9.2,-.4)]:
  var leaves := _part(parent,crown,at,"345b49")
  leaves.scale=Vector3(2,1.3,1.7)
 _rune(parent,Vector3(.1,3.2,1.0),.9)

func _spring_ruin(parent: Node3D) -> void:
 _stone(parent,Vector3(-1.0,0,-.3),Vector3(2.7,1.2,2),"4c6b66")
 _stone(parent,Vector3(.65,0,-.25),Vector3(1.5,3.6,1.6),"708f80")
 _stone(parent,Vector3(.8,3.6,-.25),Vector3(1.8,.5,1.9),"9aab8b")
 _rune(parent,Vector3(.65,2.3,.61),1.1)
 var basin := CylinderMesh.new()
 basin.top_radius=1.8
 basin.bottom_radius=2
 basin.height=.4
 basin.radial_segments=12
 _part(parent,basin,Vector3(0,.2,1),"4e706a")
 var water := CylinderMesh.new()
 water.top_radius=1.6
 water.bottom_radius=1.6
 water.height=.025
 water.radial_segments=20
 _part(parent,water,Vector3(0,.42,1),"477c7b")
 for i in range(4):_stone(parent,Vector3(-1.4+i*.9,0,2.2),Vector3(.65,.4,.65),"839983")

func _uprooted_stump(parent: Node3D) -> void:
 for i in range(7):
  var angle := TAU*i/7
  _beam(parent,Vector3(cos(angle)*.6,.16,sin(angle)*.6),Vector3(cos(angle)*3,.025,sin(angle)*3),.09,"68553b")
 _beam(parent,Vector3(0,0,0),Vector3(.45,3.4,-.4),1.1,"4f4935")
 for side in [-1.0,1.0]:
  _beam(parent,Vector3(.2,2.5,0),Vector3(side*1.6,3.1,.4),.35,"746547")
 _stone(parent,Vector3(0,0,1.8),Vector3(1.8,.25,1),"42624d")

func _camp_beacon(parent: Node3D) -> void:
 _stone(parent,Vector3.ZERO,Vector3(2.2,.5,2.2),"6b8070")
 for side in [-1.0,1.0]:
  _beam(parent,Vector3(side*.75,.5,0),Vector3(side*.75,4.2,0),.13,"5b4b35")
 var flag := BoxMesh.new()
 flag.size=Vector3(1.5,1.6,.08)
 _part(parent,flag,Vector3(0,3.2,0),"427f7b")
 _rune(parent,Vector3(0,3.2,.09),.85)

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
