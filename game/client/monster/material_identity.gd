extends RefCounted
## Original semantic palette over the recorded CC0 meshes. No new geometry or shader passes.
## Colours are authored sRGB; Godot handles conversion. Unknown surfaces retain their source.
const PALETTES := {
 "bogfrog": {"Frog_Main":["5c8a4a",.55],"Frog_Secondary":["a6bb78",.64]},
 "gloomling": {"BlueDemon_Main":["4a5d8a",.63],"BlueDemon_Secondary":["a2a7c5",.72],"Wood":["6b4a32",.87],"Straps":["3a2e26",.70]},
 "emberwing": {"Dragon_Main":["a34a2e",.58],"Dragon_Secondary":["d9a365",.76],"Dragon_Horn":["4a3b33",.43]},
 "sporeling": {"MushroomKing_Main":["d9c9a8",.85],"Orc_Main":["7a8a5c",.65],"MushroomKing_Secondary":["a65e78",.78]},
}
const BODY := ["Frog_Main","Frog_Secondary","BlueDemon_Main","BlueDemon_Secondary","Dragon_Main","Dragon_Secondary","MushroomKing_Main","Orc_Main","MushroomKing_Secondary","Ochre hide","Shoulder highlights","Charcoal bristles","Aether_Slate","Aether_Moss"]
const PROTECTED := ["Eye_White","Eye_Black","Eyes and nostrils","Amber eyes","Wood","Straps","Dragon_Horn","Old ivory","Split hooves","Dark muzzle"]
static func receives_feedback(name: String) -> bool:
 return name not in PROTECTED
static func make(source: Material,species: String,definition: Dictionary) -> StandardMaterial3D:
 var result: StandardMaterial3D=source.duplicate() if source is StandardMaterial3D else StandardMaterial3D.new()
 var name := source.resource_name if source!=null else ""
 var palette: Dictionary=PALETTES.get(species,{})
 if palette.has(name) and result.albedo_texture==null:
  result.albedo_color=Color(palette[name][0]);result.albedo_texture=null
  result.roughness=float(palette[name][1]);result.metallic=0.0
 elif name in ["Eye_White","Eye_Black"]:
  result.albedo_color=Color("e8e4d8" if name=="Eye_White" else "171f24")
  result.albedo_texture=null;result.roughness=.58 if name=="Eye_White" else .22;result.metallic=0.0
 if definition.has("tint") and name in BODY:
  result.albedo_color=result.albedo_color.lerp(definition.tint,.55)
  result.emission_enabled=true;result.emission=definition.tint*.35;result.emission_energy_multiplier=.45
 # A modest rim supports the silhouette without washing out the material regions.
 result.rim_enabled=receives_feedback(name);result.rim=.30;result.rim_tint=.4
 return result
