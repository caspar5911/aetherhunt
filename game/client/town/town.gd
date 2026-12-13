extends Node3D
## Mossbrook, the hub between hunts: walk the town with the joystick, talk to the people who run it.
## - Captain Reyna (Hunt Master, by the forest gate): choose a monster and difficulty, then HUNT.
## - Brann the Smith (Forge): turn materials into stronger gear.
## - Elder Wynn (Hunters' Hall): daily quests and Today's Trial.
## - Tomas (Trainer, training yard): choose a weapon; Practice.
## Talking opens that page of the hunt-preparation screen (client/launcher.gd) over the town; its Town button closes it.
## The town is presentation only: saves, rewards and hunts go through the same launcher and hunt code as before.

const Layout := preload("res://client/town/town_layout.gd")
const TownArt := preload("res://client/town/town_art.gd")
const TownNpc := preload("res://client/town/town_npc.gd")
const Hunter := preload("res://client/hunter/hunter.gd")
const HunterCombat := preload("res://simulation/hunter_combat.gd")
const HuntCamera := preload("res://client/camera/hunt_camera.gd")
const Registry := preload("res://content/content_registry.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const LocalStore := preload("res://network/local_progression_store.gd")
const ThemeKit := preload("res://client/ui/theme_kit.gd")
const Plan := preload("res://client/ui/upgrade_plan.gd")
const Quests := preload("res://content/quests.gd")
const SafeArea := preload("res://client/ui/safe_area.gd")

## Same hand-over fields as the launcher (client/launcher.gd) so hunts return here with the player's choices.
var profile_path := ""
var weapon_id := "sword_and_shield"
var species_id := "bristleback"
var tier_id := ""
var world_id := "emerald_forest"
## "" = arrive at the gate; "forge" = arrive at the Smith with the Forge open (a debrief's Upgrade gear).
var open_page := ""

var profile := {}
var hunter: Hunter
var camera: HuntCamera
var touch: Control
var npcs := {} # id -> TownNpc
var villagers: Array = []
var overlay: Control # (the open launcher, or null)
var talk_button: Button
var _ui: CanvasLayer
var _overlay_layer: CanvasLayer
var _near := {} # (the NPC entry in talking range, or {})
var _banner: Label
var _menu_button: Button
var _field_button:Button
var _party_button:Button
var _dungeon_button:Button
var _ridge_button:Button
var _online_button:Button
## The Online Forge over the town (null when closed): spends the separate online hunter's trusted rewards.
var online_forge:Node
const Field:=preload("res://content/field_content.gd")
const Dungeon:=preload("res://content/dungeon_content.gd")
const Growth:=preload("res://content/adventure_growth.gd")


func _ready() -> void:
	if profile_path.is_empty():
		profile_path = OS.get_environment("AETHERHUNT_LOCAL_PROFILE")
		if profile_path.is_empty():
			profile_path = "user://development-profile.json"
	_load_profile()
	var art := TownArt.new()
	art.name = "Town"
	add_child(art)
	var arrive := Layout.SPAWN_FROM_FORGE if open_page == "forge" else Layout.SPAWN
	_spawn_hunter(arrive)
	camera = HuntCamera.new()
	camera.name = "TownCamera"
	camera.distance = 12.5
	camera.follow = hunter
	add_child(camera)
	camera.make_current()
	for entry in Layout.NPCS:
		var npc := TownNpc.new()
		npc.setup(entry, true)
		npc.observer = hunter
		add_child(npc)
		npcs[entry.id] = npc
	for entry in Layout.VILLAGERS:
		var v := TownNpc.new()
		v.setup(entry, false)
		v.observer = hunter
		add_child(v)
		villagers.append(v)
	_build_ui()
	_refresh_alerts()
	Controls.action_pressed.connect(_on_action)
	# (a broken save or an unfinished hunt needs the preparation screen's Recover / Close buttons straight away)
	if profile.is_empty() or String(profile.get("active", "")) != "":
		open_overlay("loadout")
	elif open_page != "":
		open_overlay(open_page, open_page == "forge")


func _exit_tree() -> void:
	if Controls.action_pressed.is_connected(_on_action):
		Controls.action_pressed.disconnect(_on_action)


func _load_profile() -> void:
	var loaded: Dictionary = LocalStore.new(profile_path).load_profile()
	profile = loaded.profile if loaded.ok else {}


## The hunter as the player has kitted it: chosen weapon plus equipped gear (so upgrades show in town too).
func _spawn_hunter(at: Vector2) -> void:
	var kit: Dictionary = Rules.resolve(profile, weapon_id) if not profile.is_empty() else Registry.weapon(weapon_id)
	if kit.is_empty():
		kit = Registry.weapon("sword_and_shield")
	hunter = Hunter.new()
	hunter.name = "Hunter"
	hunter.position = Vector3(at.x, 0.2, at.y)
	hunter.combat = HunterCombat.new(kit, 1)
	add_child(hunter)
	hunter.configure_appearance()
	hunter.rotation.y = 0.0


func _respawn_hunter() -> void:
	var at := Vector2(hunter.global_position.x, hunter.global_position.z)
	var turn := hunter.rotation.y
	hunter.queue_free()
	remove_child(hunter)
	_spawn_hunter(at)
	hunter.rotation.y = turn
	camera.follow = hunter
	for npc in npcs.values():
		npc.observer = hunter
	for v in villagers:
		v.observer = hunter


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.name = "UI"
	add_child(_ui)
	touch = preload("res://client/town/town_touch.gd").new()
	touch.name = "TouchControls"
	touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(touch)
	var theme := ThemeKit.make()
	_banner = Label.new()
	_banner.name = "Banner"
	_banner.text = "MOSSBROOK"
	_banner.theme = theme
	_banner.theme_type_variation = "Title"
	_banner.add_theme_font_size_override("font_size", 40)
	_banner.add_theme_color_override("font_outline_color", Color(0.04, 0.07, 0.1, 0.9))
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.position.y = 28
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_banner)
	var fade := _banner.create_tween()
	fade.tween_interval(2.2)
	fade.tween_property(_banner, "modulate:a", 0.0, 1.0)
	_menu_button = Button.new()
	_menu_button.name = "MenuButton"
	_menu_button.text = "Menu"
	_menu_button.theme = theme
	_menu_button.custom_minimum_size = Vector2(120, 52)
	_menu_button.position = Vector2(16, 16)
	_menu_button.pressed.connect(func() -> void: open_overlay("loadout"))
	_ui.add_child(_menu_button)
	_field_button=Button.new()
	_field_button.name="ExploreFieldsButton"
	_field_button.text="Explore fields"
	_field_button.theme=theme
	_field_button.theme_type_variation="PrimaryButton"
	_field_button.custom_minimum_size=Vector2(220,56)
	_field_button.pressed.connect(start_fields)
	_ui.add_child(_field_button)
	_party_button=Button.new();_party_button.name="PartyButton";_party_button.text="Party"
	_party_button.theme=theme;_party_button.custom_minimum_size=Vector2(144,56)
	_party_button.pressed.connect(start_party);_ui.add_child(_party_button)
	_dungeon_button=Button.new();_dungeon_button.name="BarrowButton"
	_dungeon_button.theme=theme;_dungeon_button.custom_minimum_size=Vector2(220,56)
	_dungeon_button.pressed.connect(start_dungeon);_ui.add_child(_dungeon_button)
	_ridge_button=Button.new();_ridge_button.name="RidgeButton"
	_ridge_button.theme=theme;_ridge_button.custom_minimum_size=Vector2(220,56)
	_ridge_button.pressed.connect(func()->void:start_fields("ember_ridge"));_ui.add_child(_ridge_button)
	# (the online hunter is a separate character from this solo save, by the owner's decision of 2026-12-13)
	_online_button=Button.new();_online_button.name="OnlineHunterButton";_online_button.text="Online hunter"
	_online_button.theme=theme;_online_button.custom_minimum_size=Vector2(220,56)
	_online_button.pressed.connect(open_online_forge);_ui.add_child(_online_button)
	_refresh_dungeon_button()
	talk_button = Button.new()
	talk_button.name = "TalkButton"
	talk_button.theme = theme
	talk_button.theme_type_variation = "PrimaryButton"
	talk_button.add_theme_font_size_override("font_size", 26)
	talk_button.visible = false
	talk_button.focus_mode = Control.FOCUS_NONE
	talk_button.pressed.connect(talk)
	_ui.add_child(talk_button)
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "Overlay"
	_overlay_layer.layer = 10
	add_child(_overlay_layer)
	get_viewport().size_changed.connect(_place_ui)
	_place_ui()


