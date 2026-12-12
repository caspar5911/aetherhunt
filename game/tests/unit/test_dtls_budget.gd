extends "res://tests/test_case.gd"
## The server's per-peer inbound budget: floods are retired, a slow poll's legitimate backlog is not.
const Link := preload("res://network/dtls_link.gd")

func feed(window:Dictionary,count:int,now:int,previous_poll:int)->int:
	var over:=0
	for i in count:
		if Link.budget_exceeded(window,now,previous_poll):over+=1
	return over

func test_a_burst_of_400_in_one_quick_poll_is_a_flood() -> void:
	check(feed({},400,10_000,9_984)>0,"a fresh peer's 400-packet burst within one frame exceeds the budget")

func test_a_backlog_read_after_a_one_second_stall_is_kept() -> void:
	var window:={}
	check_eq(feed(window,20,10_000,9_984),0,"normal traffic")
	# (the poll then stalls 2.5 s; 300 legitimate packets wait; the old window has expired)
	check_eq(feed(window,300,12_500,10_000),0,"a stall's backlog crossing a window boundary is not a flood")

func test_sustained_flooding_is_still_retired() -> void:
	var window:={}
	var over:=0
	for poll in 20: # (1000 packets/s for one second, polled every 50 ms)
		over+=feed(window,50,10_000+50*(poll+1),10_000+50*poll)
	check(over>0,"1000 packets/s for a second exceeds 256 + 400/s")

func test_legitimate_worst_case_resends_stay_inside_the_budget() -> void:
	var window:={}
	var over:=0
	for poll in 100: # (4 resends per 20 ms + ~60 inputs/s + heartbeats ≈ 265/s for 2 s, polled every 20 ms)
		over+=feed(window,6,10_000+20*(poll+1),10_000+20*poll)
	check_eq(over,0,"a client's bounded resend rate never trips the budget")
