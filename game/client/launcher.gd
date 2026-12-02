extends Control
## The home screen: pick a weapon and a monster, upgrade with one tap, and HUNT. Built in code with the shared theme
## (client/ui/theme_kit.gd). Upgrades use the existing crafting rules through client/ui/upgrade_plan.gd: nothing new
## is saved, the plan just picks the next recipe and equips it.
## The original developer controls (every recipe, item, essence, mastery variant, backup recovery) still exist in a
## hidden "Developer tools" panel behind Settings: tests and troubleshooting use them, players never need to.

const Registry := preload("res://content/content_registry.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")
const LocalStore := preload("res://network/local_progression_store.gd")
const Worlds := preload("res://content/worlds.gd")
const ThemeKit := preload("res://client/ui/theme_kit.gd")
const Trials := preload("res://content/trials.gd")
const Quests := preload("res://content/quests.gd")
const Plan := preload("res://client/ui/upgrade_plan.gd")

const WEAPONS := ["sword_and_shield", "aether_staff", "marksman", "crusher"]
const WEAPON_BLURB := {"sword_and_shield": "Close up · block and bash", "aether_staff": "Keep distance · spells", "marksman": "Longest range · heavy shots, fragile", "crusher": "Slow swings · shatters stamina"}
const MONSTERS := ["bristleback", "moss_golem", "bogfrog", "gloomling", "emberwing", "sporeling"]
const MONSTER_BLURB := {"bristleback": "Giant boar · charges", "moss_golem": "Stone giant · armour plates", "bogfrog": "Bog toad · tongue and hops", "gloomling": "Blue imp · lunges and rakes", "emberwing": "Flying wyvern · dives and fire", "sporeling": "Fungal tyrant · spore clouds"}
const MONSTER_GATES := {"moss_golem": 1, "bogfrog": 2, "gloomling": 3, "emberwing": 4, "sporeling": 5} # (wins needed; matches progression_content.RANK_GATES)

var weapon_id := "sword_and_shield"
var species_id := "bristleback"
var tier_id := "" # ("" = standard, "alpha" = the harder Alpha variant, unlocked with a win)
var world_id := "emerald_forest" # (HUNT goes to the open forest; Practice uses the training clearing)
var profile_path := ""
var store: RefCounted
var profile := {}
var status: Label
var summary: Label
var recipe_picker: OptionButton
var item_picker: OptionButton
var essence_picker: OptionButton
var weapon_picker: OptionButton
var monster_picker: OptionButton
var world_picker: OptionButton
var recipe_ids: Array = []
var item_ids: Array = []
var essence_ids: Array = []

# home screen
var hunt_button: Button
var rank_label: Label
var stats_label: Label
var weapon_cards := {}
var monster_cards := {}
var tier_cards := {}
var weapon_row := {}
var armor_row := {}
var bag: HFlowContainer
var recover_button: Button
var abandon_button: Button
var advanced: Control
## The menu backdrop's orbiting camera (see _build_diorama).
var _diorama_cam: Camera3D
var _diorama_time := 0.0
## Today's Trial (content/trials.gd): the fiercer-monster-more-loot hunt of the day.
var _trial_of_today: String = Trials.for_date(Time.get_date_string_from_system())
## The daily-quest rows (id -> {text, have, button}), built once and refreshed from the profile.
var quest_rows := {}


func label(parent: Node, text: String, size: int = 18) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size",size)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(node)
	return node