## TALK sits where ATTACK does in a hunt: bottom right, thumb-sized (about a quarter of the screen height).
func _place_ui() -> void:
	var view := get_viewport().get_visible_rect().size
	var safe := SafeArea.current(get_viewport())
	if safe.size.x <= 0.0:
		safe = Rect2(Vector2.ZERO, view)
	var d := clampf(view.y * 0.24, 110.0, 220.0)
	talk_button.size = Vector2(d * 1.5, d * 0.7)
	talk_button.position = safe.end - talk_button.size - Vector2(d * 0.25, d * 0.3)
	_menu_button.position = safe.position + Vector2(16, 16)
	# (right-aligned by real width: themed text can be wider than the minimum size)
	for button in [_field_button,_dungeon_button,_party_button,_ridge_button,_online_button]:button.size=button.get_combined_minimum_size()
	_field_button.position=Vector2(safe.end.x-_field_button.size.x-16,safe.position.y+16)
	_party_button.position=Vector2(_field_button.position.x-_party_button.size.x-12,safe.position.y+16)
	_dungeon_button.position=Vector2(safe.end.x-_dungeon_button.size.x-16,_field_button.position.y+_field_button.size.y+8)
	_ridge_button.position=Vector2(safe.end.x-_ridge_button.size.x-16,_dungeon_button.position.y+_dungeon_button.size.y+8)
	_online_button.position=Vector2(safe.end.x-_online_button.size.x-16,_ridge_button.position.y+_ridge_button.size.y+8)
	touch.excluded_rects.assign([Rect2(talk_button.position, talk_button.size), Rect2(_menu_button.position, _menu_button.size),Rect2(_field_button.position,_field_button.size),Rect2(_party_button.position,_party_button.size),Rect2(_dungeon_button.position,_dungeon_button.size),Rect2(_ridge_button.position,_ridge_button.size),Rect2(_online_button.position,_online_button.size)])

