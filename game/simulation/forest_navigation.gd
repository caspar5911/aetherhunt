extends RefCounted
## Coarse, obstacle-aware navigation over the shared forest shape. No Nodes or private physics state.
## Static grids are cached per body radius. Searches are reused within a start/goal cell pair.
const CELL := 1.0
const MISSING := Vector2i(-999999,-999999)
const MAX_PATHS := 64
var _revision := 0
var _grids := {}
var _paths := {}

func next_waypoint(world: RefCounted, from: Vector2, to: Vector2, radius: float) -> Vector2:
 if not from.is_finite() or not to.is_finite() or not is_finite(radius) or radius<0:return from
 if _line_clear(world,from,to,radius):return to
 var radius_key := _key(radius)
 var grid: AStarGrid2D=_grid(world,radius_key)
 var start := _nearest(world,grid,from,radius)
 var goal := _nearest(world,grid,to,radius)
 if start==MISSING or goal==MISSING:return from
 var key := str(radius_key,":",start,":",goal)
 var path: PackedVector2Array
 if _paths.has(key):path=_paths[key]
 else:
  path=grid.get_point_path(start,goal)
  if _paths.size()>=MAX_PATHS:_paths.erase(_paths.keys()[0])
  _paths[key]=path
 if path.is_empty():return from
 # Bounded look-ahead smooths the coarse grid without cutting through circle blockers.
 for i in range(mini(path.size()-1,6),-1,-1):
  if from.distance_squared_to(path[i])>.04 and _line_clear(world,from,path[i],radius):return path[i]
 return from

## Builds the grid for this body radius now (about 50 ms for the forest), so the first chase in a hunt does not
## stall the tick that needs it. Safe to call again: a built grid is reused.
func prewarm(world: RefCounted, radius: float) -> void:
 if is_finite(radius) and radius>=0:_grid(world,_key(radius))

func has_grid(radius: float) -> bool:return _grids.has(_key(radius))

# Quantize upwards so shared cached grids never underestimate a caller's radius.
func _key(radius: float) -> int:return ceili(radius*1000.0)

func _grid(world: RefCounted, radius_key: int) -> AStarGrid2D:
 var revision: int=hash([world.areas,world.paths,world.obstacles])
 if revision!=_revision:
  _grids.clear()
  _paths.clear()
  _revision=revision
 if not _grids.has(radius_key):_grids[radius_key]=_build_grid(world,float(radius_key)/1000.0)
 return _grids[radius_key]

func _build_grid(world: RefCounted, radius: float) -> AStarGrid2D:
 var lo := Vector2(INF,INF)
 var hi := Vector2(-INF,-INF)
 for area in world.areas:
  lo=lo.min(area.centre-Vector2.ONE*float(area.radius))
  hi=hi.max(area.centre+Vector2.ONE*float(area.radius))
 lo=Vector2(floorf(lo.x),floorf(lo.y))-Vector2.ONE
 hi=Vector2(ceilf(hi.x),ceilf(hi.y))+Vector2.ONE
 var grid := AStarGrid2D.new()
 grid.cell_size=Vector2.ONE*CELL
 grid.offset=lo+Vector2.ONE*(CELL*.5)
 grid.region=Rect2i(Vector2i.ZERO,Vector2i(ceili((hi.x-lo.x)/CELL),ceili((hi.y-lo.y)/CELL)))
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
 grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_MANHATTAN
 grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_MANHATTAN
 grid.update()
 for y in range(grid.region.size.y):
  for x in range(grid.region.size.x):
   var id := Vector2i(x,y)
   var point := grid.get_point_position(id)
   var solid: bool=not world.inside(point,radius+.1)
   if not solid:
    for obstacle in world.obstacles:
     if point.distance_to(obstacle.centre)<radius+float(obstacle.radius)+.25:solid=true;break
   if solid:grid.set_point_solid(id)
 return grid

func _nearest(world: RefCounted, grid: AStarGrid2D, point: Vector2, radius: float) -> Vector2i:
 var cell := Vector2i(((point-grid.offset)/CELL).round())
 if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell) and _line_clear(world,point,grid.get_point_position(cell),radius):return cell
 var best := MISSING
 var distance := INF
 for y in range(-3,4):
  for x in range(-3,4):
   var candidate := cell+Vector2i(x,y)
   if not grid.is_in_boundsv(candidate) or grid.is_point_solid(candidate):continue
   var location := grid.get_point_position(candidate)
   var d := point.distance_squared_to(location)
   if d<distance and _line_clear(world,point,location,radius):best=candidate;distance=d
 return best

static func _line_clear(world: RefCounted, from: Vector2, to: Vector2, radius: float) -> bool:
 var delta := to-from
 var squared := delta.length_squared()
 for obstacle in world.obstacles:
  var centre: Vector2=obstacle.centre
  var t := clampf((centre-from).dot(delta)/maxf(squared,.000001),0.0,1.0)
  var distance := centre.distance_squared_to(from+delta*t)
  var expanded := radius+float(obstacle.radius)
  if distance<expanded*expanded-.000001:return false
 return world.clear_line(from,to,radius)
