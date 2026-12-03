extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 var shared_ids := {}
 for open_world in [false,true]:
  var view: Node3D=preload("res://client/world/forest_view.gd").new(preload("res://content/worlds.gd").make(&"emerald_forest")) if open_world else preload("res://client/world/clearing.gd").new()
  root.add_child(view)
  var found := false
  for node in view.find_children("*","MeshInstance3D",true,false):
   var material: Material=node.material_override
   if not material is ShaderMaterial or not material.shader.resource_path.ends_with("terrain.gdshader"):continue
   found=true
   var names := []
   for uniform in material.shader.get_shader_uniform_list():names.append(uniform.name)
   check(names.has("surface_detail") and names.has("surface_relief"),"both real ground views bind authored linear data maps")
   if not names.has("surface_detail"):continue
   check(is_equal_approx(float(material.get_shader_parameter("surface_metres")),8),"tile scale is8 world metres")
   for parameter in ["surface_detail","surface_relief"]:
    var texture: Texture2D=material.get_shader_parameter(parameter)
    check(texture!=null,"actual terrain map assigned: "+parameter)
    if texture==null:continue
    check(texture.get_width()==512 and texture.get_height()==512,"actual import retains512 square map")
    if shared_ids.has(parameter):check(shared_ids[parameter]==texture.get_instance_id(),"both world materials share imported map resource")
    else:shared_ids[parameter]=texture.get_instance_id()
    var image := texture.get_image()
    check(image.is_compressed() and image.get_data_size()<=400000,"imported terrain map stays within compressed mip budget")
    check(image.has_mipmaps(),"minified terrain sampling has imported mipmaps")
    print("TERRAIN_IMPORTED ",parameter," format=",image.get_format()," mips=",image.has_mipmaps()," bytes=",image.get_data_size())
  check(found,"terrain surface exists in actual world scene")
  view.free();await process_frame
 print("Terrain surfaces: ",failed," failed");quit(1 if failed else 0)
