extends Camera3D
## Fixed MOBA orientation; pose-aware perspective fitting reserves space for the HUD and thumbs.
signal framed
const Fit := preload("res://client/camera/perspective_fit.gd")
const HERO_SAFE := Rect2(.27,.32,.31,.51)
const MONSTER_SAFE := Rect2(.02,.08,.96,.84)
const HEAD_SAFE := Rect2(.05,.18,.90,.60)
const FOOTPRINT_SAFE := Rect2(.06,.22,.88,.61)
@export var distance := 10.5
@export var pitch_degrees := 42.0
@export var follow_speed := 8.0
@export var min_zoom := .7
@export var max_zoom := 1.4
@export var frame_range := 22.0
var hud_top_clearance := 0.0 # absolute logical viewport pixels reserved by the HUD/coach
var hero_safe_rect := HERO_SAFE
var safe_view_rect := Rect2(0,0,1,1) # normalized usable viewport; world decoration can bleed outside
var world: RefCounted
var follow: Node3D
var target: Node3D
var zoom := 1.0
var _focus := Vector3.ZERO
var _dist := 10.5
var _last_follow := Vector3.ZERO
var target_weight := 0.0
var desired_distance := 10.5
var _clock := 0.0
var _held_distance := 10.5
var _hold_until := 0.0

func _ready() -> void:
 process_priority=100 # after Main, manual hunter poses, animation players and shake
 fov=50.0
 if is_instance_valid(follow):
  _last_follow=follow.global_position
  _place(1.0)

func _unhandled_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.pressed:
  if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=clampf(zoom-.08,min_zoom,max_zoom)
  elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=clampf(zoom+.08,min_zoom,max_zoom)

func _process(delta: float) -> void:
 _advance(delta)
 framed.emit()

func _advance(delta: float) -> void:
 if not is_instance_valid(follow):return
 _clock+=maxf(delta,0)
 var snapped := follow.global_position.distance_to(_last_follow)>12.0
 _last_follow=follow.global_position
 _place(1.0 if snapped else 1.0-exp(-follow_speed*maxf(delta,0)))

func _place(blend: float) -> void:
 if not is_instance_valid(follow):return
 var pitch := deg_to_rad(pitch_degrees)
 var back := Vector3(0,sin(pitch),cos(pitch))
 var up := Vector3(0,cos(pitch),-sin(pitch))
 var reference := follow.global_position+Vector3.UP*1.5
 var points: Array[Vector3]=[]
 var regions: Array[Rect2]=[]
 var critical_points: Array[Vector3]=[]
 var head_region := _head_region()
 # Skin bounds include current weapon poses and the actual leap lift without vertex scans.
 if follow.has_method("get_framing_points"):
  for point in follow.get_framing_points():points.append(point);regions.append(_region(MONSTER_SAFE))
 else:
  var hero_box := AABB(follow.global_position+Vector3(-.65,0,-.65),Vector3(1.3,2.8,1.3))
  for i in 8:points.append(hero_box.get_endpoint(i));regions.append(_region(MONSTER_SAFE))
 for direction in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
  points.append(follow.global_position+direction*.45);regions.append(_region(hero_safe_rect))
 if follow.has_method("get_head_framing_points"):
  for point in follow.get_head_framing_points():points.append(point);regions.append(head_region);critical_points.append(point)
 target_weight=0.0
 if is_instance_valid(target):
  var flat := target.global_position-follow.global_position;flat.y=0
  target_weight=1.0-smoothstep(frame_range*.82,frame_range,flat.length())
  if target_weight>0:
   var target_points: Array[Vector3]=[]
   if target.has_method("get_framing_points"):target_points=target.get_framing_points()
   else:
    var radius: float=float(target.get_meta("size",3.0))*.5
    var box := AABB(target.global_position-Vector3(radius,0,radius),Vector3(radius*2,radius*2,radius*2))
    for i in 8:target_points.append(box.get_endpoint(i))
   for i in target_points.size():
    points.append(reference.lerp(target_points[i],target_weight))
    regions.append(_region(MONSTER_SAFE if i<8 else FOOTPRINT_SAFE))
   if target.has_method("get_head_framing_points"):
    for point in target.get_head_framing_points():
     points.append(reference.lerp(point,target_weight));regions.append(head_region)
     if target_weight>=.999:critical_points.append(point)
 var local_points: Array[Vector3]=[]
 for point in points:
  var relative := point-reference
  local_points.append(Vector3(relative.x,relative.dot(up),relative.dot(back)))
 var minimum_z := INF;var maximum_z := -INF
 for point in local_points:minimum_z=minf(minimum_z,point.z);maximum_z=maxf(maximum_z,point.z)
 var depth_center := (minimum_z+maximum_z)*.5
 for i in local_points.size():local_points[i].z-=depth_center
 var viewport_size := get_viewport().get_visible_rect().size
 var aspect := viewport_size.x/maxf(viewport_size.y,1)
 var result: Dictionary=Fit.fit(local_points,fov,aspect,_region(MONSTER_SAFE),distance,regions)
 var center: Vector2=result.center
 var want_focus := reference+Vector3.RIGHT*center.x+up*center.y+back*depth_center
 desired_distance=float(result.distance)*clampf(zoom,min_zoom,max_zoom)
 # Retain a recent larger pose briefly instead of zooming in/out on every wing beat or swing.
 if blend>=1.0 or desired_distance>_held_distance:
  _held_distance=desired_distance;_hold_until=_clock+.6
 elif _clock<_hold_until:desired_distance=_held_distance
 else:_held_distance=desired_distance
 _focus=_focus.lerp(want_focus,clampf(blend,0,1))
 _dist=lerpf(_dist,desired_distance,clampf(blend,0,1))
 if zoom>=.999 and not critical_points.is_empty():
  var guard_points: Array[Vector3]=[]
  for point in critical_points:
   var relative := point-_focus
   guard_points.append(Vector3(relative.x-h_offset,relative.dot(up)-v_offset,relative.dot(back)))
  var guard := _region(Rect2(.02,.10,.96,.84))
  var safety_top := clampf(maxf(guard.position.y,(hud_top_clearance-4)/maxf(viewport_size.y,1)),guard.position.y,guard.end.y-minf(.1,guard.size.y*.5))
  guard.size.y=guard.end.y-safety_top;guard.position.y=safety_top
  _dist=Fit.minimum_for_center(guard_points,fov,aspect,guard,_dist)
 global_position=_focus+back*_dist
 # Clamp-free lens orientation keeps screen-space input fixed even beside irregular forest edges.
 rotation=Vector3(-pitch,0,0)


func _region(base: Rect2) -> Rect2:
 var usable := safe_view_rect.intersection(Rect2(0,0,1,1))
 if not usable.has_area():usable=Rect2(0,0,1,1)
 return Rect2(usable.position+base.position*usable.size,base.size*usable.size)


func _head_region() -> Rect2:
 var height := maxf(get_viewport().get_visible_rect().size.y,1)
 var base := _region(HEAD_SAFE)
 var top := clampf(maxf(base.position.y,hud_top_clearance/height),base.position.y,base.end.y-minf(.1,base.size.y*.5))
 return Rect2(base.position.x,top,base.size.x,base.end.y-top)
