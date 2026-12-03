extends SceneTree
var _suffix := ""
func _initialize() -> void:run.call_deferred()
func frames() -> void:
 for i in 8:await process_frame
func shot(label: String) -> void:
 await frames();await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/home-prep-"+label+_suffix+".png")
 root.get_texture().get_image().save_png(path);print("Saved ",path)
func run() -> void:
 var args := OS.get_cmdline_user_args();var dimensions := Vector2i(1280,720)
 if "--wide" in args:dimensions=Vector2i(1706,720);_suffix="-wide"
 elif "--compact" in args:dimensions=Vector2i(800,450);_suffix="-compact"
 elif "--portrait" in args:dimensions=Vector2i(600,900);_suffix="-portrait"
 elif "--cutout" in args:_suffix="-cutout"
 if "--compat" in args:_suffix+="-compat"
 preload("res://tests/capture_setup.gd").prepare(root,dimensions);root.content_scale_size=dimensions
 var menu: Node=load("res://client/launcher.tscn").instantiate()
 menu.profile_path="/tmp/aether-home-capture-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
 if "--error" in args:
  var file := FileAccess.open(menu.profile_path,FileAccess.WRITE);file.store_string("{broken");file.close()
 root.add_child(menu);await frames();menu._safe_poll=INF
 var safe := Rect2(Vector2.ZERO,Vector2(dimensions))
 if "--cutout" in args:safe=Rect2(96,24,1136,664)
 elif "--compact" in args:safe=Rect2(24,0,752,426)
 elif "--portrait" in args:safe=Rect2(20,30,560,840)
 menu._apply_home_bounds(safe)
 if safe!=Rect2(Vector2.ZERO,Vector2(dimensions)):
  var layer := CanvasLayer.new();layer.layer=1000;root.add_child(layer)
  for rect in [Rect2(0,0,dimensions.x,safe.position.y),Rect2(0,safe.end.y,dimensions.x,dimensions.y-safe.end.y),Rect2(0,0,safe.position.x,dimensions.y),Rect2(safe.end.x,0,dimensions.x-safe.end.x,dimensions.y)]:
   var band := ColorRect.new();band.color=Color.BLACK;band.position=rect.position;band.size=rect.size;band.mouse_filter=Control.MOUSE_FILTER_IGNORE;layer.add_child(band)
  var label := Label.new();label.text="SIMULATED INSETS";label.add_theme_font_size_override("font_size",13);label.position=Vector2(safe.position.x+8,dimensions.y-22);layer.add_child(label)
 if "--error" in args:await shot("save-unavailable")
 else:
  for kit in menu.WEAPONS:
   menu.select_home_page("loadout");menu._choose_weapon(kit);await frames();menu._showcase.hunter.set_process(false)
   await shot("loadout-"+kit)
  for page in ["target","forge","quests"]:menu.select_home_page(page);await shot(page)
  menu.profile.wins=5;menu.profile.rank=2;menu.profile.inventory={"bristleback_common":20,"bristleback_part":10,"bristleback_rare":4};menu.refresh()
  if not preload("res://simulation/progression_rules.gd").valid(menu.profile):push_error("invalid presentation fixture");quit(1);return
  menu._choose_monster("emberwing");menu._choose_tier("elder");menu.select_home_page("target");await shot("target-unlocked")
  menu.select_home_page("forge");await shot("forge-ready")
 menu.player_settings_panel.open_panel();await shot("settings");menu.player_settings_panel.close_panel()
 menu.queue_free();await frames();quit(0)
