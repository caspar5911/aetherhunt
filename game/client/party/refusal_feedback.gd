extends RefCounted
## Which press to show as refused, from the authority's per-member refusal count (protocol 8).
## Returns [action, count]: action is "" when nothing new was refused. A count of -1 (nothing seen yet) only sets
## the baseline, so an old refusal is not replayed after joining.
static func newly_denied(state:Dictionary,actor:int,seen:int)->Array:
	var mine:Array=state.get("hunters",[]).filter(func(h):return int(h.id)==actor)
	if mine.is_empty():return ["",seen]
	var denied:Dictionary=mine[0].denied
	var count:=int(denied.n)
	var action:String=String(denied.action) if seen>=0 and count>seen else ""
	return [action,count]
