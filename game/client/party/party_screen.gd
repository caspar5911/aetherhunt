extends Node3D
## Native party session. Remote progress is display-only and never touches the local adventure save.
const Invite:=preload("res://client/party/party_invite.gd")
const State:=preload("res://client/party/party_state.gd")
const Client:=preload("res://network/authority_client.gd")
const ThemeKit:=preload("res://client/ui/theme_kit.gd")
const SafeArea:=preload("res://client/ui/safe_area.gd")
const Registry:=preload("res://content/content_registry.gd")
var return_profile_path:=""
var weapon_id:="sword_and_shield"
var client:=Client.new()
var party_state:=State.new()
var hunter_views:Dictionary={}
var enemy_views:Dictionary={}
var controller:Node
var camera:Camera3D
var hud:Control
var touch:Control
var status:Label
var invite_input:LineEdit
var ready_button:Button
var join_button:Button
var _kit:OptionButton
var _ui:CanvasLayer
var _form:PanelContainer
var _safe:=Rect2()
var _roster:Label
var _field_roster:Label
var _field_panel:PanelContainer
var _progress:Label
var _leave:Button
var _revive:Button
var _forest:Node3D
var _aim:Node3D
var _abilities:Node3D
var _fx:Node3D
var _flash:ColorRect
var _opening:=false
var _joined:=false
var _leaving:=false
var _returning:=false
var _opened_at:=0
var _age:=0.0
var _base_tick:=0
var _have_state:=false
var _ready_pending:=false
var _last_progress_revision:=-1
var _last_progress_saving:=false
var _last_xp:=-1
var _last_materials:=0
var patrol_tracker:Control
var _leave_started:=0
var _leave_retry:=0

func _button(parent:Node,text:String,name:String,handler:Callable)->Button:
	var button:=Button.new();button.name=name;button.text=text
	button.custom_minimum_size=Vector2(120,52);button.pressed.connect(handler)
	parent.add_child(button);return button

func _label(parent:Node,text:String,size:int=20)->Label:
	var label:=Label.new();label.text=text;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",size);parent.add_child(label);return label

func _ready()->void:
	_ui=CanvasLayer.new();_ui.name="UI";add_child(_ui)
	var background:=preload("res://client/ui/home_backdrop.gd").new();_ui.add_child(background)
	background.name="Backdrop"
	_form=PanelContainer.new();_form.name="PartyForm";_form.theme=ThemeKit.make();_ui.add_child(_form)
	var margin:=MarginContainer.new()
	for edge in ["left","top","right","bottom"]:margin.add_theme_constant_override("margin_"+edge,20)
	_form.add_child(margin)
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;margin.add_child(scroll)
	var column:=VBoxContainer.new();column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_theme_constant_override("separation",12);scroll.add_child(column)
	_label(column,"ADVENTURE TOGETHER",30)
	_label(column,"Party preview ·1–4 hunters\nPaste a fresh party invitation. Online progress is saved separately from your solo adventure.",18)
	invite_input=LineEdit.new();invite_input.name="InviteInput";invite_input.secret=true
	invite_input.placeholder_text="Party invitation";invite_input.max_length=2048;invite_input.custom_minimum_size.y=52;column.add_child(invite_input)
	_kit=OptionButton.new();_kit.custom_minimum_size.y=52
	for id in ["sword_and_shield","aether_staff","marksman","crusher"]:_kit.add_item(String(Registry.weapon(id).name))
	_kit.select(maxi(0,["sword_and_shield","aether_staff","marksman","crusher"].find(weapon_id)));column.add_child(_kit)
	var actions:=HBoxContainer.new();actions.add_theme_constant_override("separation",12);column.add_child(actions)
	join_button=_button(actions,"Join party","JoinButton",join_party)
	ready_button=_button(actions,"Ready","ReadyButton",ready_party);ready_button.disabled=true
	_button(actions,"Town / Leave","LeaveButton",leave_party)
	_button(actions,"Online hunter","OnlineHunterButton",open_online_forge)
	status=_label(column,"An invitation is required. Local adventures are available from town.",18)
	_roster=_label(column,"",18)
	_field_panel=PanelContainer.new();_field_panel.theme=ThemeKit.make();_field_panel.hide();_ui.add_child(_field_panel)
	var info:=VBoxContainer.new();info.add_theme_constant_override("separation",6);_field_panel.add_child(info)
	_progress=_label(info,"Online progress",18);_field_roster=_label(info,"",16)
	patrol_tracker=preload("res://client/field/patrol_tracker.gd").new()
	patrol_tracker.name="PatrolTracker";patrol_tracker.source=_patrol_data;patrol_tracker.hide();_ui.add_child(patrol_tracker)
	_leave=_button(_ui,"Leave party","FieldLeaveButton",leave_party);_leave.theme=ThemeKit.make();_leave.hide()
	_revive=_button(_ui,"Hold to revive","ReviveButton",func():pass);_revive.theme=ThemeKit.make();_revive.hide()
	_revive.button_down.connect(func():Controls.press(&"revive"))
	_revive.button_up.connect(func():Controls.release(&"revive"))
	controller=preload("res://client/party/party_controller.gd").new()
	controller.sim=party_state;controller.world=party_state.world;controller.client=client;controller.screen=self
	controller.sound=get_node_or_null("/root/SoundBank");add_child(controller)
	client.received.connect(_received)
	get_viewport().size_changed.connect(_resize)
	_resize();invite_input.grab_focus.call_deferred()

