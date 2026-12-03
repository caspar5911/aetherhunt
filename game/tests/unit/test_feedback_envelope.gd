extends "res://tests/test_case.gd"
const Envelope := preload("res://client/fx/shake_envelope.gd")

func test_shake_is_bounded_and_settles_to_exact_neutral() -> void:
	var e := Envelope.new()
	e.add_impact(20.0)
	for i in 60:
		var offset: Vector2=e.step(1.0/60.0,1.0)
		check(offset.length()<=.23,"Even a huge hit has bounded camera displacement")
	check_eq(e.step(.01,1.0),Vector2.ZERO,"Finished shake returns to exact neutral")

func test_disabling_shake_clears_the_old_hit() -> void:
	var e := Envelope.new()
	e.add_impact(1.0)
	check(e.step(.04,1.0).length()>0,"Impact produces a visible translation")
	check_eq(e.step(.01,0.0),Vector2.ZERO,"Disabled shake immediately resets the view")
	check_eq(e.step(.01,1.0),Vector2.ZERO,"Re-enabling does not replay an old impact")

func test_overlap_extends_feedback_without_exceeding_cap() -> void:
	var e := Envelope.new()
	e.add_impact(.8)
	e.step(.15,1.0)
	e.add_impact(.5)
	check(e.step(.2,1.0).length()>0,"A second hit extends the response")
	check_eq(e.step(1.0,1.0),Vector2.ZERO,"Overlapping hits still settle")

func test_equal_elapsed_time_is_independent_of_frame_rate() -> void:
	var slow := Envelope.new()
	var fast := Envelope.new()
	slow.add_impact(1.0)
	fast.add_impact(1.0)
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	for i in 6:a=slow.step(1.0/30.0,.7)
	for i in 24:b=fast.step(1.0/120.0,.7)
	check(a.distance_to(b)<.0002,"30 and120FPS give the same envelope at200ms")

func test_out_of_range_strength_cannot_break_camera_bounds() -> void:
	for strength in [100.0, INF, NAN, -1.0]:
		var e := Envelope.new()
		e.add_impact(1.0)
		var value: Vector2=e.step(.001,strength)
		check(is_finite(value.x) and is_finite(value.y),"Malformed settings never poison the camera")
		check(absf(value.x)<=.16 and absf(value.y)<=.10,"Even out-of-range strength respects the camera bounds")
