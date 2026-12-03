extends RefCounted
## Shared world-scale packed surface data; each terrain retains its own regional/path mask material.
const DETAIL := preload("res://assets/textures/terrain/ground_detail.png")
const RELIEF := preload("res://assets/textures/terrain/ground_relief.png")
static func apply(material: ShaderMaterial) -> void:
 material.set_shader_parameter("surface_detail",DETAIL)
 material.set_shader_parameter("surface_relief",RELIEF)
 material.set_shader_parameter("surface_metres",8.0)
 material.set_shader_parameter("relief_strength",.6)
