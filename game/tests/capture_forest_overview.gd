extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,960))
 var world: RefCounted=preload("res://content/worlds.gd").make(&"emerald_forest")
 var view := preload("res://client/world/forest_view.gd").new(world)
 root.add_child(view)
 for child in view.get_children():
  if child is WorldEnvironment:child.environment.fog_enabled=false
 var camera := Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=145
 camera.position=Vector3(0,150,70)
 view.add_child(camera)
 camera.look_at(Vector3(0,0,-4))
 for i in range(4):await process_frame
 await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/map-craft-overview.png")
 root.get_texture().get_image().save_png(path)
 print("Saved ",path)
 view.queue_free()
 await process_frame
 quit()