## Opens the Online Forge over the lobby: spend online rewards between hunts (a separate preparation invitation).
func open_online_forge()->Node:
	var forge:Node=_ui.get_node_or_null("OnlineForge")
	if forge!=null:return forge
	forge=preload("res://client/party/online_forge.gd").new()
	forge.weapon_id=weapon_id
	_ui.add_child(forge)
	return forge

func apply_safe_bounds(safe:Rect2)->void:
	_safe=safe
	var size:=Vector2(minf(720,safe.size.x-32),minf(540,safe.size.y-32))
	_form.position=safe.position+(safe.size-size)*.5;_form.size=size
	_field_panel.position=safe.position+Vector2(12,106);_field_panel.size=Vector2(300,160)
	if patrol_tracker!=null:SafeArea.apply(patrol_tracker,safe,get_viewport().get_visible_rect().size)
	_leave.position=Vector2(safe.end.x-144,safe.position.y+106)
	_revive.position=Vector2(safe.get_center().x-84,safe.end.y-80)
	if touch!=null:
		SafeArea.apply(touch,safe,get_viewport().get_visible_rect().size)
		touch.excluded_rects.assign([Rect2(_leave.position-touch.position,_leave.size),Rect2(_field_panel.position-touch.position,_field_panel.size),Rect2(_revive.position-touch.position,_revive.size)])
	if hud!=null:SafeArea.apply(hud,safe,get_viewport().get_visible_rect().size)
	if camera!=null:
		camera.safe_view_rect=Rect2(safe.position/get_viewport().get_visible_rect().size,safe.size/get_viewport().get_visible_rect().size)
		camera.hud_top_clearance=safe.position.y+(patrol_tracker.panel_rect().end.y+8 if party_state.world_id!=&"thornveil_barrow" else 130)
		if touch!=null:camera.hero_safe_rect=touch.foot_region()

func _resize()->void:apply_safe_bounds(SafeArea.current(get_viewport()))

func _select_client(endpoint:String)->void:
	if client.supports_endpoint(endpoint):return
	var trust:TLSOptions=client.tls_options
	client.received.disconnect(_received);client.close()
	client=preload("res://network/authority_enet_client.gd").new() if endpoint.begins_with("dtls://") else Client.new()
	client.tls_options=trust;client.received.connect(_received)
	controller.client=client

func join_party()->void:
	var invite:=Invite.parse(invite_input.text.strip_edges())
	if not invite.ok:
		status.text="That invite is not valid. Paste a fresh party invitation.";return
	Controls.release_all();_leaving=false;_ready_pending=false;_joined=false
	client.close();_select_client(invite.endpoint)
	weapon_id=["sword_and_shield","aether_staff","marksman","crusher"][_kit.selected]
	var result:Error=client.open(invite.endpoint,invite.ticket,weapon_id)
	invite_input.text="" # short-lived secret is retained only by the connecting client
	if result!=OK:_error("connection_failed");return
	_opening=true;_opened_at=Time.get_ticks_msec();_form.show();join_button.disabled=true
	status.text="Connecting to your party…";_kit.disabled=true

