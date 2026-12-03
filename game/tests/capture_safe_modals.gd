extends "res://tests/capture_combat_framing.gd"
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 var main: Node=load("res://client/main.tscn").instantiate();main.training=true;main.seed_value=7;root.add_child(main);pose(main,Vector2(3,4),Vector2.ZERO)
 var safe := Rect2(160,40,1000,620);main._apply_safe_rect(safe)
 var overlay := CanvasLayer.new();overlay.layer=200;overlay.process_mode=Node.PROCESS_MODE_ALWAYS;main.add_child(overlay)
 for rect in [Rect2(0,0,1280,40),Rect2(0,40,160,620),Rect2(1160,40,120,620),Rect2(0,660,1280,60)]:
  var mask := ColorRect.new();mask.color=Color("080c10");mask.position=rect.position;mask.size=rect.size;mask.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.add_child(mask)
 var label := Label.new();label.text="SIMULATED INSETS";label.position=Vector2(12,4);label.add_theme_font_size_override("font_size",14);overlay.add_child(label)
 var settings: Control=main.get_node("UI/PlayerSettingsPanel");settings.open_panel();await shot("safe-settings");settings.close_panel()
 var rewards := {}
 for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
  for kind in ["common","part","rare"]:rewards[species+"_"+kind]=4
 main.hud.debrief.present({outcome="won",practice=false,species="sporeling",monster_name="Alpha Fungal Tyrant",ground_name="Emerald Forest",ticks=23400,parts=["crown","stalk"],faints=1,rewards=rewards,saving=false,collecting=false,next_text="Next upgrade / Sporeling Common 2/4 / Sporeling Part 1/2"})
 await shot("safe-debrief")
 main.queue_free();await process_frame;quit(0)
