extends SceneTree
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:run.call_deferred()
func run()->void:
	var invite:=preload("res://client/party/party_invite.gd")
	var screen:Node=load("res://client/party/party_screen.gd").new()
	root.add_child(screen)
	await process_frame
	screen.invite_input.text=invite.create("dtls://localhost:34567","fixture_ticket")
	screen.join_party()
	check(screen.client.get_script().resource_path=="res://network/authority_enet_client.gd","native Party entry selects protected client from invitation")
	check(screen.controller.client==screen.client,"controller references selected transport")
	var previous:RefCounted=screen.client
	screen.invite_input.text=invite.create("ws://127.0.0.1:34568","fixture_next")
	screen.join_party()
	check(screen.client.get_script().resource_path=="res://network/authority_client.gd","later WebSocket party selects existing path")
	check(screen.controller.client==screen.client,"controller follows the new client")
	previous.received.emit({type="joined",ok=true,actor_id=99,next_seq=1,resumed=false})
	check(not screen.get("_joined"),"superseded client's delayed signal cannot admit another party")
	screen.queue_free();await process_frame
	print("Party transport selection: %d failed" % failed)
	quit(0 if failed==0 else 1)
