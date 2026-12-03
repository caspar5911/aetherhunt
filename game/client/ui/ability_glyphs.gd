extends RefCounted
## Original SVG family, reviewed from a bounded local GLM proposal. White ink is tinted by the caller.
const KITS := {
 "sword_and_shield":["blade","cleave","shield_dash","bulwark"],
 "aether_staff":["bolt","frost_field","arc_bolt","starfall"],
 "marksman":["rifle","implosion","piercing_round","longshot"],
 "crusher":["hammer","quake","vault","meteor"],
}
const TEXTURES := {
 "blade":preload("res://assets/ui/abilities/blade.svg"),
 "cleave":preload("res://assets/ui/abilities/cleave.svg"),
 "shield_dash":preload("res://assets/ui/abilities/shield_dash.svg"),
 "bulwark":preload("res://assets/ui/abilities/bulwark.svg"),
 "bolt":preload("res://assets/ui/abilities/bolt.svg"),
 "frost_field":preload("res://assets/ui/abilities/frost_field.svg"),
 "arc_bolt":preload("res://assets/ui/abilities/arc_bolt.svg"),
 "starfall":preload("res://assets/ui/abilities/starfall.svg"),
 "rifle":preload("res://assets/ui/abilities/rifle.svg"),
 "implosion":preload("res://assets/ui/abilities/implosion.svg"),
 "piercing_round":preload("res://assets/ui/abilities/piercing_round.svg"),
 "longshot":preload("res://assets/ui/abilities/longshot.svg"),
 "hammer":preload("res://assets/ui/abilities/hammer.svg"),
 "quake":preload("res://assets/ui/abilities/quake.svg"),
 "vault":preload("res://assets/ui/abilities/vault.svg"),
 "meteor":preload("res://assets/ui/abilities/meteor.svg"),
 "roll":preload("res://assets/ui/abilities/roll.svg"),
 "blink":preload("res://assets/ui/abilities/blink.svg"),
 "guard":preload("res://assets/ui/abilities/guard.svg"),
}
static func id_for(kit: Dictionary,action: StringName) -> String:
 if action==&"guard":return "guard"
 if action==&"dodge":return "blink" if kit.get("id",&"")==&"aether_staff" else "roll"
 var index: int=[&"attack",&"skill_1",&"skill_2",&"ultimate"].find(action)
 var family: Array=KITS.get(String(kit.get("id","sword_and_shield")),KITS.sword_and_shield)
 return family[index] if index>=0 else family[0]
static func texture_for(kit: Dictionary,action: StringName) -> Texture2D:
 return TEXTURES[id_for(kit,action)]
static func label_lines(font: Font,text: String,font_size: int,width: float) -> Array[String]:
 var lines: Array[String]=[];var line := ""
 for word in text.split(" ",false):
  var candidate := word if line.is_empty() else line+" "+word
  if not line.is_empty() and font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:
   lines.append(line);line=word
  else:line=candidate
 if not line.is_empty():lines.append(line)
 return lines
