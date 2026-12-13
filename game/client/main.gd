extends Node3D
## The P1 hunt: the greybox clearing, the hunter (Sword and Shield), the Bristleback, the hunt simulation, hit effects,
## the HUD, the camera and the touch controls. Built in code so it can be reviewed as text.

const SafeArea := preload("res://client/ui/safe_area.gd")
const Clearing := preload("res://client/world/clearing.gd")
const ForestView := preload("res://client/world/forest_view.gd")
const Worlds := preload("res://content/worlds.gd")
const Trials := preload("res://content/trials.gd")
const BristlebackView := preload("res://client/monster/bristleback_view.gd")
const Hunter := preload("res://client/hunter/hunter.gd")
const HuntCamera := preload("res://client/camera/hunt_camera.gd")
const TouchControls := preload("res://client/ui/touch_controls.gd")
const HuntHud := preload("res://client/ui/hunt_hud.gd")
const HuntController := preload("res://client/hunt/hunt_controller.gd")
const CombatFx := preload("res://client/fx/combat_fx.gd")
const AimIndicator := preload("res://client/fx/aim_indicator.gd")
const Bristleback := preload("res://content/bristleback.gd")
const SnS := preload("res://content/sword_and_shield.gd")
const Registry := preload("res://content/content_registry.gd")
const AbilityView := preload("res://client/fx/ability_view.gd")
const Roamers := preload("res://client/hunt/roamers.gd")
## Where a fresh forest visit's monster grazes: the meadow, a short walk from camp (the fight comes quickly).
const MEADOW_START := Vector2(4, 16)

const HUNTER_EVENTS := [&"dodged_start", &"face", &"move_started", &"hit", &"guarded", &"perfect_guard", &"perfect_dodge",
	&"downed", &"back_to_camp", &"shielded", &"shield_absorbed", &"strike"]

## 0 = a new random hunt each time; tests set a fixed seed for a reproducible hunt.
@export var seed_value := 0
@export var weapon_id := "sword_and_shield"
@export var species_id := "bristleback"
@export var tier_id := "" # ("" = standard, "alpha" = the Alpha variant: content/monster_tiers.gd)
@export var trial_id := "" # ("" = no trial, else a Today's Trial modifier: content/trials.gd)
## The hunting ground: "clearing" (the round training ground; the default for tests and balance bots) or
## "emerald_forest" (the open map).
@export var world_id := "clearing"
var world: RefCounted
var ability_view: Node3D
var progress_path := ""
var training := false
var progression: RefCounted
var loot: Node3D # (client/fx/loot_drops.gd: loot on the ground, walk over to collect)
var _loot_shown := {} # (item id -> count already dropped this hunt, so the win pile shows only what is new)
## The first-hunt coach (client/ui/coach.gd), only for a hunter with no wins yet.
var coach: Control
var _save_retry_at := 0
var _safe_rect := Rect2()
var _safe_controls: Array[Control]=[]
var _safe_poll := .5
var _home_button: Button
var _settings_button: Button
var _pointer: Control
## The roaming forest (client/hunt/roamers.gd): monsters carried from the previous hunt of a chain ({species, pos}),
## start positions for a chained hunt ({hunter, monster}), and how many hunts this forest visit has chained.
var roamer_entries: Array = []
var start_override := {}
var chain := 0
var roamers: Node3D

var hunter: Hunter
var camera: HuntCamera
var monster_view: BristlebackView
var controller: HuntController
var fx: CombatFx
var sound: Node # (client/fx/sound.gd: the sound bank; every sound goes through it)
var hud: HuntHud
var touch: TouchControls
var _debug: Label
var aim: AimIndicator
var _target_ring: MeshInstance3D


