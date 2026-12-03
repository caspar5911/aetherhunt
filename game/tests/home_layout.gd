extends SceneTree
const Layout := preload("res://client/ui/home_layout.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:
 for entry in [[Vector2(1280,720),true,920,2,3,false],[Vector2(1136,640),true,776,2,3,false],[Vector2(800,450),false,768,2,3,false],[Vector2(600,900),false,568,2,2,true]]:
  var result := Layout.calculate(entry[0]);check(not result.is_empty(),"valid display produces layout")
  if result.is_empty():continue
  check(result.show_preview==entry[1] and is_equal_approx(float(result.content_width),float(entry[2])),"preview and content fit safe width")
  check(result.weapon_columns==entry[3] and result.monster_columns==entry[4] and result.compact_footer==entry[5],"columns and footer follow available space")
 for size in [Vector2.ZERO,Vector2(INF,720),Vector2(1280,NAN),Vector2(-1,720)]:check(Layout.calculate(size).is_empty(),"invalid display does not produce unsafe offsets")
 print("Home layout: ",failed," failed");quit(1 if failed else 0)
