extends SceneTree
var size := Vector2i(1280,960)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,size)
 root.unresizable=true
 var stage := Node3D.new()
 root.add_child(stage)
 preload("res://client/world/clearing.gd").add_environment(stage)
 var floor_mesh := PlaneMesh.new();floor_mesh.size=Vector2(100,100)
 var floor_view := MeshInstance3D.new();floor_view.mesh=floor_mesh
 var floor_mat := StandardMaterial3D.new();floor_mat.albedo_color=Color("384d45");floor_mat.roughness=.95
 floor_view.material_override=floor_mat;stage.add_child(floor_view)
 var camera := Camera3D.new();stage.add_child(camera);camera.current=true;camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 var builder := preload("res://client/art/forest_landmarks.gd").new()
 for kind in ["arch","spring","old_tree","stump","beacon"]:
  var group := Node3D.new();stage.add_child(group)
  match kind:
   "arch":builder._broken_arch(group)
   "spring":builder._spring_ruin(group)
   "old_tree":builder._old_tree(group)
   "stump":builder._uprooted_stump(group)
   "beacon":builder._camp_beacon(group)
  var target := Vector3(0,4.6,0) if kind=="old_tree" else Vector3(0,1.9,0)
  camera.size=12 if kind=="old_tree" else 7.5
  for angle in ["front","side","quarter"]:
   var offset := Vector3(0,3,12) if angle=="front" else (Vector3(12,4,0) if angle=="side" else Vector3(8,6,12))
   camera.position=target+offset;camera.look_at(target)
   if root.size!=size:root.size=size
   for i in range(3):await process_frame
   await RenderingServer.frame_post_draw
   var image := root.get_texture().get_image()
   if image.get_size()!=size:push_error("Resized stage capture");quit(1);return
   var suffix := "-compat" if "--compat" in OS.get_cmdline_user_args() else ""
   var path := ProjectSettings.globalize_path("res://../build/verification/landmark-"+kind+"-"+angle+suffix+".png")
   if image.save_png(path)!=OK:push_error("Failed stage save");quit(1);return
   print("Saved ",path)
  group.queue_free();await process_frame
 builder.free();stage.queue_free();await process_frame
 quit()
