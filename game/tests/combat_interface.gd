extends SceneTree
const Status := preload("res://client/ui/combat_status.gd")
const Glyphs := preload("res://client/ui/ability_glyphs.gd")
const Registry := preload("res://content/content_registry.gd")
const Sim := preload("res://simulation/hunt_sim.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 for count in [1,2,4]:
  var ids: Array=[]
  for i in count:ids.append(i+1)
  var sim := Sim.new(Registry.monster("bristleback"),Registry.weapon("sword_and_shield"),ids,7,Vector2.ZERO)
  sim.monster.hp=sim.monster.max_hp*.5
  check(is_equal_approx(Status.monster_fraction(sim.monster),.5),"boss HP uses real scaled max for party="+str(count))
 for species in Registry.SPECIES:
  var sim := Sim.new(Registry.monster(species),Registry.weapon("sword_and_shield"),[1],7,Vector2.ZERO)
  var expected: Array=sim.monster.data.parts.filter(func(p):return float(p.break_damage)>0)
  var shown := Status.parts(sim.monster)
  check(shown.size()==expected.size(),species+" only breakable parts appear")
  if expected.is_empty() or shown.is_empty():continue
  var p: Dictionary=expected[0];var before: float=sim.monster.hp
  sim.monster.part_taken[p.id]=float(p.break_damage)*.5
  shown=Status.parts(sim.monster)
  check(is_equal_approx(float(shown[0].progress),.5) and not shown[0].broken,species+" part damage visible without changing HP")
  sim.monster.broken[p.id]=true
  shown=Status.parts(sim.monster)
  check(shown[0].broken and shown[0].progress==1.0,species+" broken part cue")
  sim.monster.broken.erase(p.id);sim.monster.part_taken[p.id]=0.0
  shown=Status.parts(sim.monster)
  check(not shown[0].broken and shown[0].progress==0.0 and sim.monster.hp==before,species+" regrowth/reset visible without HP drift")
 var expected := {"sword_and_shield":["blade","cleave","shield_dash","bulwark"],"aether_staff":["bolt","frost_field","arc_bolt","starfall"],"marksman":["rifle","implosion","piercing_round","longshot"],"crusher":["hammer","quake","vault","meteor"]}
 for kit in expected:
  for i in 4:
   var action: StringName=[&"attack",&"skill_1",&"skill_2",&"ultimate"][i]
   check(Glyphs.id_for(Registry.weapon(kit),action)==expected[kit][i],kit+" distinct glyph for "+String(action))
 check(Glyphs.id_for(Registry.weapon("aether_staff"),&"dodge")=="blink","staff dodge communicates blink")
 var icons_seen := {}
 for kit_id in Registry.WEAPON_IDS:
  var kit: Dictionary=Registry.weapon(kit_id)
  for action in [&"attack",&"skill_1",&"skill_2",&"ultimate",&"dodge",&"guard"]:
   var texture: Texture2D=Glyphs.texture_for(kit,action)
   check(texture.get_width()==128 and texture.get_height()==128,"glyph imports at intended size")
   var image := texture.get_image();var ink := 0
   for y in range(image.get_height()):
    for x in range(image.get_width()):
     if image.get_pixel(x,y).a>.1:ink+=1
   check(ink>500 and ink<12000,"glyph has transparent background and visible original art")
   icons_seen[Glyphs.id_for(kit,action)]=true
 check(icons_seen.size()==19,"all19 glyphs used by actual kit actions")
 for viewport_size in [Vector2i(1280,720),Vector2i(1706,720),Vector2i(1280,960)]:
  for kit_id in Registry.WEAPON_IDS:
   var sim := Sim.new(Registry.monster("moss_golem"),Registry.weapon(kit_id),[1,2,3,4],7,Vector2.ZERO)
   var viewport := SubViewport.new();viewport.size=viewport_size;root.add_child(viewport)
   var hud: Control=load("res://client/ui/hunt_hud.gd").new();hud.sim=sim;viewport.add_child(hud)
   var touch: Control=load("res://client/ui/touch_controls.gd").new();touch.kit=sim.hunters[1].kit;viewport.add_child(touch)
   await process_frame;await process_frame
   var layout := Status.layout(hud.size);var screen := Rect2(Vector2.ZERO,Vector2(viewport_size))
   for rect in layout.values():check(screen.encloses(rect),"HUD element stays within "+str(viewport_size))
   check(not layout.boss.intersects(layout.hunter),"hunter/boss headers do not overlap")
   check(layout.boss.end.y<108,"part row stays above coach")
   for i in touch.BUTTONS.size():
    var action: StringName=touch.BUTTONS[i][0]
    if not touch.action_visible(action):continue
    var button: Array=touch._button_rect(i);var radius: float=button[1]
    var fs := clampi(int(radius*.28),14,22)
    var lines := Glyphs.label_lines(ThemeDB.fallback_font,touch.label_for(action),fs,radius*1.65)
    check(lines.size()<=2,"actual ability label fits two rows: "+touch.label_for(action))
    for line in lines:check(ThemeDB.fallback_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<=radius*1.65,"ability text stays inside measured button width")
   hud._process(0);var initial: String=hud._last
   var part: Dictionary=sim.monster.data.parts.filter(func(p):return float(p.break_damage)>0)[0]
   sim.monster.part_taken[part.id]=float(part.break_damage)*.5;hud._process(0)
   check(hud._last!=initial and is_equal_approx(float(hud._status.parts[0].progress),.5),"actual HUD redraws part damage without HP change")
   sim.monster.broken[part.id]=true;hud._process(0)
   check(hud._status.parts[0].broken,"actual HUD displays broken state")
   sim.monster.broken.erase(part.id);sim.monster.part_taken[part.id]=0.;hud._process(0)
   check(not hud._status.parts[0].broken and hud._status.parts[0].progress==0.,"actual HUD displays regrowth")
   sim.monster.hp=sim.monster.max_hp*.5;hud._process(0)
   check(is_equal_approx(float(hud._status.monster_fraction),.5),"actual HUD snapshot respects party HP scale")
   check(hud._status.resolve_max==0 if kit_id!="sword_and_shield" else hud._status.resolve_max>0,"Resolve only shown for the guarding kit")
   viewport.queue_free();await process_frame
 print("Combat interface: ",failed," failed")
 quit(1 if failed else 0)
