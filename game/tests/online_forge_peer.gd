extends SceneTree
## Test driver: the real party screen's Online hunter button, a pasted preparation invitation, then the Online Forge's
## own Upgrade armor and Socket buttons against a real preparation server. Prints FORGE <json> lines. Args: port ticket
const Invite:=preload("res://client/party/party_invite.gd")
var forge:Node
var started:=0
var stage:="connect"
func _initialize()->void:run.call_deferred()
func run()->void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var args:=OS.get_cmdline_user_args()
	var party:Node=load("res://client/party/party_screen.gd").new()
	party.weapon_id="sword_and_shield"
	root.add_child(party)
	for i in 3:await process_frame
	var open:Button=party.find_child("OnlineHunterButton",true,false)
	open.pressed.emit()
	for i in 2:await process_frame
	forge=party.get_node("UI/OnlineForge")
	forge.invite_input.text=Invite.create("ws://127.0.0.1:%s" % args[0],args[1])
	forge.find_child("PrepareConnect",true,false).pressed.emit()
	print("FORGE ",JSON.stringify({stage="invite",input_cleared=forge.invite_input.text==""}))
	started=Time.get_ticks_msec()
func _process(_d:float)->bool:
	if forge==null:return false
	if Time.get_ticks_msec()-started>30000:print("FORGE ",JSON.stringify({stage="timeout",status=forge.status.text}));quit(1);return true
	var view:Dictionary=forge.client.view
	if forge.client.waiting or not forge.client._queue.is_empty():return false
	match stage:
		"connect":
			if view.is_empty():return false
			var up:Button=forge.find_child("PrepareUpgrade_armor",true,false)
			print("FORGE ",JSON.stringify({stage="joined",level=int(view.adventure.xp),upgrade=up!=null and not up.disabled}))
			if up==null or up.disabled:quit(1);return true
			stage="upgrade";up.pressed.emit()
		"upgrade":
			if view.get("equipped",{}).get("helm","")=="":return false
			var socket:Button=forge.find_child("PrepareSocket_helm_bogfrog_card",true,false)
			print("FORGE ",JSON.stringify({stage="upgraded",helm=view.equipped.helm,socket=socket!=null}))
			if socket==null:quit(1);return true
			stage="socket";socket.pressed.emit()
		"socket":
			var helm:String=view.equipped.helm
			if String(view.items[helm].card)=="":return false
			print("FORGE ",JSON.stringify({stage="socketed",card=view.items[helm].card,status=forge.status.text,cards_left=int(view.inventory.get("bogfrog_card",-1))}))
			quit(0);return true
	return false