func ready_party()->void:
	if _ready_pending or client.actor_id==0:return
	if client.send_ready()==OK:_ready_pending=true;ready_button.disabled=true;status.text="Waiting for the party to ready…"

func leave_party()->void:
	if _leaving or _returning:return
	Controls.release_all()
	if _joined and client.get_ready_state()==WebSocketPeer.STATE_OPEN:
		_leaving=true;_form.show();_field_panel.hide();_leave.hide();patrol_tracker.hide()
		_leave_started=Time.get_ticks_msec();_leave_retry=_leave_started+500
		status.text="Leaving the party and keeping committed progress…"
		if touch!=null:touch.set_process_input(false);touch.hide()
		client.leave();return
	_return_to_town()

func _return_to_town()->void:
	if _returning:return
	_returning=true
	_opening=false;_joined=false;_leaving=true;client.close()
	var town:Node=load("res://client/town/town.tscn").instantiate()
	town.profile_path=return_profile_path;town.weapon_id=weapon_id
	var parent:=get_parent();queue_free();parent.add_child.call_deferred(town)

func _error(reason:String)->void:
	_opening=false;_joined=false;_leaving=false;Controls.release_all()
	_form.show();join_button.disabled=false;ready_button.disabled=true;_kit.disabled=false
	var messages:Dictionary={invalid_ticket="That invite expired or was already used. Get a fresh invitation.",party_locked="This adventure has already started. Get an invitation for your reserved place or a new party.",already_joined="Your hunter is connected elsewhere. Close that session before rejoining.",progression_unavailable="The party save service is unavailable. Try again with a fresh invitation.",connection_failed="Could not connect. Check your connection and use a fresh invitation.",connection_lost="Connection lost. Your hunter remains vulnerable for up to30 seconds. Paste a fresh invitation to rejoin.",connection_stalled="The party stopped responding. Paste a fresh invitation to rejoin safely."}
	status.text=messages.get(reason,"Could not join this party. Use a fresh invitation or return to town.")
	if touch!=null:touch.set_process_input(false);touch.hide()
	_field_panel.hide();_leave.hide();patrol_tracker.hide();client.close()
	invite_input.grab_focus.call_deferred()

func _received(message:Dictionary)->void:
	if message.get("ok")==false:
		if message.reason=="progression_busy":status.text="Party saves are busy. Retrying your invitation…";return
		_error(message.reason);return
	match message.get("type"):
		"joined":
			_joined=true;_last_progress_revision=-1;_last_xp=-1;_last_materials=0
			# A new invitation can admit another kit/party after an error. Rebuild
			# kit-bound controls and effect readers from the actual admitted state.
			for node in [touch,hud,_aim,_abilities]:
				if node!=null:node.queue_free()
			touch=null;hud=null;_aim=null;_abilities=null
			for node in hunter_views.values():node.queue_free()
			for node in enemy_views.values():node.queue_free()
			hunter_views.clear();enemy_views.clear()
			party_state=State.new();controller.sim=party_state;controller.world=party_state.world;controller.hunter=null;controller.reset_connection()
			_warden_announced=false;_won_announced=false;_denied_seen=-1
			_have_state=false
			if hud!=null:hud.sim=null
			status.text="Connected. Ready when you are."
		"snapshot":present_snapshot(message.state,client.actor_id,client.profile_view)
		"progress":_refresh_progress()
		"left":_return_to_town()

var _forest_world:=&""
var _warden_announced:=false
var _denied_seen:=-1 # (the authority's count of this member's refused presses, as last shown)
var _won_announced:=false

## A press the authority refused (camp, cooldown, busy, no dodge charges) shakes its button red, as in solo play.
## The first snapshot only sets the baseline, so an old refusal is not replayed after joining.
func _show_refusals(state:Dictionary,actor:int)->void:
	var shown:Array=preload("res://client/party/refusal_feedback.gd").newly_denied(state,actor,_denied_seen)
	_denied_seen=int(shown[1])
	if shown[0]!="" and touch!=null:touch.deny(StringName(shown[0]))

