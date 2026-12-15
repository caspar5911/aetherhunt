extends SceneTree
const Session:=preload("res://network/authority_session.gd")
const Rules:=preload("res://simulation/progression_rules.gd")
var failed:=0
func check(ok:bool,label:String)->void:
	if not ok:failed+=1;printerr("FAIL "+label)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var path:="res://client/party/party_screen.gd"
	check(ResourceLoader.exists(path),"native party screen exists")
	if not ResourceLoader.exists(path):quit(1);return
	var profile_path:="user://party-scene-"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
	var store:=preload("res://network/local_progression_store.gd").new(profile_path)
	var profile:=Rules.fresh("local-player")
	check(store.save_profile(profile)==OK,"protected local fixture saves")
	var before:=FileAccess.get_file_as_string(profile_path)
	for size in [Vector2i(1280,720),Vector2i(1536,720),Vector2i(960,720)]:
		var viewport:=SubViewport.new();viewport.size=size
		root.add_child(viewport)
		var screen:Node=load(path).new()
		screen.return_profile_path=profile_path
		viewport.add_child(screen)
		await process_frame;await process_frame
		var input:LineEdit=screen.find_child("InviteInput",true,false)
		var join:Button=screen.find_child("JoinButton",true,false)
		check(input!=null and input.secret,"invite is masked and editable")
		check(join!=null and join.custom_minimum_size.y>=48,"party action is thumb-sized")
		check(viewport.gui_get_focus_owner()!=null,"party screen has keyboard/gamepad focus")
		input.text="invalid invitation";join.pressed.emit()
		check(screen.status.text.to_lower().contains("invite"),"invalid invite gives an actionable message")
		var safe:=Rect2(Vector2(48,12),Vector2(size)-Vector2(70,24))
		screen.apply_safe_bounds(safe)
		await process_frame;await process_frame
		for widget in [input,join]:check(safe.encloses(widget.get_global_rect()),"party action stays inside cutout-safe bounds")
		var s:=Session.new({mode="field",party_size=2})
		s.join("online-one");s.join("online-two","aether_staff")
		s.set_ready(1,true);s.set_ready(2,true)
		s.sim.hunters[1].hp=37
		var view:=Rules.view(Rules.fresh("online-one"))
		screen.client.profile_view=view.duplicate(true);screen.client.progress_saving=true
		var state:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot()))
		check(screen.present_snapshot(state,1,view),"real authority snapshot presents")
		await process_frame;await physics_frame
		check(screen.hunter_views.size()==2 and screen.enemy_views.size()==6,"party scene shows every real actor and creature")
		check(screen.party_state.hunters[1].hp==37,"visible health is the authority's health")
		var patrol:Control=screen.get("patrol_tracker")
		check(patrol!=null,"online field shows a patrol objective")
		if patrol!=null:
			screen.apply_safe_bounds(safe) # Desktop present_snapshot queries full-window safe area; inject cutout after it.
			await process_frame
			check(patrol.report().have==0,"new online patrol starts empty")
			check(safe.encloses(patrol.global_panel_rect()),"patrol stays within cutout-safe bounds")
		check(screen.hunter_views[1].combat==screen.party_state.hunters[1],"hunter reads the snapshot model")
		check(screen.controller.has_method("aim_intent"),"cast aim preserves drag magnitude")
		if screen.controller.has_method("aim_intent"):
			check(absf(screen.controller.aim_intent(Vector2(.5,0)).length()-.5)<.001,"half drag stays half range after world conversion")
		var progress:Label=screen.get("_progress")
		check(progress.text.to_lower().contains("saving"),"pending server rewards are shown as saving")
		screen.client.receive_message({type="progress",view=view,saving=false})
		check(progress.text.to_lower().contains("saved"),"same-revision save settlement updates the status")
		var actor:Node3D=screen.hunter_views[1]
		var old:Vector3=actor.position
		actor.on_sim_event({type=&"dodged_start",hunter=1})
		await physics_frame
		check(actor.position.distance_to(old)<.001,"visual dodge cannot run local movement")
		# A dropped death snapshot must not lose progress: generation 2 proves the first defeat happened.
		for id in s.sim.creatures:
			s.sim.creatures[id].hp=0;s.sim.creatures[id].state=&"dead";s.sim.dead_until[id]=1800
		s.sim.generations[1]=2;s.sim.creatures[1].hp=100;s.sim.creatures[1].state=&"idle"
		s.sim.dead_until.erase(1)
		s.tick+=1
		check(screen.present_snapshot(JSON.parse_string(JSON.stringify(s.snapshot())),1,view),"patrol state comes from a valid authority snapshot")
		if patrol!=null:check(patrol.report().have==6 and patrol.report().complete,"online progress survives a missed death and a respawn")
		if patrol!=null:check(patrol.report().hint.contains("Online hunter"),"online patrol directs its separate character to Online hunter, not the solo Forge")
		s.tick+=3;s.sim.hunters[1].pos=Vector2(4,25);s.sim.creatures[1].pos=Vector2(4,19)
		screen.present_snapshot(JSON.parse_string(JSON.stringify(s.snapshot())),1,view)
		var landing:Vector2=screen.controller.ultimate_landing(Vector2.ZERO)
		check(landing.distance_to(Vector2(4,19))>=1.275-.001,"assisted leap preview ends outside the live target body")
		# Reusing the error/rejoin form for a new party must replace kit-specific UI.
		screen.get("_error").call("connection_lost")
		if patrol!=null:check(not patrol.visible,"a lost connection hides stale patrol guidance behind the rejoin form")
		screen.get("_received").call({type="joined",ok=true,actor_id=1,next_seq=1,resumed=false})
		var next_party:=Session.new({mode="field",party_size=1})
		next_party.join("next-party","marksman");next_party.set_ready(1,true);next_party.step()
		check(screen.present_snapshot(JSON.parse_string(JSON.stringify(next_party.snapshot())),1),"new party presents after a previous session")
		await process_frame
		check(screen.touch.kit.id==&"marksman","new party controls show the actual admitted kit")
		if patrol!=null:check(patrol.report().have==0,"new party resets the previous patrol objective")
		var ridge_party:=Session.new({mode="field",party_size=1,world_id="ember_ridge"})
		ridge_party.join("ridge-party");ridge_party.set_ready(1,true);ridge_party.tick=next_party.tick+10
		check(screen.present_snapshot(JSON.parse_string(JSON.stringify(ridge_party.snapshot())),1),"a new field world presents")
		if patrol!=null:check(patrol.report().total==6 and patrol.report().xp==90 and patrol.report().have==0,"Ridge uses its own patrol and bonus")
		check(FileAccess.get_file_as_string(profile_path)==before,"online presentation never writes the local save")
		viewport.free()
		await process_frame
	var town_view:=SubViewport.new();town_view.size=Vector2i(1280,720);root.add_child(town_view)
	var town:Node=load("res://client/town/town.tscn").instantiate();town.profile_path=profile_path;town_view.add_child(town)
	await process_frame;await process_frame
	var party:Button=town.find_child("PartyButton",true,false)
	check(party!=null,"party entry is reachable from town")
	if party!=null:
		party.pressed.emit();await process_frame;await process_frame
		check(town_view.find_child("PartyForm",true,false)!=null,"town entry opens the native party flow")
		check(FileAccess.get_file_as_string(profile_path)==before,"party navigation preserves the local save")
		var party_screen:Node
		for child in town_view.get_children():
			if child.has_method("present_snapshot"):party_screen=child
		check(party_screen!=null,"native party is the active scene")
		if party_screen!=null:
			party_screen.leave_party();party_screen.leave_party()
			await process_frame;await process_frame
			var towns:=0
			for child in town_view.get_children():
				if child.scene_file_path=="res://client/town/town.tscn":towns+=1
			check(towns==1,"rapid repeated Town/Leave produces one destination")
	town_view.free();await process_frame
	# Test-created fixture belongs to this script; preserve arbitrary owner saves.
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(profile_path+suffix):DirAccess.remove_absolute(profile_path+suffix)
	print("Party client scene: %d failed" % failed)
	quit(0 if failed==0 else 1)
