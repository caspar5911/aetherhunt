extends Control
## Static original ink/jade field. Repaint on resize only; no second rendered forest behind opaque UI.
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 resized.connect(queue_redraw)
func _draw() -> void:
 draw_rect(Rect2(Vector2.ZERO,size),Color("0d222c"))
 draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x*.63,0),Vector2(size.x*.28,size.y),Vector2(0,size.y)]),Color("163b40"))
 for i in range(5):
  var centre := Vector2(size.x*(.10+.20*i),size.y*(.17+.14*(i%3)))
  draw_arc(centre,size.y*(.35+.03*i),-.5,2.4,64,Color(.49,.70,.60,.035),1.5,true)
 for i in range(9):
  var at := Vector2(size.x*(.03+.12*i),size.y*(.12+.08*(i%4)))
  draw_colored_polygon(PackedVector2Array([at,at+Vector2(30,-12),at+Vector2(67,-9),at+Vector2(35,8)]),Color(.36,.63,.53,.045))
