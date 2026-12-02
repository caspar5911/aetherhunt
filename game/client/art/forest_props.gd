extends RefCounted
## Original modular dressing. No collision: all combat obstacles stay owned by world data.
static func material(color: String, emission: bool = false) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_color = Color(color)
 m.roughness = 0.88
 if emission:
  m.emission_enabled = true
  m.emission = Color(color) * 0.55
 return m
static func part(parent: Node3D, mesh: Mesh, at: Vector3, color: String, scale_value: Vector3 = Vector3.ONE) -> MeshInstance3D:
 var n := MeshInstance3D.new()
 n.mesh = mesh
 n.position = at
 n.scale = scale_value
 n.material_override = material(color)
 parent.add_child(n)
 return n
static func rock(parent: Node3D, at: Vector3, size: Vector3, color: String) -> void:
 var shape := SphereMesh.new()
 shape.radius = 1.0
 shape.height = 2.0
 shape.radial_segments = 9
 shape.rings = 4
 var node := part(parent,shape,at,color,size)
 node.rotation.y = at.x * 1.17
static func pole(parent: Node3D, at: Vector3, height: float, radius: float, color: String) -> void:
 var m := CylinderMesh.new()
 m.top_radius = radius * 0.75
 m.bottom_radius = radius
 m.height = height
 m.radial_segments = 8
 part(parent,m,at,color)
static func camp(parent: Node3D, center: Vector2) -> void:
 var c := Vector3(center.x,0,center.y)
 # Canvas shelter with tall wooden uprights and warm bronze pennants.
 for side in [-1.0,1.0]:
  pole(parent,c+Vector3(-5+side*1.65,1.35,-3),2.7,0.10,"574b3c")
  var flag := PrismMesh.new()
  flag.size = Vector3(.58,1.2,.06)
  part(parent,flag,c+Vector3(-5+side*1.65,2.5,-2.85),"386d70")
 var roof := PrismMesh.new()
 roof.size = Vector3(3.8,1.35,3.8)
 part(parent,roof,c+Vector3(-5,2.6,-3),"477b79")
 var trim := BoxMesh.new()
 trim.size = Vector3(4.0,.12,.15)
 part(parent,trim,c+Vector3(-5,1.95,-1.1),"c6a76c")
 var fire := c+Vector3(3,0,-2)
 for i in 9:
  var a := float(i)*TAU/9.0
  rock(parent,fire+Vector3(cos(a)*.8,.13,sin(a)*.8),Vector3(.3,.2,.25),"647875")
 for side in [-1.0,1.0]:
  var log_mesh := CylinderMesh.new()
  log_mesh.top_radius = .14
  log_mesh.bottom_radius = .17
  log_mesh.height = 1.5
  log_mesh.radial_segments = 8
  var log_node := part(parent,log_mesh,fire+Vector3(0,.2,0),"66503c")
  log_node.rotation = Vector3(PI/2,side*.65,0)
 # Stacked supplies stay on the tent side, outside the combat approach.
 for i in 3:
  var crate := BoxMesh.new()
  crate.size = Vector3(.8,.7,.8)
  part(parent,crate,c+Vector3(-7.2,.35+floori(i/2)*.7,-2+float(i%2)),"80694c")
static func nest(parent: Node3D, center: Vector2) -> void:
 var c := Vector3(center.x,0,center.y)
 for i in 12:
  var a := float(i)*TAU/12.0
  var at := c+Vector3(cos(a)*5.7,.2,sin(a)*5.7)
  rock(parent,at,Vector3(.55,.38,.6),"536b60")
  if i%3==0:
   var crystal := PrismMesh.new()
   crystal.size = Vector3(.28,.8,.28)
   var node := part(parent,crystal,at+Vector3(0,.55,0),"6cbbb1")
   node.rotation.z = .25*cos(a)
static func fern_mesh() -> ArrayMesh:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for blade in 7:
  var a := float(blade)*TAU/7.0
  var dir := Vector3(cos(a),0,sin(a))
  var cross_dir := Vector3(-sin(a),0,cos(a))
  var root := Vector3.ZERO
  var tip := dir*.6+Vector3(0,.28+float(blade%2)*.14,0)
  var mid := dir*.27+Vector3(0,.3,0)
  var left := mid-cross_dir*.11
  var right := mid+cross_dir*.11
  for v in [root,left,tip,root,tip,right]:
   st.set_normal(Vector3.UP)
   st.add_vertex(v)
 st.generate_normals()
 return st.commit()
