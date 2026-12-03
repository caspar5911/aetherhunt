extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var torus := TorusMesh.new();torus.inner_radius=3.1;torus.outer_radius=3.4;torus.rings=32
 print("OLD_TARGET_TRIANGLES ",torus.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3)
 var marker := preload("res://client/fx/target_marker.gd").make()
 print("NEW_TARGET_TRIANGLES ",marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()/3);marker.free()
 var warning := preload("res://client/fx/ground_warning.gd").new();root.add_child(warning)
 var geo := preload("res://simulation/geometry.gd")
 for shape in [geo.circle(Vector2.ZERO,4),geo.lane(Vector2.ZERO,Vector2.DOWN,12,1),geo.sector(Vector2.ZERO,Vector2.DOWN,4,.7)]:
  warning.update_shape(shape,.5)
  print("NEW_WARNING_TRIANGLES ",shape.kind," ",warning.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()/3)
 warning.free();quit()
