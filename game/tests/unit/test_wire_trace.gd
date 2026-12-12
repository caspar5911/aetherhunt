extends "res://tests/test_case.gd"
func test_received_tiny_facing_preserves_authoritative_vector_precision()->void:
	var session:=preload("res://network/authority_session.gd").new({mode="field",party_size=1})
	session.join("trace-fixture");session.set_ready(1,true)
	# Actual CI counterexample: a nearly vertical authoritative facing vector.
	session.sim.hunters[1].facing=Vector2(0.000769950274843723,-0.9999997)
	var server_wire:=JSON.stringify({type="snapshot",state=session.snapshot()})
	var message:Dictionary=JSON.parse_string(server_wire)
	# Keep the exact received decimal; this host's server serializer can already
	# round it if the fixture goes through Vector2 serialization first.
	message.state.hunters[0].facing[0]=JSON.parse_string("0.000769950274843723")
	var client:=preload("res://network/authority_client.gd").new()
	check(client.receive_message(message),"real snapshot is accepted before logging")
	var model:=preload("res://client/party/party_state.gd").new()
	check(model.apply_snapshot(client.latest_snapshot,1),"validated frame presents through the real read model")
	check_eq(var_to_bytes(model.hunters[1].facing),var_to_bytes(session.sim.hunters[1].facing),"native facing retains the authority's exact Vector2 precision")
