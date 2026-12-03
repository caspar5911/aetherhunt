extends VBoxContainer
## Shipped selected-kit model/idle in a separate render world; no input, authority or profile writes.
var hunter: CharacterBody3D
var weapon_id := ""
var _active := true
var _viewport: SubViewport
var _stage: Node3D
var _camera: Camera3D
var _title: Label
var _hint: Label
func _ready() -> void:
 add_theme_constant_override("separation",8)
 _title=Label.new();_title.add_theme_font_size_override("font_size",25);_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(_title)
 var container := SubViewportContainer.new();container.stretch=true;container.mouse_filter=Control.MOUSE_FILTER_IGNORE
 container.size_flags_vertical=Control.SIZE_EXPAND_FILL;container.custom_minimum_size.y=160;add_child(container)
 _viewport=SubViewport.new();_viewport.size=Vector2i(300,340);_viewport.own_world_3d=true;_viewport.transparent_bg=true;_viewport.msaa_3d=Viewport.MSAA_2X
 _viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;container.add_child(_viewport)
 _stage=Node3D.new();_viewport.add_child(_stage)
 var sun := DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,-35,0);sun.light_energy=1.25;_stage.add_child(sun)
 var fill := DirectionalLight3D.new();fill.rotation_degrees=Vector3(-25,150,0);fill.light_color=Color("88bbc4");fill.light_energy=.6;_stage.add_child(fill)
 var environment := WorldEnvironment.new();var settings := Environment.new()
 settings.background_mode=Environment.BG_COLOR;settings.background_color=Color(0,0,0,0)
 settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;settings.ambient_light_color=Color("8bafb5");settings.ambient_light_energy=.45
 environment.environment=settings;_stage.add_child(environment)
 var plinth := MeshInstance3D.new();var disc := CylinderMesh.new();disc.top_radius=1.05;disc.bottom_radius=1.12;disc.height=.12;disc.radial_segments=48;plinth.mesh=disc;plinth.position.y=-.08
 var material := StandardMaterial3D.new();material.albedo_color=Color("27454c");material.roughness=.85;plinth.material_override=material;_stage.add_child(plinth)
 _camera=Camera3D.new();_camera.projection=Camera3D.PROJECTION_ORTHOGONAL;_camera.position=Vector3(3.5,2.8,5);_stage.add_child(_camera);_camera.look_at(Vector3(0,1.5,0));_camera.make_current()
 _hint=Label.new();_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_hint.add_theme_font_size_override("font_size",16);_hint.add_theme_color_override("font_color",Color("9bbcc3"));add_child(_hint)
func present(id: String,kit: Dictionary,blurb: String) -> void:
 if not is_node_ready():return
 _title.text=String(kit.name);_hint.text=blurb
 if weapon_id==id:
  hunter.apply_gear_identity(kit.get("gear",preload("res://simulation/gear_identity.gd").empty()))
  return
 weapon_id=id
 if is_instance_valid(hunter):hunter.free()
 hunter=preload("res://client/hunter/hunter.gd").new()
 hunter.combat=preload("res://simulation/hunter_combat.gd").new(kit,1)
 _stage.add_child(hunter);hunter.set_physics_process(false);hunter.collision_layer=0;hunter.collision_mask=0;hunter.remove_from_group(&"hunters")
 hunter.configure_appearance();hunter.rotation.y=PI
 hunter.set_process(_active)
 _camera.size=4.6 if id=="aether_staff" else 4.2
 _camera.look_at(Vector3(0,1.5,0))
func set_active(active: bool) -> void:
 _active=active
 if _viewport==null:return
 _viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
 if is_instance_valid(hunter):hunter.set_process(active)
