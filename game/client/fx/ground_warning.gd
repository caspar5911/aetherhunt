extends MeshInstance3D
## One source-shaped footprint, one alpha draw. Geometry is local; moving/turning updates only its transform.
const Footprint := preload("res://client/fx/ground_footprint.gd")
const ShaderSource := preload("res://client/fx/ground_warning.gdshader")
var progress := 0.0
var build_count := 0
var _key: Array=[]
var outline := PackedVector2Array()
func _init() -> void:
 var mat := ShaderMaterial.new();mat.shader=ShaderSource;material_override=mat
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func update_shape(shape: Dictionary,value: float) -> void:
 progress=clampf(value,0,1)
 material_override.set_shader_parameter("progress",progress)
 if shape.is_empty():visible=false;return
 var kind: StringName=shape.kind
 var radius := float(shape.get("radius",0));var length := float(shape.get("length",0));var half_width := float(shape.get("half_width",0));var angle := float(shape.get("half_angle",0))
 var facing: Vector2=shape.get("facing",Vector2.DOWN)
 var at: Vector2=shape.get("centre",shape.get("start",Vector2.ZERO))
 if kind==&"cross":
  if shape.arms.size()!=4:visible=false;return
  var arm: Dictionary=shape.arms[0];length=float(arm.length);half_width=float(arm.half_width);facing=arm.facing
 if not at.is_finite() or not facing.is_finite() or facing.length_squared()<.00001:visible=false;return
 if kind==&"cross" and (not is_finite(length) or not is_finite(half_width) or length<=half_width or half_width<=0):visible=false;return
 var key := [kind,radius,length,half_width,angle]
 if key!=_key:
  _key=key
  if kind==&"cross":
   if length<=half_width or half_width<=0:visible=false;return
   var w := half_width;var l := length
   outline=PackedVector2Array([Vector2(-w,-l),Vector2(w,-l),Vector2(w,-w),Vector2(l,-w),Vector2(l,w),Vector2(w,w),Vector2(w,l),Vector2(-w,l),Vector2(-w,w),Vector2(-l,w),Vector2(-l,-w),Vector2(-w,-w)])
  else:outline=Footprint.polygon(kind,radius,length,half_width,angle)
  if outline.size()<3:_key=[];visible=false;return
  mesh=_build(outline,kind,radius,length,half_width)
  build_count+=1
 global_position=Vector3(at.x,0,at.y)
 rotation.y=atan2(facing.x,facing.y) if kind!=&"circle" else 0.0
 visible=true
func _build(points: PackedVector2Array,kind: StringName,radius: float,length: float,half_width: float) -> ArrayMesh:
 var vertices := PackedVector3Array();var uvs := PackedVector2Array()
 var centre := Vector2(0,length*.5) if kind==&"lane" else Vector2.ZERO
 var width := minf(.085,(half_width if kind in [&"lane",&"cross"] else radius)*.14)
 var inner := PackedVector2Array()
 for i in points.size():
  var incoming := (points[i]-points[posmod(i-1,points.size())]).normalized();var outgoing := (points[(i+1)%points.size()]-points[i]).normalized()
  var a := Vector2(-incoming.y,incoming.x);var b := Vector2(-outgoing.y,outgoing.x)
  inner.append(points[i]+(a+b)*width/maxf(.01,1+a.dot(b)))
 for i in points.size():
  var j := (i+1)%points.size()
  _triangle(vertices,uvs,[centre,points[i],points[j]],kind,radius,length,0.0,.065)
  _triangle(vertices,uvs,[points[i],inner[i],inner[j]],kind,radius,length,1.0,.076)
  _triangle(vertices,uvs,[points[i],inner[j],points[j]],kind,radius,length,1.0,.076)
 var arrays := [];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=uvs
 var result := ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return result
func _triangle(vertices: PackedVector3Array,uvs: PackedVector2Array,points: Array,kind: StringName,radius: float,length: float,border: float,height: float) -> void:
 for point: Vector2 in points:
  vertices.append(Vector3(point.x,height,point.y))
  var reach := point.length()/maxf(.001,radius)
  if kind==&"lane":reach=point.y/maxf(.001,length)
  elif kind==&"cross":reach=maxf(absf(point.x),absf(point.y))/maxf(.001,length)
  uvs.append(Vector2(clampf(reach,0,1),border))
