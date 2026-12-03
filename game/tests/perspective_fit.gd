extends SceneTree
const Fit := preload("res://client/camera/perspective_fit.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 for dimensions in [Vector2i(1280,720),Vector2i(1706,720),Vector2i(1280,960)]:
  var viewport := SubViewport.new();viewport.size=dimensions;root.add_child(viewport)
  var camera := Camera3D.new();camera.fov=50;viewport.add_child(camera)
  var aspect: float=float(dimensions.x)/dimensions.y
  var safe := Rect2(.08,.17,.70,.66)
  var points: Array[Vector3]=[Vector3(-7,-4,3),Vector3(6,5,2),Vector3(-5,6,-4),Vector3(5,-3,-2)]
  var result: Dictionary=Fit.fit(points,50,aspect,safe,10)
  camera.position=Vector3(result.center.x,result.center.y,result.distance)
  for point in points:
   check(not camera.is_position_behind(point),"Point remains ahead of camera")
   var screen := camera.unproject_position(point)/Vector2(dimensions)
   check(safe.grow(.00001).has_point(screen),"Actual Camera3D fits point in phone combat region at "+str(dimensions)+": "+str(screen))
  var shifted: Array[Vector3]=[]
  for point in points:shifted.append(point+Vector3(3,-2,0))
  var moved: Dictionary=Fit.fit(shifted,50,aspect,safe,10)
  check(absf(result.distance-moved.distance)<.0001 and (moved.center-result.center).distance_to(Vector2(3,-2))<.0001,"Plane translation preserves distance and shifts center")
  var minimum: Dictionary=Fit.fit([Vector3.ZERO],50,aspect,safe,20)
  check(absf(minimum.distance-20)<.0001,"Minimum exploration distance is honored")
  var near_result: Dictionary=Fit.fit([Vector3(0,0,30)],50,aspect,safe,10)
  check(near_result.distance>=30.19,"Fitted point stays beyond near plane")
  var group_regions: Array[Rect2]=[Rect2(.1,.2,.45,.65),Rect2(.03,.12,.94,.80),Rect2(.03,.12,.94,.80),Rect2(.1,.2,.45,.65)]
  var grouped: Dictionary=Fit.fit(points,50,aspect,safe,10,group_regions)
  camera.position=Vector3(grouped.center.x,grouped.center.y,grouped.distance)
  for i in points.size():check(group_regions[i].grow(.00001).has_point(camera.unproject_position(points[i])/Vector2(dimensions)),"Actor-specific margins fit actual projection")
  var guard_safe := Rect2(.02,.1,.96,.84)
  var guarded: float=Fit.minimum_for_center(points,50,aspect,guard_safe,10)
  camera.position=Vector3(0,0,guarded)
  for point in points:check(guard_safe.grow(.00001).has_point(camera.unproject_position(point)/Vector2(dimensions)),"Fixed-center correction keeps moving heads in the actual viewport")
  camera.h_offset=.15;camera.v_offset=.15
  var shifted_guard: Array[Vector3]=[]
  for point in points:shifted_guard.append(point-Vector3(.15,.15,0))
  camera.position=Vector3(0,0,Fit.minimum_for_center(shifted_guard,50,aspect,guard_safe,10))
  for point in points:check(guard_safe.grow(.00001).has_point(camera.unproject_position(point)/Vector2(dimensions)),"Critical guard accounts for real Camera3D shake offsets")
  viewport.queue_free();await process_frame
 check(Fit.fit([],50,1.7,Rect2(0,0,1,1),12).distance==12,"Empty groups preserve requested distance")
 for invalid in [Rect2(0,0,0,1),Rect2(-1,0,1,1),Rect2(0,0,2,1)]:
  check(Fit.fit([],50,1.7,invalid,12).distance==10,"Invalid safe region returns safe fallback")
 for value in [NAN,INF,-1.0]:check(Fit.fit([],value,1.7,Rect2(0,0,1,1),12).distance==10,"Invalid FOV returns finite fallback")
 var bounded: Dictionary=Fit.fit([Vector3(-10,0,0),Vector3(10,0,0)],50,1e-30,Rect2(.1,.1,.8,.8),10)
 check(is_finite(bounded.distance) and bounded.center.is_finite(),"Unsupported numeric scales terminate with a finite fallback")
 print("Perspective fit/real projection: ",failed," failed")
 quit(1 if failed else 0)