func button(parent: Node, text: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size.y = 50
	node.pressed.connect(action)
	parent.add_child(node)
	return node


func picker(parent: Node) -> OptionButton:
	var node := OptionButton.new()
	node.fit_to_longest_item = false
	node.clip_text = true
	node.custom_minimum_size.y = 50
	parent.add_child(node)
	return node


func _styled(node: Control, variation: String) -> Control:
	node.theme_type_variation = variation
	return node


func _ready() -> void:
	if profile_path.is_empty():
		profile_path = OS.get_environment("AETHERHUNT_LOCAL_PROFILE")
		if profile_path.is_empty(): profile_path = "user://development-profile.json"
	store = LocalStore.new(profile_path)
	var loaded: Dictionary = store.load_profile()
	if loaded.ok: profile = loaded.profile
	theme = ThemeKit.make()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_diorama() # (the live world behind the menu, below every control)
	var bg := ColorRect.new()
	bg.color = Color(ThemeKit.BG, 0.18) # (a whisper of a veil; the world should feel present behind the menu)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_home()
	_build_advanced()
	if not loaded.ok: status.text = "Your save could not be read (" + loaded.reason + "). Your files are kept safe."
	refresh()
	hunt_button.grab_focus()


## The main menu's backdrop: the actual hunting clearing rendered live in a SubViewport, the camera
## slowly orbiting it. The first thing a player sees is the world they are about to hunt in.
func _build_diorama() -> void:
	var container := SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	var world: Node3D = preload("res://client/world/clearing.gd").new()
	viewport.add_child(world)
	var cam := Camera3D.new()
	viewport.add_child(cam)
	cam.position = Vector3(0, 15.0, 9.0)
	cam.rotation_degrees = Vector3(-62, 0, 0)
	_diorama_cam = cam


func _process(delta: float) -> void:
	if _diorama_cam != null:
		_diorama_time += delta * 0.05 # (one slow lap every ~2 minutes)
		var a := _diorama_time * TAU
		_diorama_cam.position = Vector3(sin(a) * 9.0, 15.0, cos(a) * 9.0)
		_diorama_cam.rotation = Vector3(-1.08, a + PI, 0)


func _build_home() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","top","right","bottom"]: margin.add_theme_constant_override("margin_"+side, 22)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",14)
	margin.add_child(page)
	# top bar: title, rank, settings
	var top := HBoxContainer.new()
	page.add_child(top)
	var title := Label.new()
	title.text = "AETHERHUNT"
	_styled(title, "Title")
	top.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	rank_label = Label.new()
	_styled(rank_label, "Muted")
	rank_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(rank_label)
	var settings := button(top, "Settings", func() -> void: advanced.visible = true)
	settings.custom_minimum_size = Vector2(130, 50)
	# Keep title and HUNT fixed; only the growing content region scrolls.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	# middle: loadout and upgrades
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 18)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(middle)
	var loadout := _panel(middle, 1.0)
	_heading(loadout, "Weapon")
	var wrow := GridContainer.new()
	wrow.columns = 2
	wrow.add_theme_constant_override("separation", 12)
	loadout.add_child(wrow)
	for id in WEAPONS:
		weapon_cards[id] = _card(wrow, Registry.weapon(id).name, WEAPON_BLURB[id], func() -> void: _choose_weapon(id), {"sword_and_shield":"hunter","aether_staff":"staff","marksman":"marksman","crusher":"crusher"}[id])
	_heading(loadout, "Monster")
	var mrow := GridContainer.new()
	mrow.columns = 3
	mrow.add_theme_constant_override("separation", 12)
	loadout.add_child(mrow)
	for id in MONSTERS:
		monster_cards[id] = _card(mrow, Registry.monster(id).name, MONSTER_BLURB[id], func() -> void: _choose_monster(id), id)
	var tier_head := _heading(loadout, "Difficulty")
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 12)
	loadout.add_child(trow)
	tier_cards = {"": _card(trow, "Standard", "The hunt as written", func() -> void: _choose_tier("")),
		"alpha": _card(trow, "Alpha", "Fiercer · better loot · 1 win", func() -> void: _choose_tier("alpha")),
		"elder": _card(trow, "Elder", "Brutal · best loot · 5 wins", func() -> void: _choose_tier("elder"))}
	# (Today's Trial: the fiercer-monster-more-loot hunt of the day, before the tips)
	var trial: Dictionary = Trials.MODIFIERS[_trial_of_today]
	var trial_card := Button.new()
	trial_card.toggle_mode = false
	trial_card.text = "TODAY'S TRIAL — %s\n%s · %s" % [trial.name, trial.text, trial.loot_text]
	trial_card.custom_minimum_size = Vector2(0, 84)
	trial_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trial_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trial_card.pressed.connect(func() -> void: start_hunt(false))
	_styled(trial_card, "PrimaryButton")
	trial_card.add_theme_font_size_override("font_size", 18)
	loadout.add_child(trial_card)
	# (daily quests: three goals that pay bonus materials, claimed from here)
	_heading(loadout, "Daily quests")
	for entry in Quests.progress(profile.get("quests", {})):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		loadout.add_child(row)
		var qtext := Label.new()
		qtext.text = entry.text
		qtext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qtext.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_styled(qtext, "Muted")
		row.add_child(qtext)
		var qhave := Label.new()
		qhave.custom_minimum_size.x = 56.0
		_styled(qhave, "Muted")
		row.add_child(qhave)
		var qclaim := button(row, "Claim", _claim_quest.bind(entry.id))
		qclaim.custom_minimum_size = Vector2(110, 48)
		quest_rows[entry.id] = {text = qtext, have = qhave, button = qclaim}
	var tips_head := _heading(loadout, "How to hunt")
	var tips := Label.new()
	tips.text = "Hold ATTACK to keep hitting · Drag a skill to aim it\nDodge out of the orange warnings · Break parts for loot\nWalk over loot to grab it · Upgrade · Hunt again"
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_styled(tips, "Muted")
	loadout.add_child(tips)
	var upgrades := _panel(middle, 1.15)
	var head := HBoxContainer.new()
	upgrades.add_child(head)
	_heading(head, "Upgrades")
	var hs := Control.new()
	hs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hs)
	stats_label = Label.new()
	_styled(stats_label, "Muted")
	head.add_child(stats_label)
	weapon_row = _upgrade_row(upgrades, "Weapon", func() -> void: upgrade("weapon"))
	armor_row = _upgrade_row(upgrades, "Armor", func() -> void: upgrade("armor"))
	_heading(upgrades, "Bag")
	bag = HFlowContainer.new()
	bag.add_theme_constant_override("h_separation", 8)
	bag.add_theme_constant_override("v_separation", 8)
	upgrades.add_child(bag)
	# bottom: messages, practice, HUNT
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	page.add_child(bottom)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.add_theme_color_override("font_color", ThemeKit.GOLD)
	bottom.add_child(status)
	recover_button = button(bottom, "Recover backup", recover)
	abandon_button = button(bottom, "Close unfinished hunt", abandon)
	var practice := button(bottom, "Practice", func() -> void: start_hunt(true, "clearing"))
	practice.custom_minimum_size = Vector2(150, 84)
	hunt_button = button(bottom, "HUNT", start_hunt)
	_styled(hunt_button, "PrimaryButton")
	hunt_button.custom_minimum_size = Vector2(300, 84)