func _ready() -> void:
	var kit: Dictionary = Registry.weapon(weapon_id)
	if not progress_path.is_empty():
		var storage := preload("res://network/local_progression_store.gd").new(progress_path)
		var saved: Dictionary = storage.load_profile()
		if not saved.ok:
			set_process(false)
			return_to_selection.call_deferred()
			return
		if saved.ok:
			progression = preload("res://network/hunt_progression.gd").new(storage,saved.profile)
			kit = preload("res://simulation/progression_rules.gd").resolve(saved.profile,weapon_id)
			progression.begin(Crypto.new().generate_random_bytes(12).hex_encode(),species_id,weapon_id,training,tier_id,trial_id)
	var species: Dictionary = Trials.apply(Registry.monster(species_id, tier_id), trial_id)
	if kit.is_empty() or species.is_empty():
		push_error("Unknown selected content")
		return
	world = Worlds.make(StringName(world_id))
	if world == null:
		push_error("Unknown world " + world_id)
		return
	# (real forest hunts roam: other monsters wander, and a fresh visit's monster grazes near camp)
	var roaming: bool = _roaming_enabled()
	if roaming and start_override.is_empty():
		start_override = {monster = MEADOW_START}
	if start_override.has("monster"):
		world.monster_start = start_override.monster
	if start_override.has("hunter"):
		world.hunter_start = start_override.hunter
	var view: Node3D = Clearing.new() if world.id == &"clearing" else ForestView.new(world)
	view.name = "World"
	add_child(view)
	hunter = Hunter.new()
	hunter.name = "Hunter"
	hunter.position = Vector3(world.hunter_start.x, 0.2, world.hunter_start.y)
	add_child(hunter)
	monster_view = BristlebackView.new()
	monster_view.definition = species
	monster_view.name = "Bristleback"
	monster_view.position = Vector3(world.monster_start.x, 0.0, world.monster_start.y)
	add_child(monster_view)
	controller = _create_controller()
	controller.name = "Hunt"
	add_child(controller)
	controller.setup(species, kit, hunter, seed_value if seed_value != 0 else randi(), world)
	monster_view.sim = controller.sim.monster
	hunter.configure_appearance()
	if roaming:
		roamers = Roamers.new()
		roamers.name = "Roamers"
		add_child(roamers)
		var entries: Array = roamer_entries
		if entries.is_empty():
			entries = Roamers.generate(world, progression.profile, [world.hunter_start, world.monster_start], Roamers.COUNT,
				seed_value if seed_value != 0 else randi())
		roamers.setup(world, tier_id, entries, hunter, seed_value + 7 if seed_value != 0 else randi())
	controller.sim_event.connect(_on_sim_event)
	camera = HuntCamera.new()
	camera.name = "HuntCamera"
	camera.follow = hunter
	camera.world = world
	# (auto-target, MOBA style: the monster is the target from the start; no lock-on button)
	camera.target = monster_view
	hunter.target = monster_view
	add_child(camera)
	camera.make_current()
	if view.has_method("set_observer"):view.set_observer(hunter,camera)
	_target_ring = _make_target_ring()
	add_child(_target_ring)
	aim = AimIndicator.new()
	aim.name = "Aim"
	aim.hunter = hunter
	aim.controller = controller
	aim.kit = kit
	add_child(aim)
	fx = CombatFx.new()
	fx.name = "Fx"
	fx.camera = camera
	fx.hunter = hunter
	fx.monster_view = monster_view
	add_child(fx)
	sound = get_node_or_null(^"/root/SoundBank")
	if sound == null:
		sound = preload("res://client/fx/sound.gd").new()
		sound.name = "Sound"
		add_child(sound)
	fx.sound = sound
	var ui := CanvasLayer.new()
	ui.name = "UI"
	add_child(ui)
	# (a soft vignette: darkens only the screen's edges, so the eye stays on the fight in the middle)
	var vignette := TextureRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.texture = _vignette_texture()
	vignette.modulate = Color(1, 1, 1, 0.55)
	ui.add_child(vignette)
	# (the first-hunt coach: five hints for a hunter with no wins yet)
	var fresh: bool = progression == null or int(progression.profile.get("wins", 0)) == 0
	if fresh:
		coach = preload("res://client/ui/coach.gd").new()
		ui.add_child(coach)
		camera.hud_top_clearance=180.0
		camera._place(1.0)
	var flash := ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1, 0, 0, 0)
	ui.add_child(flash)
	fx.flash_rect = flash
	var preferences := get_node_or_null("/root/PlayerPreferences")
	if preferences!=null:
		_on_player_preferences_changed(preferences.values)
		preferences.changed.connect(_on_player_preferences_changed)
	touch = TouchControls.new()
	touch.name = "TouchControls"
	touch.readiness = _readiness
	touch.kit = kit
	ui.add_child(touch)
	hud = HuntHud.new()
	hud.name = "HUD"
	hud.sim = controller.sim
	hud.restart_requested.connect(restart)
	hud.upgrades_requested.connect(return_to_upgrades)
	hud.next_requested.connect(next_monster)
	ui.add_child(hud)
	var pointer := preload("res://client/ui/monster_pointer.gd").new()
	pointer.name = "MonsterPointer"
	pointer.camera = camera
	pointer.hunter = hunter
	pointer.monster_view = monster_view
	pointer.world = world
	pointer.monster_name = String(species.get("name", "Monster"))
	_pointer=pointer
	ui.add_child(pointer)
	_debug = Label.new()
	_debug.name = "Debug"
	_debug.add_theme_font_size_override(&"font_size", 12)
	_debug.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_debug.add_theme_constant_override(&"outline_size", 3)
	# (frame rate and seed are for development: shown only when run from the editor or with --debug-hud)
	_debug.visible = OS.has_feature("editor") or "--debug-hud" in OS.get_cmdline_user_args()
	ui.add_child(_debug)
	ability_view = AbilityView.new()
	ability_view.sim = controller.sim
	add_child(ability_view)
	var back := Button.new()
	back.name="HomeButton"
	_home_button=back
	back.text = "Home"
	back.theme = preload("res://client/ui/theme_kit.gd").make()
	back.position = Vector2(12, 104)
	back.custom_minimum_size = Vector2(120, 48)
	touch.excluded_rects.append(Rect2(back.position,back.custom_minimum_size))
	back.pressed.connect(return_to_selection)
	ui.add_child(back)
	var settings_panel := preload("res://client/ui/player_settings.gd").new()
	settings_panel.name="PlayerSettingsPanel"
	settings_panel.pause_game=true
	settings_panel.z_index=100
	ui.add_child(settings_panel)
	var settings := Button.new()
	_settings_button=settings
	settings.name="PlayerSettingsButton"
	settings.text="Settings"
	settings.theme=preload("res://client/ui/theme_kit.gd").make()
	settings.position=Vector2(144,104)
	settings.custom_minimum_size=Vector2(120,48)
	touch.excluded_rects.append(Rect2(settings.position,settings.custom_minimum_size))
	settings.pressed.connect(func() -> void:
		fx.reset_feedback()
		settings_panel.open_panel())
	ui.add_child(settings)
	loot = preload("res://client/fx/loot_drops.gd").new()
	loot.name = "Loot"
	loot.hunter = hunter
	loot.collected.connect(_on_loot_collected)
	add_child(loot)
	_safe_controls=[touch,hud,pointer,settings_panel]
	if is_instance_valid(coach):_safe_controls.append(coach)
	get_viewport().size_changed.connect(_sync_safe_ui)
	_sync_safe_ui()