func start_party()->void:
	if is_queued_for_deletion() or _busy():return
	var party:Node=load("res://client/party/party_screen.gd").new();party.name="PartySession"
	party.return_profile_path=profile_path;party.weapon_id=weapon_id
	var parent:=get_parent();Controls.release_all();queue_free();parent.add_child.call_deferred(party)

## The barrow opens at adventurer level Dungeon.MIN_LEVEL; below it the button says what to reach.
func dungeon_unlocked()->bool:
	return not profile.is_empty() and Growth.level(int(profile.get("adventure",{}).get("xp",0)))>=Dungeon.MIN_LEVEL

func _refresh_dungeon_button()->void:
	if _dungeon_button==null:return
	var open:=dungeon_unlocked()
	_dungeon_button.text=Dungeon.NAME if open else "Barrow · reach Lv %d" % Dungeon.MIN_LEVEL
	_dungeon_button.disabled=not open
	_dungeon_button.theme_type_variation="PrimaryButton" if open else ""
	if _ridge_button!=null:
		var ridge:=ridge_unlocked()
		_ridge_button.text="Ember Ridge" if ridge else "Ember Ridge · reach Lv %d" % Field.RIDGE_MIN_LEVEL
		_ridge_button.disabled=not ridge

## Ember Ridge opens at adventurer level Field.RIDGE_MIN_LEVEL.
func ridge_unlocked()->bool:
	return not profile.is_empty() and Growth.level(int(profile.get("adventure",{}).get("xp",0)))>=Field.RIDGE_MIN_LEVEL

func start_dungeon()->void:
	if is_queued_for_deletion() or _busy():return
	_load_profile()
	if not dungeon_unlocked() or profile.active!="":
		_refresh_dungeon_button()
		if not profile.is_empty() and profile.active!="":open_overlay("loadout")
		return
	var dungeon:Node=load("res://client/field/dungeon_scene.tscn").instantiate()
	dungeon.weapon_id=weapon_id;dungeon.progress_path=profile_path
	var parent:=get_parent()
	Controls.release_all();queue_free();parent.add_child.call_deferred(dungeon)

func start_fields(world:="emerald_forest")->void:
	if is_queued_for_deletion() or _busy():return
	_load_profile()
	if profile.is_empty() or profile.active!="":
		open_overlay("loadout")
		return
	if world=="ember_ridge" and not ridge_unlocked():
		_refresh_dungeon_button();return
	var field:Node=load("res://client/field/field_scene.tscn").instantiate()
	field.weapon_id=weapon_id;field.progress_path=profile_path;field.field_world=world
	var parent:=get_parent()
	Controls.release_all();queue_free();parent.add_child.call_deferred(field)


## A full-screen page (the preparation launcher or the Online Forge) is over the town.
func _busy() -> bool:
	return overlay != null or online_forge != null