func _panel(parent: Node, stretch: float) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = stretch
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	return v


func _heading(parent: Node, text: String) -> Label:
	var l := Label.new()
	l.text = text
	_styled(l, "Heading")
	parent.add_child(l)
	return l


func _card(parent: Node, name: String, blurb: String, action: Callable, art_id: String = "") -> Button:
	var b := Button.new()
	b.text = name + "\n" + blurb
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 112 if not art_id.is_empty() else 84)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not art_id.is_empty() and ResourceLoader.exists("res://assets/ui/portraits/"+art_id+".png"):
		b.icon = load("res://assets/ui/portraits/"+art_id+".png")
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 48)
		b.add_theme_font_size_override("font_size", 15)

	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_styled(b, "CardButton")
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _upgrade_row(parent: Node, title: String, action: Callable) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	box.add_child(line)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(info)
	var name := Label.new()
	name.add_theme_font_size_override("font_size", 21)
	info.add_child(name)
	var gain := Label.new()
	_styled(gain, "Muted")
	info.add_child(gain)
	var go := Button.new()
	go.text = "UPGRADE"
	go.custom_minimum_size = Vector2(170, 64)
	go.pressed.connect(action)
	line.add_child(go)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 12
	bar.max_value = 1.0
	bar.show_percentage = false
	box.add_child(bar)
	var cost := Label.new()
	_styled(cost, "Muted")
	box.add_child(cost)
	return {title = title, name = name, gain = gain, button = go, bar = bar, cost = cost}


