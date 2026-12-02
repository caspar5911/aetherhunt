extends SceneTree
## Compose actual game captures for review; no concept art substituted for gameplay.
func _initialize() -> void:
 var base := "res://../build/verification/"
 var board := Image.create(1296,736,false,Image.FORMAT_RGB8)
 board.fill(Color("0b1724"))
 var captures := ["forest-1-camp.png","forest-3-hollow-monster.png","mobile/mf1-exposed-core.png","menu.png"]
 for i in captures.size():
  var shot := Image.load_from_file(ProjectSettings.globalize_path(base+captures[i]))
  if shot==null or shot.is_empty():quit(1);return
  shot.convert(Image.FORMAT_RGB8)
  shot.resize(632,352,Image.INTERPOLATE_LANCZOS)
  board.blit_rect(shot,Rect2i(0,0,632,352),Vector2i(8+(i%2)*648,8+(i/2)*368))
 var out := ProjectSettings.globalize_path(base+"redesign-overview.png")
 if board.save_png(out)!=OK:quit(1);return
 print("Saved ",out)
 quit(0)