func _process(_delta: float) -> void:
	if _busy():
		return
	var me := Vector2(hunter.global_position.x, hunter.global_position.z)
	var near := Layout.npc_near(me)
	if near.get("id", "") != _near.get("id", ""):
		_near = near
		talk_button.visible = not near.is_empty()
		if not near.is_empty():
			talk_button.text = "%s\n%s" % [{target = "HUNT", forge = "FORGE", quests = "QUESTS", loadout = "WEAPONS"}[near.page], near.name]


func _unhandled_input(event: InputEvent) -> void:
	if not _busy() and event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_E or event.keycode == KEY_ENTER):
		talk()
		get_viewport().set_input_as_handled()


func _on_action(action: StringName) -> void:
	# (the hunt's ATTACK key also talks in town, so keyboard players need nothing new)
	if action == &"attack" and not _busy():
		talk()


## Talk to the NPC in range: they answer, and their page of the preparation screen opens.
func talk() -> void:
	if _busy() or _near.is_empty():
		return
	var npc: Node = npcs.get(_near.id)
	if npc != null:
		npc.say(String(_near.hello), 2.5)
	open_overlay(String(_near.page))


## Open the hunt-preparation screen on one page, over the town. The town stops taking input while it is open.
## `focus_upgrades`: arriving from a debrief's Upgrade gear (the Forge's upgrade button takes focus).
func open_overlay(page: String, focus_upgrades: bool = false) -> void:
	if overlay != null:
		overlay.select_home_page(page)
		return
	if online_forge != null:
		return
	_town_input(false)
	var launcher: Control = load("res://client/launcher.tscn").instantiate()
	launcher.profile_path = profile_path
	launcher.weapon_id = weapon_id
	launcher.species_id = species_id
	launcher.tier_id = tier_id
	launcher.world_id = world_id
	launcher.host = self
	launcher.start_page = page
	launcher.focus_upgrades = focus_upgrades
	launcher.closed.connect(close_overlay)
	overlay = launcher
	_overlay_layer.add_child(launcher)


## Back to the town: keep the player's choices, show any new gear, and take input again.
func close_overlay() -> void:
	if overlay == null:
		return
	var changed_kit: bool = overlay.weapon_id != weapon_id or JSON.stringify(overlay.profile.get("equipped", {})) \
		!= JSON.stringify(profile.get("equipped", {}))
	changed_kit=changed_kit or JSON.stringify(overlay.profile.get("adventure",{}))!=JSON.stringify(profile.get("adventure",{}))
	weapon_id = overlay.weapon_id
	species_id = overlay.species_id
	tier_id = overlay.tier_id
	world_id = overlay.world_id
	overlay.queue_free()
	overlay = null
	_load_profile()
	if changed_kit:
		_respawn_hunter()
	_town_input(true)
	_near = {}
	_refresh_alerts()


## Pauses (false) or resumes (true) the town under a full-screen page: touch, the hunter and every town button.
func _town_input(on: bool) -> void:
	Controls.release_all()
	touch.set_process_input(on)
	touch.visible = on
	hunter.set_physics_process(on)
	for button in [_menu_button,_field_button,_party_button,_dungeon_button,_ridge_button,_online_button]: button.visible = on
	if on: _refresh_dungeon_button()
	else: talk_button.hide()


## Opens the Online Forge over the town. It shows and spends the online hunter's trusted rewards (a separate character
## from this solo save), so closing it changes nothing here.
func open_online_forge() -> Node:
	if online_forge != null: return online_forge
	if overlay != null: return null
	_town_input(false)
	online_forge = preload("res://client/party/online_forge.gd").new()
	online_forge.weapon_id = weapon_id
	online_forge.closed.connect(close_online_forge)
	_overlay_layer.add_child(online_forge)
	return online_forge


func close_online_forge() -> void:
	if online_forge == null: return
	if not online_forge.is_queued_for_deletion(): online_forge.queue_free()
	online_forge = null
	_town_input(true)
	_near = {}


## "!" over the Smith when an upgrade is affordable, and over the Elder when a daily quest can be claimed.
func _refresh_alerts() -> void:
	if profile.is_empty():
		return
	var forge := false
	for step in [Plan.next_weapon(profile, weapon_id), Plan.next_armor(profile)]:
		if not step.is_empty() and Plan.can_pay(profile, step.cost):
			forge = true
	npcs.smith.set_alert(forge)
	var quests: Dictionary = profile.get("quests", {})
	var claimable := false
	if String(quests.get("date", "")) == Time.get_date_string_from_system():
		for q in Quests.progress(quests):
			if q.have >= q.goal and not q.claimed:
				claimable = true
	npcs.elder.set_alert(claimable)
