extends "res://tests/test_case.gd"
const Sampler := preload("res://client/hunter/attack_phase_sampler.gd")
func test_damage_tick_is_the_contact_pose_for_changed_timings() -> void:
 for duration in [3,7,12,33,60]:
  check_eq(Sampler.sample(&"windup",duration,duration,.8,.3),.3,"Windup finishes exactly at contact regardless of tuning")
  check_eq(Sampler.sample(&"dash",duration,duration,.8,.3),.3,"Dash contact uses the same timing contract")
  check_eq(Sampler.sample(&"recover",0,duration,.8,.3),.3,"First recovery tick starts at contact")
func test_clip_segments_are_bounded_monotone_and_finish() -> void:
 for phase in [&"windup",&"dash",&"recover"]:
  var previous := -1.0
  for elapsed in range(-2,62):
   var time := Sampler.sample(phase,elapsed,30,.8,.3)
   check(time>=0 and time<=.8,"Clip sampling never escapes animation bounds")
   check(time>=previous,"Pose time only moves forwards within a phase")
   previous=time
 check_eq(Sampler.sample(&"recover",30,30,.8,.3),.8,"Recovery reaches its ready endpoint")
func test_invalid_metadata_never_poisons_the_skeleton() -> void:
 for length in [-1.0,NAN,INF]:check_eq(Sampler.sample(&"windup",1,10,length,.3),0.0,"Invalid clip length is rejected")
 for contact in [-1.0,NAN,INF]:check_eq(Sampler.sample(&"recover",1,10,.8,contact),0.0,"Invalid contact marker is rejected")
 check_eq(Sampler.sample(&"idle",1,10,.8,.3),0.0,"Unrecognized phase is rejected")
 check_eq(Sampler.sample(&"windup",1,0,.8,.3),0.0,"Zero duration is rejected")
 check_eq(Sampler.sample(&"recover",0,10,.8,9.0),.8,"Out-of-range contact clamps to clip end")