func _create_controller() -> HuntController:
	return HuntController.new()

func _roaming_enabled() -> bool:
	return world.open and not training and progression!=null



## A radial vignette gradient, generated once (original; no texture asset needed).
func _vignette_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.5)])
	g.offsets = PackedFloat32Array([0.55, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 1.08) # (the dark rim starts well outside the centre and only bites at the corners)
	t.width = 256
	t.height = 256
	return t


func _on_sim_event(e: Dictionary) -> void:
	if progression != null: progression.observe(e,controller.sim.tick)
	_drop_loot(e)
	if coach != null and is_instance_valid(coach):
		coach.on_event(e, 1)
	if e.type in HUNTER_EVENTS:
		hunter.on_sim_event(e)
	monster_view.on_sim_event(e, controller.sim.tick)
	fx.on_sim_event(e)
	if is_instance_valid(ability_view):
		ability_view.on_sim_event(e)
	if e.type == &"refused" and int(e.get("hunter", -1)) == 1 and touch != null:
		touch.deny(StringName(e.get("action", &"")))
	if e.type == &"monster_dead" or e.type == &"hunt_over":
		Controls.release_all()
	if e.type == &"monster_dead" and is_instance_valid(roamers):
		roamers.fight_on = false
	if e.type == &"monster_dead":
		# (the kill flash: a quick gold pulse when the monster falls — the payoff beat)
		fx._edge_flash(Color(1.0,0.85,0.35,0.4),0.5)
	if e.type == &"hunt_over":
		touch.set_process_input(false)
		touch.hide()
		if is_instance_valid(coach):coach.hide()
	if e.type == &"hunt_over" and sound != null:
		sound.play("won" if e.get("result", &"") == &"won" else "lost", 0.0)


## Loot on the ground (only in hunts that earn rewards): a shard where a part first breaks, and the fallen monster's
## pile with whatever the win added (read from the saved rewards, so what you see is what you got), plus the carve
## bonus, which picking the pile up claims.
func _drop_loot(e: Dictionary) -> void:
	if progression == null or training or loot == null:
		return
	if e.type == &"part_broken" and e.get("first_break", false):
		var id := species_id + "_part"
		_loot_shown[id] = int(_loot_shown.get(id, 0)) + 1
		loot.spawn(Vector3(e.at.x, 0.0, e.at.y), {id: 1}, false)
	elif e.type == &"hunt_over" and e.get("result", &"") == &"won":
		var pile := {}
		for id in progression.profile.last_rewards:
			var extra := int(progression.profile.last_rewards[id]) - int(_loot_shown.get(id, 0))
			if extra > 0:
				pile[id] = extra
		pile["carve_bonus"] = 1
		loot.spawn(monster_view.global_position, pile, true)


func _on_loot_collected(items: Dictionary, carcass: bool) -> void:
	if carcass and progression != null and not progression.profile.hunts.get(progression.hunt,{}).get("carved",false):
		progression.carve() # (the once-per-hunt bonus that the Carve button used to claim)
	if coach != null and is_instance_valid(coach):
		coach.observe_loot()
	if sound != null:
		sound.play("rare" if items.keys().any(func(id): return String(id).ends_with("_rare")) else "pickup")
	var y := 2.8
	for id in items:
		var rare: bool = id.ends_with("_rare")
		var label := species_id.capitalize() + " common (bonus)" if id == "carve_bonus" \
			else ("RARE " + String(id).trim_suffix("_rare").replace("_", " ").capitalize() if rare else String(id).replace("_", " ").capitalize())
		# (a rare pickup announces itself in blue, like its gem and beam)
		fx._banner(hunter.global_position + Vector3(0, y, 0), "+%d %s" % [int(items[id]), label],
			Color(0.55, 0.75, 1.0) if rare else Color(1.0, 0.92, 0.55))
		y += 0.55


## How ready each touch button is (0..1), for the cooldown rings.
func _readiness(action: StringName) -> float:
	var c = hunter.combat
	if c == null:
		return 1.0
	match action:
		&"skill_1":
			return c.cleave_cd.progress()
		&"skill_2":
			return c.charge_cd.progress()
		&"dodge":
			return 1.0 if c.dodges.charges > 0 else c.dodges.refill_progress()
		&"ultimate":
			return c.aether / float(c.kit.ultimate.aether_max) # (the Aether gauge: full = ready)
	return 1.0


## A fresh hunt in place (works whether or not this is the tree's current scene).
func restart() -> void:
	if not _prepare_departure():return
	var fresh: Node3D = load("res://client/main.tscn").instantiate()
	fresh.seed_value = seed_value
	fresh.weapon_id = weapon_id
	fresh.species_id = species_id
	fresh.tier_id = tier_id
	fresh.trial_id = trial_id
	fresh.world_id = world_id
	fresh.progress_path = progress_path
	fresh.training = training
	var parent := get_parent()
	Controls.release_all()
	queue_free()
	parent.add_child.call_deferred(fresh)


## After a win in the roaming forest: go after the nearest roaming monster. A new hunt (its own saved record) starts
## where everyone stands; the other roamers carry over and one more wanders in, so the forest never runs dry.
func next_monster() -> void:
	if not is_instance_valid(roamers) or roamers.roamers.is_empty() or controller.sim.result != &"won":
		return
	var me := Vector2(hunter.global_position.x, hunter.global_position.z)
	var target: Dictionary = roamers.nearest(me)
	if not _prepare_departure():
		return
	var carried: Array = roamers.entries(target)
	var taken: Array = [me, target.sim.pos]
	for e in carried:
		taken.append(e.pos)
	carried.append_array(Roamers.generate(world, progression.profile, taken, 1, randi()))
	var fresh: Node3D = load("res://client/main.tscn").instantiate()
	fresh.weapon_id = weapon_id
	fresh.species_id = String(target.species)
	fresh.tier_id = tier_id
	fresh.trial_id = trial_id
	fresh.world_id = world_id
	fresh.progress_path = progress_path
	fresh.roamer_entries = carried
	fresh.start_override = {hunter = me, monster = target.sim.pos}
	fresh.chain = chain + 1
	var parent := get_parent()
	Controls.release_all()
	queue_free()
	parent.add_child.call_deferred(fresh)


func _prepare_departure() -> bool:
	# queue_free is deferred: another button can fire before this scene actually leaves the tree.
	# The first successful transition owns the destination; failed saves still allow a later retry.
	if is_queued_for_deletion():return false
	if progression==null:return true
	progression.abandon(controller.sim.tick)
	if not progression.retry():return false
	if controller.sim.result==&"won" and not training:
		var record: Dictionary=progression.profile.hunts.get(progression.hunt,{})
		if not record.get("carved",false):progression.carve()
	return progression.retry()


func return_to_upgrades() -> void:
	return_to_selection(true)


func return_to_selection(focus_upgrades: bool=false) -> void:
	if not _prepare_departure():return
	Controls.release_all()
	# (home is the town, Mossbrook: client/town/town.gd; "Upgrade gear" arrives at the Smith with the Forge open)
	var town: Node = load("res://client/town/town.tscn").instantiate()
	town.profile_path = progress_path
	town.weapon_id=weapon_id
	town.species_id=species_id
	town.tier_id=tier_id
	town.world_id=world_id
	town.open_page="forge" if focus_upgrades else ""
	var parent := get_parent()
	queue_free()
	parent.add_child.call_deferred(town)


func _sync_safe_ui() -> void:
	if not is_instance_valid(camera):return
	_apply_safe_rect(SafeArea.current(get_viewport()))
	_safe_poll=.5


func _apply_safe_rect(rect: Rect2) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var full := Rect2(Vector2.ZERO,viewport_size)
	var safe := rect.intersection(full)
	if not safe.has_area():safe=full
	if not safe.has_area():return
	var changed := not _safe_rect.is_equal_approx(safe)
	if changed:
		Controls.release_all() # geometry changes discard held/queued gestures, including late finger-up
		_safe_rect=safe
	for control in _safe_controls:SafeArea.apply(control,safe,viewport_size)
	_home_button.position=safe.position+Vector2(12,104)
	_settings_button.position=safe.position+Vector2(144,104)
	camera.safe_view_rect=Rect2(safe.position/viewport_size,safe.size/viewport_size)
	camera.hero_safe_rect=touch.foot_region()
	_pointer.set("bottom_span",Vector2(camera.hero_safe_rect.position.x*touch.size.x,camera.hero_safe_rect.end.x*touch.size.x))
	_update_safe_clearance()
	if changed:camera._place(1.0)


func _update_safe_clearance() -> void:
	var clearance: float=180 if is_instance_valid(coach) and coach.visible and not coach.done else HuntHud.HEAD_CLEARANCE
	if is_instance_valid(camera):camera.hud_top_clearance=_safe_rect.position.y+clearance
	if is_instance_valid(_pointer):_pointer.set("top_clearance",clearance)


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():_sync_safe_ui()


func _process(delta: float) -> void:
	_safe_poll-=maxf(delta,0)
	if _safe_poll<=0:_sync_safe_ui()
	_update_safe_clearance()
	if progression != null:
		if Time.get_ticks_msec() >= _save_retry_at and not progression.pending.is_empty():
			progression.retry()
			_save_retry_at = Time.get_ticks_msec()+2000
		var rewards := []
		for id in progression.profile.last_rewards:
			rewards.append(String(id).replace("_"," ").capitalize()+" ×"+str(int(progression.profile.last_rewards[id])))
		hud.reward_text = "Training · no progression" if training else "Earned: "+", ".join(rewards)
		if progression.error != "": hud.reward_text = "SAVE PENDING: "+progression.error+" · stay here to retry"
	hud.report=_debrief_report() if controller.sim.result!=&"" else {}
	monster_view.sync(controller.sim.tick, delta)
	_target_ring.visible = controller.sim.monster.state != &"dead"
	_target_ring.global_position = monster_view.global_position + Vector3(0, 0.05, 0)
	_debug.position = _safe_rect.position+Vector2(12,_safe_rect.size.y-22)
	_debug.text = "Combat preview · %d FPS · seed %d" % [Engine.get_frames_per_second(), controller.sim.monster.rng.seed]
	if coach != null and is_instance_valid(coach):
		var moving: bool = Vector2(hunter.velocity.x, hunter.velocity.z).length() > 1.0
		coach.observe_motion(moving)


func _make_target_ring() -> MeshInstance3D:
	return preload("res://client/fx/target_marker.gd").make()


func _on_player_preferences_changed(values: Dictionary) -> void:
	if is_instance_valid(fx):fx.configure_feedback(float(values.shake),bool(values.reduce_flashes))


## Read only: rewards come from this hunt's saved profile, never optimistic grants or a previous hunt.
func _debrief_report() -> Dictionary:
	var practice: bool=training or progression==null
	var rewards := {}
	var saving := false
	var next_text := "Practice the warning tells, then take on a hunt for materials."
	if not practice:
		saving=not progression.pending.is_empty() or not progression.error.is_empty()
		if progression.profile.hunts.has(progression.hunt):rewards=progression.profile.last_rewards.duplicate()
		var plan := preload("res://client/ui/upgrade_plan.gd")
		var step: Dictionary=plan.next_weapon(progression.profile,weapon_id)
		if step.is_empty():step=plan.next_armor(progression.profile)
		next_text="Your current equipment is fully upgraded. Try another weapon or a tougher hunt." if step.is_empty() else ("Upgrade available / "+String(step.gain) if plan.can_pay(progression.profile,step.cost) else "Next upgrade / "+plan.cost_text(progression.profile,step.cost)+"\n"+plan.hint(progression.profile,step.cost))
	var next_name := ""
	if not practice and controller.sim.result==&"won" and is_instance_valid(roamers) and not roamers.roamers.is_empty():
		next_name=roamers.display_name(roamers.nearest(Vector2(hunter.global_position.x,hunter.global_position.z)))
	return {next_name=next_name,chain=chain,outcome=String(controller.sim.result),species=species_id,monster_name=String(controller.sim.monster.data.name),ground_name="Emerald Forest" if world.open else "Woodland clearing",ticks=controller.sim.tick,parts=controller.sim.monster.broken.keys(),faints=controller.sim.faints,rewards=rewards,practice=practice,saving=saving,collecting=not practice and controller.sim.result==&"won" and is_instance_valid(loot) and loot.pending()>0,next_text=next_text}
