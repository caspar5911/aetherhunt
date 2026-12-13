extends "res://tests/test_case.gd"
func _frame()->Script:
	if not ResourceLoader.exists("res://network/datagram_frame.gd"):
		check(false,"strict protected datagram framing exists");return null
	return load("res://network/datagram_frame.gd")

func test_original_json_decimal_is_preserved_without_round_trip()->void:
	var frame:=_frame()
	if frame==null:return
	var original:='{"type":"snapshot","tiny":0.000769950274843723}'
	var result:Dictionary=frame.decode(("AHU1"+original).to_ascii_buffer(),32768)
	check(result.get("ok",false),"valid versioned frame")
	check_eq(result.get("text"),original,"exact original packet text retained")
	check_eq(result.get("message",{}).get("type"),"snapshot","decoded dictionary supplied separately")

func test_framing_and_byte_limits_are_checked_before_parse()->void:
	var frame:=_frame()
	if frame==null:return
	var text:='{"x":"'+'x'.repeat(1016)+'"}' # Exactly1024 JSON bytes.
	check_eq(text.length(),1024,"boundary fixture size")
	check(frame.decode(("AHU1"+text).to_ascii_buffer(),1024).get("ok",false),"exact input bound accepted")
	check(not frame.decode(("AHU1"+text+" ").to_ascii_buffer(),1024).get("ok",true),"one extra byte refused")
	check(not frame.encode({x="x".repeat(1025)},1024).size(),"oversized outbound intent refused")
	for bad in ["AHU0{}","AHU2{}","{}","AHU1","AHU1[]","AHU1null","AHU1{bad}"]:
		check(not frame.decode(bad.to_ascii_buffer(),32768).get("ok",true),"unsupported/malformed frame refused")
	check(not frame.decode(("AHU1"+"x".repeat(32769)).to_ascii_buffer(),32768).get("ok",true),"server payload bound enforced")

func test_invalid_bytes_and_surrogates_do_not_reach_decoder()->void:
	var frame:=_frame()
	if frame==null:return
	for byte in [0,10,31,127,255]:
		var packet:PackedByteArray="AHU1{\"x\":\"a\"}".to_ascii_buffer()
		packet[10]=byte
		check(not frame.decode(packet,32768).get("ok",true),"noncanonical byte rejected before string decode")
	var encoded:PackedByteArray=frame.encode({label="冒険"},32768)
	check(frame.decode(encoded,32768).get("message",{}).get("label")=="冒険","legitimate UTF8 survives unchanged")
	for invalid in ["AHU1{\"x\":\"\\uD800\"}","AHU1{\"x\":\"\\uDC00\"}","AHU1{\"x\":\"\\uD800\\u0020\"}"]:
		check(not frame.decode(invalid.to_ascii_buffer(),32768).get("ok",true),"unpaired surrogate refused before permissive parser")
	for invalid in [PackedByteArray([0xc0,0xaf]),PackedByteArray([0xed,0xa0,0x80]),PackedByteArray([0xf4,0x90,0x80,0x80]),PackedByteArray([0xe3,0x81])]:
		var bytes:PackedByteArray="AHU1{\"x\":\"".to_ascii_buffer()
		bytes.append_array(invalid);bytes.append_array("\"}".to_ascii_buffer())
		check(not frame.decode(bytes,32768).get("ok",true),"overlong/surrogate/out-of-range/truncated UTF8 refused cleanly")
	check(frame.decode("AHU1{\"x\":\"\\uD83D\\uDC09\"}".to_ascii_buffer(),32768).get("message",{}).get("x")=="🐉","valid surrogate pair preserved")

func test_link_refuses_unsafe_tls_and_invalid_endpoints_without_connecting()->void:
	if not ResourceLoader.exists("res://network/dtls_link.gd"):
		check(false,"verified native DTLS link exists");return
	var script:=load("res://network/dtls_link.gd")
	var link:RefCounted=script.new()
	check_eq(link.open("localhost",34567,TLSOptions.client_unsafe()),ERR_INVALID_PARAMETER,"unsafe trust never reaches network")
	for address in ["","bad host","host@elsewhere","https://localhost","127.0.0.1:12"]:
		check_eq(link.open(address,34567),ERR_INVALID_PARAMETER,"invalid endpoint refused")
	for port in [-1,0,65536]:check_eq(link.open("localhost",port),ERR_INVALID_PARAMETER,"invalid remote port refused")
	check_eq(link.listen(0,null,null),ERR_INVALID_PARAMETER,"server needs certificate and private key")
	check_eq(link.get_ready_state(),3,"rejected configuration remains closed")

func test_abandoned_pending_resolvers_and_hosts_are_released()->void:
	if not ResourceLoader.exists("res://network/dtls_link.gd"):
		check(false,"verified native DTLS link exists");return
	var script:=load("res://network/dtls_link.gd")
	# More than the engine's256 resolver slots: abandoning a joining screen
	# must release its pending query and socket without calling a dead self.
	for attempt in 260:
		var link:RefCounted=script.new()
		check_eq(link.open("localhost",34567),OK,"pending link can be recreated after abandonment")
		link=null
