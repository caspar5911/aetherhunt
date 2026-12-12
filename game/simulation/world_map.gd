extends RefCounted
## A hunting ground's shape for the rules: where bodies may stand and move. Shared by the solo client, the hunt
## simulation and the authority, so all three agree on every wall. Positions are ground-plane Vector2(x, z).
## Implementations: world_clearing.gd (the round training clearing, exactly the original circle rules) and
## world_forest.gd (connected areas and paths). Scenery blockers are circles in `obstacles`; callers add moving
## bodies (the monster, hunters) to the blocker list they pass in.

var id := &""
var obstacles: Array = [] # [{centre: Vector2, radius: float}] scenery that blocks everything
var camp := Vector2.ZERO # (where hunters start and return to after a faint)
var monster_start := Vector2.ZERO
var hunter_start := Vector2.ZERO
## True when the client view builds solid walls for the edge (the clearing): the client body then needs no extra
## edge rule. The forest's edge is only this shape, so the client keeps the body on it.
var walled := false
## True for open hunting grounds (the forest): the monster roams, routes between areas, flees to its nest, and
## the camp is safe. False for the clearing, whose fight stays exactly as tuned.
var open := false
var nest := Vector2.ZERO
var camp_radius := 0.0


## Where to head next to reach `to` from `from` for a disc of radius r (the target itself when the way is straight).
func next_waypoint(_from: Vector2, to: Vector2, _r: float) -> Vector2:
	return to


## Is this point in the safe camp?
func in_camp(p: Vector2) -> bool:
	return open and p.distance_to(camp) <= camp_radius


## Can a disc of radius r stand here (ignoring obstacles)?
func inside(_p: Vector2, _r: float) -> bool:
	return true


## Moves a disc from start by delta; stops at walls and blockers. Returns where it ends.
func sweep(start: Vector2, delta: Vector2, _r: float, _blockers: Array) -> Vector2:
	return start + delta


## The non-sweeping move used by the solo monster: moves to `next`, then pushes it back inside and out of blockers.
## Returns [position, bumped].
func push_out(next: Vector2, _r: float, _blockers: Array) -> Array:
	return [next, false]


## The nearest point where a disc of radius r may stand (itself when already legal). A negative r allows that much
## outside (used for the camera).
func clamp_point(p: Vector2, _r: float) -> Vector2:
	return p


## Which named area a point is in (&"" when between areas).
func area_of(_p: Vector2) -> StringName:
	return &""


## Where the camera may be: kept inside the walkable ground (plus a margin) so scenery does not hide the hunter.
func camera_point(p: Vector2) -> Vector2:
	return p


## A vault passes through the monster in flight. On impact find a legal contact point against its current body,
## testing scenery and walls along the correction (the same search for every world, through this world's sweep).
func landing_contact(pos: Vector2, body: Dictionary, r: float, blockers: Array, fallback: Vector2) -> Vector2:
	var offset: Vector2 = pos - body.centre
	var separation := r + float(body.radius)
	if offset.length_squared() >= separation * separation:
		return pos
	var radial := offset.normalized() if offset.length_squared() > 0.000001 else fallback.normalized()
	if radial == Vector2.ZERO:
		radial = Vector2.RIGHT
	for i in 64:
		var rotation_step := ceili(i / 2.0) * (1 if i % 2 else -1)
		var target: Vector2 = body.centre + radial.rotated(rotation_step * TAU / 64.0) * (separation + 0.0001)
		var candidate := sweep(pos, target - pos, r, blockers)
		if candidate.distance_squared_to(body.centre) >= separation * separation:
			return candidate
	return pos


## Resolve a landing against the union of live bodies. A body may move into another
## during flight, so sweeping against them separately can trap the landing inside both.
## Sweep the correction through scenery, then require clearance from every body.
func landing_contacts(pos: Vector2, bodies: Array, r: float, fallback: Vector2) -> Vector2:
	if contact_clear(pos,bodies,r):return pos
	var radial:=fallback.normalized() if fallback!=Vector2.ZERO else Vector2.RIGHT
	var best:=pos
	var distance:=INF
	for i in 64:
		var direction:=radial.rotated(i*TAU/64.0)
		var reach:=0.0
		# Expand the ray interval connected to the landing until it exits the body union.
		for pass_index in bodies.size()+1:
			var extended:=reach
			for body in bodies:
				var relative:Vector2=pos-body.centre
				var along:=relative.dot(direction)
				var radius:=r+float(body.radius)+.0002
				var discriminant:=along*along-relative.length_squared()+radius*radius
				if discriminant<0:continue
				var root:=sqrt(discriminant)
				if -along-root<=reach+.0001 and -along+root>=0:
					extended=maxf(extended,-along+root)
			if extended<=reach:break
			reach=extended
		var candidate:=sweep(pos,direction*reach,r,obstacles)
		if contact_clear(candidate,bodies,r) and candidate.distance_squared_to(pos)<distance:
			best=candidate;distance=candidate.distance_squared_to(pos)
	return best

func contact_clear(pos:Vector2,bodies:Array,r:float)->bool:
	if not inside(pos,r):return false
	for body in obstacles+bodies:
		if pos.distance_to(body.centre)<r+float(body.radius):return false
	return true