## The original developer controls, unchanged, in a hidden panel (Settings → Developer tools).
func _build_advanced() -> void:
	advanced = PanelContainer.new()
	advanced.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	advanced.visible = false
	add_child(advanced)
	var margin := MarginContainer.new()
	for side in ["left","top","right","bottom"]: margin.add_theme_constant_override("margin_"+side, 8)
	advanced.add_child(margin)
	var scroll := ScrollContainer.new()
	margin.add_child(scroll)
	var all := VBoxContainer.new()
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_theme_constant_override("separation", 10)
	scroll.add_child(all)
	var top := HBoxContainer.new()
	all.add_child(top)
	label(top, "Settings · Developer tools", 26).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(top, "Close", func() -> void: advanced.visible = false).custom_minimum_size.x = 140
	# sound: one volume slider (the bank routes everything; 0 mutes)
	var sound_row := HBoxContainer.new()
	sound_row.add_theme_constant_override("separation", 12)
	all.add_child(sound_row)
	label(sound_row, "Sound", 20).custom_minimum_size.x = 110
	var volume := HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = 0.8
	volume.custom_minimum_size = Vector2(360, 40)
	volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volume.value_changed.connect(func(v: float) -> void:
		var bank := get_node_or_null(^"/root/SoundBank")
		if bank != null:
			bank.set_volume(v))
	sound_row.add_child(volume)
	summary = label(all, "", 17)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	all.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 490
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 490
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	label(left, "Loadout", 22)
	weapon_picker = picker(left)
	for id in WEAPONS: weapon_picker.add_item(Registry.weapon(id).name)
	weapon_picker.item_selected.connect(func(i): _choose_weapon(WEAPONS[i]))
	monster_picker = picker(left)
	for id in MONSTERS: monster_picker.add_item(Registry.monster(id).name)
	monster_picker.item_selected.connect(func(i): _choose_monster(MONSTERS[i]))
	world_picker = picker(left)
	for id in Worlds.IDS: world_picker.add_item(Worlds.NAMES[id])
	world_picker.select(Worlds.IDS.find(StringName(world_id)))
	world_picker.item_selected.connect(func(i): world_id = String(Worlds.IDS[i]))
	button(left, "Training · no rewards", func(): start_hunt(true))
	essence_picker = picker(left)
	button(left, "Equip selected essence", func():
		var i := picked(essence_picker, essence_ids)
		if i >= 0: mutate("essence", {"id": essence_ids[i]}))
	button(left, "Mastery: toggle Focused skill variant", func(): mutate("variant", {"id": "focused" if profile.get("variant", "") == "" else "", "weapon": weapon_id}))
	label(left, "Focused unlocks after 3 weapon wins: +50% skill stagger, +0.2s recovery.", 16)
	label(right, "Forge · every recipe", 22)
	recipe_picker = picker(right)
	button(right, "Craft / upgrade selected recipe", craft)
	item_picker = picker(right)
	button(right, "Equip selected owned item", equip)
	button(right, "Remove all equipped gear", func():
		for slot in ["weapon","helm","body","boots"]:
			if not mutate("equip", {"slot": slot, "item": ""}): break)
	button(right, "Recover backup (only after save error)", recover)
	button(right, "Abandon interrupted hunt (keep parts)", abandon)


