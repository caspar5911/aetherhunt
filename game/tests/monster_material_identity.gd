extends SceneTree
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func surface_colour(mesh: MeshInstance3D,surface: int) -> Color:
 var material: StandardMaterial3D=mesh.get_active_material(surface)
 if material.albedo_texture==null:return material.albedo_color
 var image := material.albedo_texture.get_image()
 if image.is_compressed():image.decompress()
 var uv: PackedVector2Array=mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_TEX_UV]
 var total := Color(0,0,0,0)
 for at in uv:
  var pixel := image.get_pixel(clampi(int(at.x*image.get_width()),0,image.get_width()-1),clampi(int(at.y*image.get_height()),0,image.get_height()-1))
  total+=pixel*material.albedo_color
 return total/float(uv.size())
func run() -> void:
 var Style := preload("res://client/monster/material_identity.gd")
 var prototype := StandardMaterial3D.new();prototype.resource_name="Unknown future material";prototype.albedo_color=Color("436375");prototype.roughness=.67;prototype.metallic=.12
 var texture := GradientTexture1D.new();prototype.albedo_texture=texture
 var preserved := Style.make(prototype,"emberwing",{tint=Color.RED})
 check(preserved!=prototype and preserved.albedo_texture==texture and preserved.albedo_color==prototype.albedo_color and preserved.roughness==prototype.roughness and preserved.metallic==prototype.metallic,"unknown surfaces preserve prototype channels and textures")
 prototype.resource_name="Dragon_Main"
 check(Style.make(prototype,"emberwing",{}).albedo_texture==texture,"known authored textures survive semantic palette styling")
 var first := Style.make(prototype,"emberwing",{});var second := Style.make(prototype,"emberwing",{})
 first.albedo_color=Color.BLUE
 check(second.albedo_color!=Color.BLUE and prototype.albedo_color==Color("436375"),"per-instance feedback cannot mutate another instance or prototype")
 var tier := Style.make(prototype,"emberwing",{tint=Color("607090")})
 check(tier.albedo_color!=second.albedo_color and tier.emission_enabled,"tier changes body identity")
 prototype.resource_name="Eye_Black"
 check(Style.make(prototype,"emberwing",{tint=Color.RED}).albedo_color==Style.make(prototype,"emberwing",{}).albedo_color,"tier preserves pupils")
 for species in ["bogfrog","gloomling","emberwing","sporeling"]:
  var main: Node=load("res://client/main.tscn").instantiate();main.species_id=species;main.training=true
  root.add_child(main);main.set_process(false);main.controller.set_physics_process(false)
  var materials := {};var colours := {}
  for node in main.monster_view._all(main.monster_view._model):
   if not node is MeshInstance3D:continue
   for surface in node.mesh.get_surface_count():
    var source: Material=node.mesh.surface_get_material(surface)
    var actual: StandardMaterial3D=node.get_active_material(surface)
    if source!=null:
     materials[source.resource_name]=actual
     colours[source.resource_name]=surface_colour(node,surface)
  print(species," source materials ",materials.keys())
  check(materials.has("Eye_Black") and materials.has("Eye_White"),species+" actual eye surfaces exist")
  if materials.has("Eye_Black") and materials.has("Eye_White"):
   var dark: Color=materials.Eye_Black.albedo_color;var light: Color=materials.Eye_White.albedo_color
   check(light.get_luminance()-dark.get_luminance()>.4,species+" pupil/white remain distinct")
   check(materials.Eye_Black.roughness+.2<materials.Eye_White.roughness,species+" wet eyes differ from pale sclera")
  var body: String={"bogfrog":"Frog_Main","gloomling":"BlueDemon_Main","emberwing":"Dragon_Main","sporeling":"MushroomKing_Main"}[species]
  var secondary: String={"bogfrog":"Frog_Secondary","gloomling":"BlueDemon_Secondary","emberwing":"Dragon_Secondary","sporeling":"MushroomKing_Secondary"}[species]
  check(materials.has(body) and materials.has(secondary),species+" authored body regions exist")
  if materials.has(body) and materials.has(secondary):
   var a: Color=colours[body];var b: Color=colours[secondary]
   check(Vector3(a.r,a.g,a.b).distance_to(Vector3(b.r,b.g,b.b))>.25,species+" body/secondary regions remain distinct")
  var eye: StandardMaterial3D=materials.Eye_Black
  var eye_colour := eye.albedo_color;var eye_emission := eye.emission_enabled
  var body_material: StandardMaterial3D=materials[body]
  var normal_colour := body_material.albedo_color;var normal_emission := body_material.emission_enabled
  main.monster_view.on_sim_event({type=&"enraged"},0)
  for prop in ["Wood","Straps","Dragon_Horn"]:
   if materials.has(prop):check(not materials[prop].emission_enabled,species+" rage preserves horn/prop surface")
  check(body_material.emission_energy_multiplier<=.3,species+" rage does not wash out the body palette")
  check(body_material.emission_enabled and body_material.emission.r>.8,species+" rage still signals on body")
  check(eye.albedo_color==eye_colour and eye.emission_enabled==eye_emission,species+" rage preserves pupil contrast")
  main.monster_view.on_sim_event({type=&"part_hit"},0)
  check(body_material.emission==Color.WHITE,species+" body hit flash remains visible")
  check(eye.emission_enabled==eye_emission,species+" hit flash preserves pupils")
  await create_timer(.1).timeout
  check(body_material.emission.r>.8 and body_material.emission.g<.2,species+" hit flash restores active rage")
  main.monster_view.on_sim_event({type=&"calmed"},1)
  check(body_material.albedo_color==normal_colour and body_material.emission_enabled==normal_emission,species+" calm restores base surface")
  main.queue_free();await process_frame
 # Actual tier scenes cover authored and imported species, including feedback and broken parts.
 for species in preload("res://content/content_registry.gd").SPECIES:
  for tier_id in ["","alpha","elder"]:
   var definition := preload("res://content/content_registry.gd").monster(species,tier_id)
   var view := preload("res://client/monster/bristleback_view.gd").new();view.definition=definition
   view.sim=preload("res://simulation/monster_sim.gd").new(definition,7,Vector2.ZERO);root.add_child(view)
   var seen_body := false
   for node in view._all(view._model):
    if not node is MeshInstance3D:continue
    for surface in node.mesh.get_surface_count():
     var original: Material=node.mesh.surface_get_material(surface)
     if original==null:continue
     var actual: StandardMaterial3D=node.get_active_material(surface)
     var name: String=original.resource_name
     if name in Style.BODY:
      seen_body=true
      if tier_id!="":check(actual.emission_enabled,species+" "+tier_id+" body has tier signal")
     if species in ["bristleback","moss_golem"] and tier_id=="":
      check(actual.albedo_color==original.albedo_color and actual.albedo_texture==original.albedo_texture and actual.emission==original.emission and actual.roughness==original.roughness,species+" authored source surfacing retained")
     if name in Style.PROTECTED:
      var normal: Color=actual.albedo_color;var glow := actual.emission_enabled
      view._set_rage(true)
      check(actual.albedo_color==normal and actual.emission_enabled==glow,species+" "+tier_id+" eyes protected in actual scene")
      view._set_rage(false)
   check(seen_body,species+" "+tier_id+" real body classified")
   if species=="sporeling":
    var cap: StandardMaterial3D
    for node in view._all(view._model):
     if node is MeshInstance3D:
      for surface in node.mesh.get_surface_count():
       var original: Material=node.mesh.surface_get_material(surface)
       if original!=null and original.resource_name=="MushroomKing_Secondary":cap=node.get_active_material(surface)
    var previous: Color=cap.albedo_color
    view.on_sim_event({type=&"part_broken",part=&"cap"},0)
    check(view._cap_torn and cap.albedo_color==previous.darkened(.25),"split cap retains distinct palette and damage darkening")
   if species=="emberwing":
    view.on_sim_event({type=&"part_broken",part=&"wings"},0)
    check(view._wing_torn,"torn wing posture remains enabled")
   view.queue_free();await process_frame
 print("Monster material identity: ",failed," failed")
 quit(1 if failed else 0)
