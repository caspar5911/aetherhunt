extends SceneTree
const Gear := preload("res://simulation/gear_identity.gd")
const Content := preload("res://content/progression_content.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 for species in Content.SPECIES:
  var texture: Texture2D=load("res://assets/textures/equipment/gear_"+species+".png")
  var image: Image=texture.get_image()
  check(texture.get_width()==512 and texture.get_height()==256,"gear dye atlas stays bounded")
  if image!=null:check(image.has_mipmaps(),"gear dye atlas has distance mipmaps")
 for role in preload("res://client/hunter/motion_catalog.gd").DATA:
  var actor: CharacterBody3D=load("res://client/hunter/hunter.gd").new();actor.combat=preload("res://simulation/hunter_combat.gd").new(preload("res://content/content_registry.gd").weapon(role),1)
  root.add_child(actor);actor.set_physics_process(false);actor.set_process(false);actor.configure_appearance()
  check(actor.has_method("apply_gear_identity"),"hunter exposes validated appearance update")
  if not actor.has_method("apply_gear_identity"):actor.free();continue
  for mesh: MeshInstance3D in actor._model.find_children("*","MeshInstance3D",true,false):
   if mesh.skin!=null:
    for surface in mesh.mesh.get_surface_count():check(mesh.get_active_material(surface).next_pass==null,"skinned joints avoid intersecting inflated outline shells")
  for mat: StandardMaterial3D in actor._model_mats:
   if mat.resource_name=="Head_Authored":check(mat.vertex_color_use_as_albedo,"actual hunter material renders head landmark colours")
  var physical := {}
  for mat: StandardMaterial3D in actor._model_mats:physical[mat.get_instance_id()]=[mat.roughness_texture,mat.metallic_texture,mat.roughness,mat.metallic]
  var sources := []
  for mesh: MeshInstance3D in actor._model.find_children("*","MeshInstance3D",true,false):
   for surface in mesh.mesh.get_surface_count():
    var original := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
    if original!=null:
     check(original!=mesh.get_active_material(surface),"each hunter owns its material instance")
     sources.append([original,original.albedo_color,original.albedo_texture])
  var protected := []
  for mat: StandardMaterial3D in actor._model_mats:
   if mat.resource_name.begins_with("Skin") or mat.resource_name.begins_with("Hair") or mat.resource_name=="Head_Authored":protected.append([mat,mat.albedo_color,mat.albedo_texture])
  var instance: int=actor._model.get_instance_id()
  for species in Content.SPECIES:
   var descriptor := {weapon=species+"_"+role+"_2",helm=species+"_helm",body=species+"_body",boots=species+"_boots"}
   check(actor.apply_gear_identity(descriptor),role+" accepts known gear")
   check(actor._model.get_instance_id()==instance,"equipment never replaces the animation rig")
   for entry: Dictionary in actor._gear_view._materials:
    var mat: StandardMaterial3D=entry.material
    if entry.name.begins_with("Craft_"):check(mat.albedo_texture.resource_path.ends_with("gear_"+species+".png"),"every armour slot receives its equipped palette")
    check([mat.roughness_texture,mat.metallic_texture,mat.roughness,mat.metallic]==physical[mat.get_instance_id()],"appearance retains physical maps and material factors")
   for original: Array in protected:check(original[0].albedo_color==original[1] and original[0].albedo_texture==original[2],"skin and hair stay unchanged")
   var crests: Array=actor._gear_view.framing_points()
   check(crests.size()>=8 and crests.size()<=48,"bounded trophy crest participates in framing")
   for point: Vector3 in crests:check(point.distance_to(actor.global_position)<4,"crest stays in metre scale")
  var mixed := {weapon="bristleback_"+role,helm="moss_golem_helm",body="gloomling_body",boots="bogfrog_boots"}
  actor.apply_gear_identity(mixed)
  for entry: Dictionary in actor._gear_view._materials:
   if entry.name.begins_with("Craft_"):
    var species: String=Content.recipes()[mixed[entry.slot]].species
    check(entry.material.albedo_texture.resource_path.ends_with("gear_"+species+".png"),"mixed armour slots keep independent identities")
  var player: AnimationPlayer=actor._model_player
  for clip in ["Aether_Ready","Aether_Run","Roll","Death"]:
   if not actor._model_anims.has(clip):continue
   player.play(actor._model_anims[clip])
   for time in [0.0,.25,.5,.75]:
    player.seek(time,true)
    for point: Vector3 in actor._gear_view.framing_points():
     check(point.is_finite() and point.distance_to(actor.global_position)<5,"head trophy follows real posed bone without scale explosion")
     check(actor.get_framing_points().has(point) and actor.get_head_framing_points().has(point),"camera includes trophy corners in every sampled pose")
  actor._flash(Color(.8,.85,1))
  await create_timer(.15).timeout
  for mat: StandardMaterial3D in actor._model_mats:
   var base: Array=actor._base_emission.get(mat.get_instance_id(),[false,Color.BLACK,1.0])
   check(mat.emission_enabled==base[0] and mat.emission==base[1] and is_equal_approx(mat.emission_energy_multiplier,base[2]),"hit feedback restores crafted emission")
  check(not actor.apply_gear_identity({weapon="forged"}),"invalid wire appearance rejected")
  check(actor.apply_gear_identity(Gear.empty()),"clear restores starter identity")
  check(actor._gear_view.framing_points().is_empty(),"clear removes crest")
  for entry: Dictionary in actor._gear_view._materials:
   check(entry.material.albedo_color==entry.colour and entry.material.albedo_texture==entry.texture,"clear restores exact source palette")
  for source: Array in sources:check(source[0].albedo_color==source[1] and source[0].albedo_texture==source[2],"shared imported materials remain unchanged")
  actor.free()
 var rules := preload("res://simulation/progression_rules.gd")
 var profile := rules.fresh("gear-scene")
 var expected := {weapon="emberwing_marksman_2",helm="moss_golem_helm",body="gloomling_body",boots="bogfrog_boots"}
 for slot in expected:
  var id: String="gear-scene:"+slot;profile.items[id]={owner="gear-scene",recipe=expected[slot],card=""};profile.equipped[slot]=id
 var path := "/tmp/aether-gear-scene-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
 check(preload("res://network/local_progression_store.gd").new(path).save_profile(profile)==OK,"hunt fixture saves a valid isolated profile")
 var hunt: Node=load("res://client/main.tscn").instantiate();hunt.weapon_id="marksman";hunt.progress_path=path;root.add_child(hunt)
 hunt.controller.set_physics_process(false);hunt.hunter.set_physics_process(false);hunt.hunter.set_process(false)
 check(hunt.hunter._gear_view._identity==expected,"real saved hunt applies equipped identity at startup")
 hunt.free()
 print("Gear appearance: ",failed," failed");quit(1 if failed else 0)