func _choose_weapon(id: String) -> void:
	weapon_id = id
	_ensure_equipped()
	refresh()


func _choose_monster(id: String) -> void:
	var wins_needed: int = MONSTER_GATES.get(id, 0)
	if not profile.is_empty() and profile.wins < wins_needed:
		status.text = "Win %d more %s to unlock the %s." % [wins_needed - profile.wins, "hunt" if wins_needed - profile.wins == 1 else "hunts", Registry.monster(id).name]
		refresh()
		return
	species_id = id
	refresh()


func _choose_tier(id: String) -> void:
	var wins_needed: int = Registry.TIER_GATES.get(id, 0)
	if not profile.is_empty() and profile.wins < wins_needed:
		status.text = "Win %d more %s to face the %s." % [wins_needed - profile.wins, "hunt" if wins_needed - profile.wins == 1 else "hunts", Registry.Tiers.TIERS[id].label]
		refresh()
		return
	tier_id = id
	refresh()


## One tap: craft the next weapon or armor piece the plan names, then wear the best gear.
func upgrade(track: String) -> void:
	if profile.is_empty():
		return
	var step: Dictionary = Plan.next_weapon(profile, weapon_id) if track == "weapon" else Plan.next_armor(profile)
	if step.is_empty():
		status.text = "That's the best there is for now."
		return
	if not Plan.can_pay(profile, step.cost):
		status.text = "Need more loot: " + Plan.cost_text(profile, step.cost)
		return
	if mutate("craft", {"recipe": step.recipe, "source": step.source}):
		_ensure_equipped()
		status.text = "Upgraded! " + step.gain
	refresh()


## Wears the best owned weapon for the chosen kit and every armor piece (quietly; only when something changes).
func _ensure_equipped() -> void:
	if profile.is_empty():
		return
	for e in Plan.best_equips(profile, weapon_id):
		var r: Dictionary = store.transact(profile, op_id(), "equip", e)
		if r.ok:
			profile = r.profile


## The picker's selected index, or -1 (with a message) when nothing valid is selected: after a refused save a list
## can be empty, and indexing it with -1 would crash.
func picked(p: OptionButton, ids: Array) -> int:
	var i := p.selected
	if i < 0 or i >= ids.size():
		status.text = "Nothing selected."
		return -1
	return i


func op_id() -> String:
	return Crypto.new().generate_random_bytes(12).hex_encode()


func mutate(type: String, payload: Dictionary) -> bool:
	if profile.is_empty():
		status.text = "Save unavailable. Recover the backup or inspect the preserved file."
		return false
	var r: Dictionary = store.transact(profile,op_id(),type,payload)
	if r.ok:
		profile = r.profile
		status.text = "Saved: "+type.capitalize()
		refresh()
	else: status.text = "Could not save: "+r.reason
	return r.ok


## Claims a daily quest's reward. The op id carries the day, so a retried claim can never pay twice.
func _claim_quest(id: String) -> void:
	var day: String = Time.get_date_string_from_system()
	var r: Dictionary = store.transact(profile, "quest:" + day + ":" + id, "claim", {quest = id, date = day})
	if r.ok:
		profile = r.profile
		status.text = "Quest complete: " + String(Quests.QUESTS[id].text)
		refresh()
	else:
		status.text = "Could not claim: " + r.reason


