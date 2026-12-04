extends SceneTree
const Meshes := preload("res://client/art/landmark_meshes.gd")
var failed := 0
func check(ok: bool, label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func inspect(mesh: ArrayMesh, label: String, max_triangles: int) -> void:
 check(mesh!=null,label+" has geometry")
 if mesh==null:return
 var a := mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var uv: PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
 var tangents: PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
 check(vertices.size()<=max_triangles*3,label+" bounded triangles")
 check(uv.size()==vertices.size() and normals.size()==vertices.size() and tangents.size()==vertices.size()*4,label+" full UV/normal/tangent channels")
 for i in range(vertices.size()):
  check(vertices[i].is_finite() and normals[i].is_finite() and uv[i].is_finite(),label+" finite channels")
  check(absf(normals[i].length()-1)<.001,label+" unit normals")
  if tangents.size()>i*4+3:
   var t := Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2])
   check(t.is_finite() and absf(t.length()-1)<.002 and absf(t.dot(normals[i]))<.002,label+" orthonormal tangent")
 for i in range(0,vertices.size(),3):
  check((vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i]).length()>.000001,label+" no collapsed faces")
func normals_face(mesh: ArrayMesh, expected: Callable, label: String) -> void:
 var a := mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var bad := 0
 for i in range(vertices.size()):
  var target: Vector3=expected.call(vertices[i],i)
  if normals[i].dot(target)<=.05:bad+=1
 check(bad==0,label+" outward lighting/front faces: "+str(bad))

func directional_contract() -> void:
 normals_face(Meshes.stone(Vector3(1.7,.5,1.8),2),func(p: Vector3,_i: int) -> Vector3:return (p-Vector3(0,.25,0)).normalized(),"Stone sides/top")
 normals_face(Meshes.timber(3,1,.6),func(p: Vector3,_i: int) -> Vector3:return Vector3.UP if p.y>2.999 else Vector3(p.x,0,p.z).normalized(),"Timber sides/top")
 normals_face(Meshes.foliage(),func(p: Vector3,_i: int) -> Vector3:return p.normalized(),"Closed foliage")
 normals_face(Meshes.stump_rim(),func(_p: Vector3,_i: int) -> Vector3:return Vector3.UP,"Endgrain lip")
 normals_face(Meshes.cloth(),func(_p: Vector3,_i: int) -> Vector3:return Vector3.BACK,"Banner front")
 normals_face(Meshes.sigil(),func(_p: Vector3,_i: int) -> Vector3:return Vector3.BACK,"Sigil ring and centre")
 normals_face(Meshes.basin(),func(p: Vector3,i: int) -> Vector3:
  var band := i/(24*6)
  if band==3:return Vector3.UP
  return Vector3(p.x,0,p.z).normalized()*(-1 if band==4 else 1),"Spring outer/lip/inner")
 normals_face(Meshes.stump(),func(p: Vector3,i: int) -> Vector3:
  var axis := Vector3(.22*p.y/3.25,p.y,-.15*p.y/3.25)
  return (p-axis).normalized()*(-1 if i>=16*6*3 else 1),"Stump outer/inner")
 for side in [-1.0,1.0]:
  for segment in range(3):
   var mesh := Meshes.arch_segment(side,segment)
   var centre := mesh.get_aabb().get_center()
   normals_face(mesh,func(p: Vector3,_i: int) -> Vector3:return (p-centre).normalized(),"Arch segment")

func run() -> void:
 directional_contract()
 inspect(Meshes.stone(Vector3(1.7,.5,1.8),2),"masonry",80)
 check(Meshes.stone(Vector3(1.7,.5,1.8),2)==Meshes.stone(Vector3(1.7,.5,1.8),2),"Static geometry reused")
 inspect(Meshes.timber(4.5,.95,.55,.25),"curved timber",160)
 inspect(Meshes.basin(),"recessed spring",240)
 inspect(Meshes.stump(),"hollow stump",260)
 inspect(Meshes.stump_rim(),"cut endgrain",40)
 inspect(Meshes.foliage(),"foliage",180)
 var edges := {}
 var leaf_vertices: PackedVector3Array=Meshes.foliage().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 for i in range(0,leaf_vertices.size(),3):
  for j in range(3):
   var a := str(leaf_vertices[i+j].snapped(Vector3.ONE*.00001));var b := str(leaf_vertices[i+(j+1)%3].snapped(Vector3.ONE*.00001))
   var key := a+"/"+b if a<b else b+"/"+a
   edges[key]=int(edges.get(key,0))+1
 var open_edges := 0
 for count_value in edges.values():
  if count_value!=2:open_edges+=1
 check(open_edges==0,"Foliage rings and caps share closed edges: "+str(open_edges))
 for side in [-1.0,1.0]:
  for segment in range(3):inspect(Meshes.arch_segment(side,segment),"arch segment",40)
 inspect(Meshes.cloth(),"draped banner",160)
 var bowl := Meshes.basin().surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
 var inner_lip := 0
 for v in bowl:
  check(Vector2(v.x,v.z).length()<=2.001 and v.y<=.551,"Spring within existing blocker")
  if Vector2(v.x,v.z).length()<1.6 and v.y>.5:inner_lip+=1
 check(inner_lip>20,"Spring has actual inner rim above recessed water")
 var world := preload("res://content/worlds.gd").make(&"emerald_forest")
 var view := preload("res://client/world/forest_view.gd").new(world)
 root.add_child(view)
 await process_frame
 var layer := view.get_node("Landmarks")
 var all_triangles := 0
 var all_parts := 0
 for data in world.landmarks:
  var group: Node3D=layer.get_node(String(data.area).capitalize()+"Landmark")
  var outside := 0
  var worst := 0.0
  for part: MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
   all_parts+=1
   var arrays := part.mesh.surface_get_arrays(0)
   var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   all_triangles+=(indices.size() if not indices.is_empty() else vertices.size())/3
   for vertex in vertices:
    var point := part.global_transform*vertex-group.global_position
    if point.y<.25 or point.y>1.8:continue # low ground dressing and overhead branches
    var nearest := INF
    for blocker in data.blockers:
     if point.y>float(blocker.height)+.05:continue
     nearest=minf(nearest,Vector2(point.x,point.z).distance_to(blocker.offset)-float(blocker.radius))
    if nearest>.04:outside+=1;worst=maxf(worst,nearest)
  check(outside==0,"Solid body-height visual stays within shared "+String(data.area)+" blockers: "+str(outside)+" worst="+str(worst))
 check(all_parts<=110 and all_triangles<=10000,"Primary landmark family bounded parts/triangles")
 print("Primary landmark cost: ",all_parts," parts / ",all_triangles," triangles (not FPS)")
 var mapped := 0
 for group in layer._occluders:
  for material: ShaderMaterial in group.materials:
   if material.get_shader_parameter("use_surface"):
    mapped+=1
    var tex: Texture2D=material.get_shader_parameter("surface_map")
    var normal: Texture2D=material.get_shader_parameter("normal_map")
    check(tex!=null and normal!=null,"Cutaway preserves authored maps")
    check(tex.get_width()==512 and normal.get_width()==512,"Shared512 maps imported")
    check(tex.get_image().has_mipmaps() and normal.get_image().has_mipmaps(),"Landmark maps have mips")
 check(mapped>=4,"Stone and bark survive cutaway conversion")
 view.queue_free()
 await process_frame
 print("Landmark art geometry/materials: ",failed," failed")
 quit(1 if failed else 0)
