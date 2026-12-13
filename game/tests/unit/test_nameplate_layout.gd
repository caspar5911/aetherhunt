extends "res://tests/test_case.gd"
## Field nameplates never cover each other: overlapping plates stack upward, the target keeps its place.
const Layout := preload("res://client/field/nameplate_layout.gd")

func plate(id:int,x:float,y:float,priority:float) -> Dictionary:
	return {id=id,rect=Rect2(x,y,160,24),priority=priority}

func test_apart_plates_stay_put() -> void:
	var lifts:=Layout.stack([plate(1,0,0,0),plate(2,400,0,1)])
	check_eq(lifts,{1:0.0,2:0.0},"plates far apart are not moved")

func test_overlapping_plates_stack_and_the_target_stays() -> void:
	var lifts:=Layout.stack([plate(2,20,10,5.0),plate(1,0,0,0.0),plate(3,40,-5,9.0)])
	check_eq(float(lifts[1]),0.0,"the target (first priority) keeps its place")
	var rects:={}
	for e in [plate(2,20,10,5.0),plate(1,0,0,0.0),plate(3,40,-5,9.0)]:
		rects[e.id]=Rect2(e.rect.position-Vector2(0,float(lifts[e.id])),e.rect.size)
	for a in rects:
		for b in rects:
			if a<b:check(not rects[a].grow(-1.0).intersects(rects[b]),"plates %d and %d no longer overlap" % [a,b])
	check(float(lifts[2])>0.0 and float(lifts[3])>0.0,"the others are lifted")

func test_the_result_is_independent_of_input_order() -> void:
	var a:=[plate(1,0,0,0.0),plate(2,10,4,1.0),plate(3,30,8,2.0)]
	var b:=a.duplicate();b.reverse()
	check_eq(Layout.stack(a),Layout.stack(b),"same layout whatever order the plates come in")