func refresh() -> void:
	recover_button.visible = profile.is_empty()
	abandon_button.visible = not profile.is_empty() and profile.active != ""
	if profile.is_empty(): return
	var kit := Rules.resolve(profile, weapon_id)
	# home
	rank_label.text = "Hunter Rank %d  ·  %d %s   " % [profile.rank, profile.wins, "win" if profile.wins == 1 else "wins"]
	var base := Registry.weapon(weapon_id)
	stats_label.text = "HP %d  ·  Damage %+d%%" % [int(kit.hunter_hp), roundi((float(kit.chain[0].damage) / float(base.chain[0].damage) - 1.0) * 100.0)]
	for id in WEAPONS:
		weapon_cards[id].set_pressed_no_signal(id == weapon_id)
	for id in MONSTERS:
		var locked: bool = profile.wins < int(MONSTER_GATES.get(id, 0))
		monster_cards[id].disabled = locked
		monster_cards[id].text = Registry.monster(id).name + "\n" + (("Win %d more to unlock" % (int(MONSTER_GATES.get(id,0)) - profile.wins)) if locked else MONSTER_BLURB[id])
		monster_cards[id].set_pressed_no_signal(id == species_id)
	for id in tier_cards:
		var locked: bool = profile.wins < int(Registry.TIER_GATES.get(id, 0))
		tier_cards[id].disabled = locked
		tier_cards[id].set_pressed_no_signal(tier_id == id and not locked)
	# (daily quests: progress counts, the Claim button lights when the goal is met)
	var quests: Dictionary = profile.get("quests", {})
	for id in quest_rows:
		var have: int = int(quests.get(id, 0))
		var goal: int = int(Quests.QUESTS[id].goal)
		var claimed: bool = id in quests.get("claimed", [])
		quest_rows[id].have.text = "%d/%d" % [mini(have, goal), goal]
		quest_rows[id].button.disabled = claimed or have < goal
		quest_rows[id].button.text = "Done" if claimed else "Claim"
	if tier_id != "" and profile.wins < int(Registry.TIER_GATES.get(tier_id, 0)):
		tier_id = "" # (a save rolled back below the unlock: fall back to the standard hunt)
	_fill_row(weapon_row, Plan.next_weapon(profile, weapon_id), Plan.weapon_level(profile, weapon_id), Plan.weapon_max())
	_fill_row(armor_row, Plan.next_armor(profile), Plan.armor_level(profile), Plan.armor_max())
	for c in bag.get_children():
		c.queue_free()
	var any := false
	for id in profile.inventory:
		if int(profile.inventory[id]) > 0:
			any = true
			var chip := Label.new()
			chip.text = "%s ×%d" % [Plan.material_name(id), int(profile.inventory[id])]
			chip.add_theme_stylebox_override("normal", ThemeKit.box(Color("214038"), 10, Color.TRANSPARENT, 0, 10))
			bag.add_child(chip)
	if not any:
		var empty := Label.new()
		empty.text = "Empty: win hunts to collect loot"
		_styled(empty, "Muted")
		bag.add_child(empty)
	# developer tools
	var gear := []
	for id in profile.equipped.values(): gear.append(profile.items[id].recipe.replace("_"," ").capitalize())
	summary.text = "HR %d · Wins %d · Weapon mastery %d / 3 · HP %d · Basic damage %.1f · Essence: %s\nMaterials: %s\nEquipped: %s\nLast hunt rewards: %s" % [profile.rank,profile.wins,profile.mastery.get(weapon_id,0),int(kit.hunter_hp),float(kit.chain[0].damage),profile.essence.capitalize() if profile.essence != "" else "none",counts(profile.inventory),", ".join(gear) if not gear.is_empty() else "starter gear",counts(profile.last_rewards)]
	weapon_picker.select(WEAPONS.find(weapon_id))
	monster_picker.select(MONSTERS.find(species_id))
	recipe_ids = Content.recipes().keys()
	recipe_picker.clear()
	for id in recipe_ids:
		var recipe: Dictionary = Content.recipes()[id]
		recipe_picker.add_item(id.replace("_"," ").capitalize()+" · "+counts(recipe.cost))
	item_ids = profile.items.keys()
	item_picker.clear()
	for id in item_ids: item_picker.add_item(profile.items[id].recipe.replace("_"," ").capitalize()+" · "+id.right(6))
	essence_ids = [""]+profile.essences
	essence_picker.clear()
	for id in essence_ids: essence_picker.add_item("No essence" if id == "" else id.capitalize()+" · "+Content.ESSENCES[id].text)
	essence_picker.select(essence_ids.find(profile.essence))