func present_snapshot(state:Dictionary,actor:int,progress:Dictionary={})->bool:
	if not party_state.apply_snapshot(state,actor,progress):return false
	_age=0;_base_tick=party_state.tick;_have_state=true
	_show_refusals(state,actor)
	controller.world=party_state.world
	if _forest!=null and _forest_world!=party_state.world_id:
		# (a different world: rebuild the scenery and creature views for it)
		_forest.queue_free();_forest=preload("res://client/world/forest_view.gd").new(party_state.world);add_child(_forest)
		camera.world=party_state.world
		if controller.hunter!=null:_forest.set_observer(controller.hunter,camera)
		for node in enemy_views.values():node.queue_free()
		enemy_views.clear()
	_forest_world=party_state.world_id
	if _forest==null:
		_forest=preload("res://client/world/forest_view.gd").new(party_state.world);add_child(_forest)
		camera=preload("res://client/camera/hunt_camera.gd").new();camera.world=party_state.world;add_child(camera);camera.make_current()
		_fx=preload("res://client/fx/combat_fx.gd").new();_fx.camera=camera;_fx.sound=controller.sound;add_child(_fx)
		_flash=ColorRect.new();_flash.mouse_filter=Control.MOUSE_FILTER_IGNORE;_flash.color=Color(0,0,0,0);_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);_ui.add_child(_flash);_fx.flash_rect=_flash
		var preferences:=get_node_or_null("/root/PlayerPreferences")
		if preferences!=null:
			_feedback(preferences.values);preferences.changed.connect(_feedback)
	for id in party_state.hunters:
		var h:RefCounted=party_state.hunters[id]
		if not hunter_views.has(id):
			var view:=preload("res://client/party/party_hunter.gd").new()
			view.combat=h;view.controller=controller;view.position=Vector3(h.pos.x,.2,h.pos.y)
			view.collision_layer=0;view.collision_mask=0;add_child(view);view.configure_appearance();hunter_views[id]=view
			_nameplate(view,3.1)
	for id in hunter_views.keys():
		if not party_state.hunters.has(id):hunter_views[id].queue_free();hunter_views.erase(id)
	for id in party_state.creatures:
		var foe:RefCounted=party_state.creatures[id]
		if enemy_views.has(id) and enemy_views[id].sim!=foe:enemy_views[id].queue_free();enemy_views.erase(id)
		if not enemy_views.has(id):
			var view:=preload("res://client/monster/bristleback_view.gd").new()
			view.definition=foe.data;view.sim=foe;view.position=Vector3(foe.pos.x,0,foe.pos.y)
			view.collision_layer=0;view.collision_mask=0;add_child(view);enemy_views[id]=view
			_nameplate(view,2.8)
	if hunter_views.has(actor):
		controller.hunter=hunter_views[actor];controller.reconcile();camera.follow=controller.hunter;camera.world=party_state.world
		_forest.set_observer(controller.hunter,camera)
		_fx.hunter=controller.hunter
		if touch==null:_build_combat_ui()
		hud.sim=party_state;hud.hunter_id=actor
		var view:Node3D=enemy_views.get(party_state.monster.entity_id)
		controller.hunter.target=view;camera.target=view if controller.hunter.position.distance_to(view.position)<14 else null;_fx.monster_view=view
		var portrait:="res://assets/ui/portraits/"+String(party_state.monster.data.id)+".png"
		hud.set("_portrait",load(portrait) if ResourceLoader.exists(portrait) else null)
		_aim.kit=controller.hunter.combat.kit;_aim.hunter=controller.hunter
		_abilities.sim=party_state
	else:
		if hud!=null:hud.sim=null
	for event in party_state.events:
		if event.has("hunter") and hunter_views.has(event.hunter):
			hunter_views[event.hunter].on_sim_event(event)
			if event.type==&"hit" and int(event.hunter)==actor:_fx.on_sim_event(event)
		elif event.has("spawn") and enemy_views.has(event.spawn):
			var view:Node3D=enemy_views[event.spawn];view.on_sim_event(event,party_state.tick)
			if event.type==&"part_hit":_fx._number(view.position+Vector3(0,1.4,0),roundi(event.damage),Color.WHITE,false)
	var active:bool=party_state.phase=="active" and not _leaving
	patrol_tracker.visible=active and not preload("res://content/field_content.gd").spawns_for(party_state.world_id).is_empty()
	_form.visible=not active;_field_panel.visible=active;_leave.visible=active
	_ui.get_node("Backdrop").visible=not active
	if touch!=null:touch.visible=active;touch.set_process_input(active)
	if party_state.phase=="ended":
		status.text="Barrow cleared! The Warden's rewards are saved. Leave to return to town." if party_state.result==&"won" else "Adventure ended. Committed experience and materials are kept. Leave to return to town."
	# (the barrow's Warden appears once the chambers are clear: announce it to every member)
	var warden:RefCounted=party_state.creatures.get(100) if party_state.world_id==&"thornveil_barrow" else null
	if warden!=null and not _warden_announced and _fx!=null and controller.hunter!=null:
		_warden_announced=true
		_fx._banner(controller.hunter.position+Vector3(0,3.2,0),"The Warden awakens!",Color("ff9a6a"))
		if controller.sound!=null:controller.sound.play("roar",0.0)
	if party_state.result==&"won" and not _won_announced and _fx!=null and controller.hunter!=null:
		_won_announced=true
		_fx._banner(controller.hunter.position+Vector3(0,3.2,0),"Barrow cleared!",ThemeKit.GOLD)
	var mine:Dictionary=party_state.members.get(actor,{})
	ready_button.disabled=party_state.phase!="waiting" or mine.is_empty() or not mine.connected or mine.ready or _ready_pending
	_refresh_roster();_refresh_progress();_resize()
	return true

