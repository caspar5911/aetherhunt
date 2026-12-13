extends SceneTree
## Test driver: the real party screen's Online hunter button, a pasted preparation invitation, then the Online Forge's
## own Upgrade armor and Socket buttons against a real preparation server. Prints FORGE <json> lines. Args: port ticket
## [--from-town]: open it from Mossbrook's Online hunter button instead, then press Back and check the town resumes
## with its solo save untouched.
const Invite:=preload("res://client/party/party_invite.gd")
var forge:Node
var started:=0
var stage:="connect"
var town:Node
var solo_path:=""
var solo_before:=""
func _initialize()->void:run.call_deferred()
func run()->void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var args:=OS.get_cmdline_user_args()
	if "--from-town" in args:
		solo_path=OS.get_user_data_dir().path_join("online-forge-town-%d.json" % Time.get_ticks_usec())
		var solo:=preload("res://simulation/progression_rules.gd").fresh("solo-development")
		preload("res://network/local_progression_store.gd").new(solo_path).save_profile(solo)
		solo_before=FileAccess.get_file_as_string(solo_path)
		town=load("res://client/town/town.tscn").instantiate()
		town.profile_path=solo_path
		root.add_child(town)
		for i in 5:await process_frame
		var entry:Button=town.find_child("OnlineHunterButton",true,false)
		if entry==null or not entry.visible:print("FORGE ",JSON.stringify({stage="no_town_entry"}));quit(1);return
		entry.pressed.emit()
		for i in 2:await process_frame
		forge=town.online_forge
		var paused:bool=not town.touch.visible and not town.find_child("RidgeButton",true,false).visible and not entry.visible
		print("FORGE ",JSON.stringify({stage="town_paused",paused=paused}))
	else:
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
	if forge==null or stage in ["back","checked"] or not is_instance_valid(forge):return false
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
			if town==null:quit(0);return true
			stage="back";forge.find_child("PrepareBack",true,false).pressed.emit()
		"back":
			pass
	return false

## (from town) after Back: the forge is gone, the town takes input again and its solo save is unchanged.
func _physics_process(_d:float)->bool:
	if stage!="back" or town==null or town.online_forge!=null:return false
	stage="checked"
	var entry:Button=town.find_child("OnlineHunterButton",true,false)
	var resumed:bool=town.touch.visible and entry.visible and town.find_child("PartyButton",true,false).visible
	var untouched:=FileAccess.get_file_as_string(solo_path)==solo_before
	DirAccess.remove_absolute(solo_path)
	print("FORGE ",JSON.stringify({stage="town_resumed",resumed=resumed,solo_untouched=untouched}))
	quit(0 if resumed and untouched else 1);return true
