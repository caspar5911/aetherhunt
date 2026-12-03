extends Control
## Original vector loot mark; shape and caption carry rarity as well as colour.
var kind := "common"
var tint := Color("79c9b3")
func _ready() -> void:
 mouse_filter=MOUSE_FILTER_IGNORE
 custom_minimum_size=Vector2(46,46)
func _draw() -> void:
 var c := size*.5
 var r := minf(size.x,size.y)*.38
 draw_circle(c,r+5,Color(tint,.10))
 var gem := PackedVector2Array([c+Vector2(0,-r),c+Vector2(r*.72,-r*.35),c+Vector2(r*.56,r*.48),c+Vector2(0,r),c+Vector2(-r*.56,r*.48),c+Vector2(-r*.72,-r*.35)])
 draw_colored_polygon(gem,Color(tint,.25))
 gem.append(gem[0]);draw_polyline(gem,tint,2.0,true)
 draw_line(c+Vector2(0,-r),c+Vector2(0,r),Color(tint,.7),1.5,true)
 draw_line(c+Vector2(-r*.72,-r*.35),c+Vector2(r*.72,-r*.35),tint,1.5,true)
 if kind in ["rare","essence"]:draw_arc(c,r+3,0,TAU,28,Color(tint,.7),1.5,true)
 if kind=="essence":
  for i in 4:
   var v := Vector2.UP.rotated(i*PI*.5)
   draw_line(c+v*(r+5),c+v*(r+9),tint,2,true)