func _patrol_data()->Dictionary:
	var nodes:={}
	var encounters:=[]
	for id in party_state.creatures:
		var foe:RefCounted=party_state.creatures[id]
		if int(party_state.generations.get(id,1))>1 or foe.state==&"dead":nodes[str(int(id))]=1
		encounters.append({id=int(id),name=String(foe.data.name),pos=foe.pos,alive=foe.state!=&"dead"})
	return {world=party_state.world_id,nodes=nodes,encounters=encounters,online=true,saving=client.progress_saving,
		pos=controller.predicted if controller.hunter!=null else Vector2.ZERO}

func _nameplate(view:Node3D,height:float)->void:
	var label:=Label3D.new();label.name="Nameplate";label.position.y=height
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.no_depth_test=true
	label.fixed_size=true;label.pixel_size=.001;label.font_size=20;label.outline_size=7
	view.add_child(label)

func _build_combat_ui()->void:
	var kit:Dictionary=controller.hunter.combat.kit
	touch=preload("res://client/ui/touch_controls.gd").new();touch.kit=kit;touch.readiness=_readiness;_ui.add_child(touch)
	hud=preload("res://client/ui/hunt_hud.gd").new();_ui.add_child(hud)
	_aim=preload("res://client/fx/aim_indicator.gd").new();_aim.controller=controller;_aim.hunter=controller.hunter;_aim.kit=kit;add_child(_aim)
	_abilities=preload("res://client/fx/ability_view.gd").new();_abilities.sim=party_state;add_child(_abilities)

func _feedback(values:Dictionary)->void:
	if _fx!=null:_fx.configure_feedback(float(values.shake),bool(values.reduce_flashes))

func _readiness(action:StringName)->float:
	if controller.hunter==null or not input_allowed():return -1
	var h:RefCounted=controller.hunter.combat
	if h.is_downed():return -1
	match action:
		&"skill_1":return 1.0-h.cleave_cd.remaining/maxf(.001,float(h.kit.cleave.cooldown))
		&"skill_2":return 1.0-h.charge_cd.remaining/maxf(.001,float(h.kit.shield_charge.cooldown))
		&"ultimate":return h.aether/maxf(1,float(h.kit.ultimate.aether_max))
		&"dodge":return 1 if h.dodges.charges>0 else 0
	return 1

func _refresh_roster()->void:
	var rows:PackedStringArray=[]
	for id in party_state.members:
		var member:Dictionary=party_state.members[id]
		var state:="Ready" if member.ready else "Preparing"
		if not member.connected:state="Rejoining · %ds" % ceili(float(member.reserved_until-party_state.authority_tick)/60)
		var h:RefCounted=party_state.hunters[id]
		rows.append("%s · %s · %s" % ["You" if id==party_state.local_actor else "Hunter %d" % id,String(h.kit.name),state])
	_roster.text="\n".join(rows);_field_roster.text=_roster.text