func _fill_row(row: Dictionary, step: Dictionary, level: int, top: int) -> void:
	row.name.text = "%s   Lv %d / %d" % [row.title, level + 1, top + 1]
	if step.is_empty():
		row.gain.text = "Fully upgraded for now"
		row.cost.text = ""
		row.bar.value = 1.0
		row.button.disabled = true
		row.button.text = "MAX"
		return
	row.gain.text = "Next: " + step.gain
	row.cost.text = Plan.cost_text(profile, step.cost)
	row.bar.value = Plan.progress(profile, step.cost)
	var ready := Plan.can_pay(profile, step.cost)
	row.button.disabled = not ready
	row.button.text = "UPGRADE"
	row.button.theme_type_variation = "PrimaryButton" if ready else ""
	if ready:
		row.button.add_theme_font_size_override("font_size", 22)


func counts(values: Dictionary) -> String:
	var entries := []
	for id in values:
		if values[id] > 0: entries.append(id.replace("_"," ").capitalize()+" ×"+str(int(values[id])))
	return ", ".join(entries) if not entries.is_empty() else "none"


func craft() -> void:
	if profile.is_empty(): return
	var r := picked(recipe_picker,recipe_ids)
	if r < 0: return
	var recipe: String = recipe_ids[r]
	var source := ""
	var required: String = Content.recipes()[recipe].upgrade_from
	for id in profile.items:
		if profile.items[id].recipe == required:
			source = id
			break
	mutate("craft",{"recipe":recipe,"source":source})


func equip() -> void:
	var n := picked(item_picker,item_ids)
	if n < 0: return
	var item: String = item_ids[n]
	mutate("equip",{"slot":Content.recipes()[profile.items[item].recipe].slot,"item":item})


func recover() -> void:
	if not profile.is_empty():
		status.text = "Current profile is valid; backup rollback refused."
		return
	var result: Dictionary = store.recover_backup()
	if result.ok:
		profile = result.profile
		refresh()
	status.text = "Backup recovered and saved." if result.ok else "Recovery refused: "+result.reason


func abandon() -> void:
	if profile.is_empty() or profile.active == "": return
	mutate("finish",{"hunt":profile.active,"result":"failed","ticks":1,"roll":9})


func start_hunt(training: bool = false, world_override: String = "") -> void:
	if profile.is_empty(): return
	if profile.active != "":
		status.text = "An unfinished hunt is still open. Close it (you keep its loot) to start a new one."
		return
	if not training and profile.wins < int(MONSTER_GATES.get(species_id, 0)):
		status.text = "Win %d more %s to hunt the %s. Practice is always open." % [int(MONSTER_GATES.get(species_id, 0)) - profile.wins, "hunt" if int(MONSTER_GATES.get(species_id, 0)) - profile.wins == 1 else "hunts", Registry.monster(species_id).name]
		return
	if tier_id != "" and profile.wins < int(Registry.TIER_GATES.get(tier_id, 0)):
		status.text = "Win %d more %s to face the %s. Practice is always open." % [int(Registry.TIER_GATES.get(tier_id, 0)) - profile.wins, "hunt" if int(Registry.TIER_GATES.get(tier_id, 0)) - profile.wins == 1 else "hunts", Registry.Tiers.TIERS[tier_id].label]
		return
	var hunt_scene: Node = load("res://client/main.tscn").instantiate()
	hunt_scene.weapon_id = weapon_id
	hunt_scene.species_id = species_id
	hunt_scene.tier_id = tier_id
	hunt_scene.trial_id = "" if training else _trial_of_today
	hunt_scene.world_id = world_override if world_override != "" else world_id
	hunt_scene.progress_path = profile_path
	hunt_scene.training = training
	Controls.release_all()
	get_parent().add_child(hunt_scene)
	queue_free()
