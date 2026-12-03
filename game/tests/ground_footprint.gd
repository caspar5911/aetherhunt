extends SceneTree
const Footprint := preload("res://client/fx/ground_footprint.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:
 var lane := Footprint.polygon(&"lane",0,4,1,0)
 check(lane.size()==4,"lane does not require irrelevant circle radius")
 var down_lane := Footprint.polygon(&"lane",1,4,1,0)
 check(down_lane.has(Vector2(1,4)) and down_lane.has(Vector2(-1,4)),"canonical lane extends along DOWN positive Y")
 for kind in [&"circle",&"lane",&"sector"]:
  var polygon := Footprint.polygon(kind,3,4,1,.7)
  var area := 0.0
  for i in polygon.size():area+=polygon[i].cross(polygon[(i+1)%polygon.size()])
  check(area>0,"polygon consistently counterclockwise: "+String(kind))
 for radius in [NAN,INF,-1.0,0.0]:check(Footprint.polygon(&"circle",radius,0,0,0).is_empty(),"invalid circle rejected")
 check(Footprint.polygon(&"sector",3,0,0,PI).size()==96,"full sector becomes circle without duplicate centre/radial edge")
 print("Ground footprint: ",failed," failed");quit(1 if failed else 0)