func _refresh_progress()->void:
	if client.profile_view.is_empty():
		_progress.text=("Thornveil Barrow" if party_state.world_id==&"thornveil_barrow" else "Party field")+" · development session";return
	var view:Dictionary=client.profile_view
	if int(view.revision)==_last_progress_revision and client.progress_saving==_last_progress_saving:return
	_last_progress_revision=int(view.revision)
	_last_progress_saving=client.progress_saving
	var materials:=0
	for count in view.inventory.values():materials+=int(count)
	var xp:=int(view.adventure.xp)
	_progress.text="Lv.%d · %d EXP\n%d materials · %s" % [preload("res://content/adventure_growth.gd").level(xp),xp,materials,"Saving rewards…" if client.progress_saving else "Saved online"]
	if _last_xp>=0 and xp>_last_xp and _fx!=null and controller.hunter!=null:
		_fx._banner(controller.hunter.position+Vector3(0,2.8,0),"+%d EXP · +%d materials" % [xp-_last_xp,maxi(0,materials-_last_materials)],ThemeKit.GOLD)
	_last_xp=xp;_last_materials=materials

func input_allowed()->bool:
	return _joined and not _leaving and _have_state and _age<.5 and party_state.phase=="active" and not _form.visible and client.get_ready_state()==WebSocketPeer.STATE_OPEN and party_state.hunters.has(client.actor_id)

func _process(delta:float)->void:
	_age+=delta
	if _opening:
		client.poll()
		if not _opening:return
		if client.get_ready_state()==WebSocketPeer.STATE_CLOSED:_error("connection_lost" if _joined else "connection_failed")
		elif not _joined and Time.get_ticks_msec()-_opened_at>8000:_error("connection_failed")
		elif _leaving:
			if Time.get_ticks_msec()-_leave_started>10000:_error("connection_lost")
			elif Time.get_ticks_msec()>=_leave_retry:client.leave();_leave_retry=Time.get_ticks_msec()+500
		elif _joined and _have_state and _age>2:_error("connection_stalled")
	if not _have_state:return
	party_state.tick=_base_tick+(mini(3,floori(_age*60)) if party_state.phase=="active" else 0)
	for id in hunter_views:
		var view:Node3D=hunter_views[id];var h:RefCounted=party_state.hunters[id]
		var pos:Vector2=controller.predicted if id==party_state.local_actor and input_allowed() else party_state.sample_hunter(int(id),_age/.05)
		var desired:=Vector3(pos.x,.2,pos.y)
		var previous:Vector3=view.position
		view.position=desired if previous.distance_to(desired)>2 else previous.lerp(desired,clampf(delta*30,0,1))
		view.velocity=(view.position-previous)/maxf(delta,.001)
		view.rotation.y=atan2(-h.facing.x,-h.facing.y)
		var plate:Label3D=view.get_node("Nameplate")
		plate.text="%s · %d / %d" % ["You" if id==party_state.local_actor else "Hunter %d" % id,ceili(h.hp),ceili(h.max_hp)]
		plate.modulate=ThemeKit.GOLD if id==party_state.local_actor else Color("a3ddd3")
	for view in enemy_views.values():
		view.sync(party_state.tick,delta)
		var plate:Label3D=view.get_node("Nameplate")
		plate.visible=view.sim.state!=&"dead"
		plate.text="%s · %d / %d" % [view.sim.data.name,ceili(view.sim.hp),ceili(view.sim.max_hp)]
		plate.modulate=ThemeKit.GOLD if view.sim==party_state.monster else Color("b5d8c7")
	var can_revive:=false
	if input_allowed():
		for id in party_state.hunters:
			if id!=party_state.local_actor and party_state.hunters[id].is_downed() and party_state.hunters[id].pos.distance_to(controller.predicted)<=1.6:can_revive=true
	_revive.visible=can_revive
	if not can_revive:Controls.release(&"revive")

func _exit_tree()->void:
	Controls.release_all();client.close()
