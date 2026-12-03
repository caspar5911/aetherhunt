extends RefCounted
## Fine, interrupted gold brackets. Visual selection only: this is not a damage/collision radius.
static func make() -> MeshInstance3D:
 var vertices := PackedVector3Array();var colours := PackedColorArray()
 var gold := Color("dfbf76");var dark := Color("1c3838")
 for band in 2:
  var inner := 3.15 if band==0 else 3.19;var outer := 3.33 if band==0 else 3.27
  var colour := dark if band==0 else gold
  for arc in 8:
   var centre := TAU*arc/8.0
   for segment in 8:
    var a := centre-.24+.48*segment/8.0;var b := centre-.24+.48*(segment+1)/8.0
    var points := [Vector2(cos(a),sin(a))*inner,Vector2(cos(a),sin(a))*outer,Vector2(cos(b),sin(b))*outer,Vector2(cos(a),sin(a))*inner,Vector2(cos(b),sin(b))*outer,Vector2(cos(b),sin(b))*inner]
    for point in points:vertices.append(Vector3(point.x,band*.002,point.y));colours.append(colour)
 # Small cardinal diamonds give direction and retain selection when a bracket is under the creature.
 for i in 4:
  var at := Vector2.from_angle(TAU*i/4.0+PI/8.0)*3.23;var radial := at.normalized();var side := radial.orthogonal()
  for point in [at-radial*.14,at+side*.09,at+radial*.14,at-radial*.14,at+radial*.14,at-side*.09]:vertices.append(Vector3(point.x,.004,point.y));colours.append(gold)
 var arrays := [];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_COLOR]=colours
 var mesh := ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var node := MeshInstance3D.new();node.mesh=mesh;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat := StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 node.material_override=mat
 return node
