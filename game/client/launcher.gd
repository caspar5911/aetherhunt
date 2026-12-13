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
const Growth:=preload("res://content/adventure_growth.gd")
var specialization_buttons:Array[Button]=[]
var _growth_label:Label
var _explore_button:Button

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
var focus_upgrades := false
## Set by the town (client/town/town.gd) when this screen opens over it: HUNT replaces the town, and a Town button
## closes the screen (`closed`). `start_page` is the page the NPC that was talked to opens.
signal closed
var host: Node = null
var start_page := ""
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
var card_box: VBoxContainer
var album_grid: GridContainer
var recover_button: Button
var abandon_button: Button
var advanced: Control
var player_settings_panel: Control
var _home_title: Label
var _practice_button: Button
var _trial_card: Button
var _showcase: Control
var _home_margin: MarginContainer
var _home_body: HBoxContainer
var _preview_panel: PanelContainer
var _home_pages := {}
var _page_scrolls := {}
var _nav_buttons := {}
var _weapon_grid: GridContainer
var _monster_grid: GridContainer
var _home_action_row: BoxContainer
var _hunt_summary: Label
var _safe_poll := 0.0
var _home_safe := Rect2()
var _home_page := "loadout"
const HomeLayout := preload("res://client/ui/home_layout.gd")
const SafeArea := preload("res://client/ui/safe_area.gd")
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
	_build_diorama()
	var bg := ColorRect.new()
	bg.color = Color(ThemeKit.BG, 0.18) # (a whisper of a veil; the world should feel present behind the menu)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_home()
	_build_advanced()
	player_settings_panel=preload("res://client/ui/player_settings.gd").new()
	player_settings_panel.show_developer_tools=true
	player_settings_panel.z_index=100
	add_child(player_settings_panel)
	player_settings_panel.developer_requested.connect(func() -> void: advanced.visible=true)
	if not loaded.ok: status.text = "Your save could not be read (" + loaded.reason + "). Your files are kept safe."
	refresh()
	_apply_home_bounds(SafeArea.current(get_viewport()))
	get_viewport().size_changed.connect(_refresh_home_bounds)
	if profile.is_empty():recover_button.grab_focus()
	elif focus_upgrades:
		select_home_page("forge")
		var target: Button=weapon_row.button if not weapon_row.button.disabled else armor_row.button
		if target.disabled:target=hunt_button
		target.grab_focus.call_deferred()
		status.text="Turn your hunt materials into stronger gear."
	else:hunt_button.grab_focus()
	if start_page!="" and not profile.is_empty() and not focus_upgrades:select_home_page(start_page)


## Static backdrop and isolated hunter preview replace the continuously rendered forest background.
func _build_diorama() -> void:
	add_child(preload("res://client/ui/home_backdrop.gd").new())

func _process(delta: float) -> void:
	_safe_poll-=delta
	if _safe_poll<=0:
		_safe_poll=.5
		_refresh_home_bounds()

func _refresh_home_bounds() -> void:
	var bounds := SafeArea.current(get_viewport())
	if bounds!=_home_safe:_apply_home_bounds(bounds)

func _apply_home_bounds(bounds: Rect2) -> void:
	if not is_instance_valid(_home_margin):return
	var layout := HomeLayout.calculate(bounds.size)
	if layout.is_empty():return
	_home_safe=bounds
	rank_label.visible=bounds.size.x>=700
	_home_title.add_theme_font_size_override("font_size",28 if bounds.size.x<900 else 40)
	SafeArea.apply(_home_margin,bounds,get_viewport_rect().size)
	for side in ["left","top","right","bottom"]:_home_margin.add_theme_constant_override("margin_"+side,int(layout.padding))
	_home_body.add_theme_constant_override("separation",int(layout.gap))
	_preview_panel.custom_minimum_size.x=float(layout.preview_width)
	_preview_panel.visible=bool(layout.show_preview)
	_showcase.set_active(bool(layout.show_preview))
	_weapon_grid.columns=int(layout.weapon_columns)
	_monster_grid.columns=int(layout.monster_columns)
	_home_action_row.vertical=bool(layout.compact_footer)
	if is_instance_valid(player_settings_panel):SafeArea.apply(player_settings_panel,bounds,get_viewport_rect().size)
	if is_instance_valid(advanced):SafeArea.apply(advanced,bounds,get_viewport_rect().size)

func _home_page_container(parent: Control,id: String) -> VBoxContainer:
	var scroll := ScrollContainer.new();scroll.name=id.capitalize()+"Page"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.follow_focus=true
	parent.add_child(scroll)
	var page := VBoxContainer.new();page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",12);scroll.add_child(page)
	_home_pages[id]=page;_page_scrolls[id]=scroll
	return page

func select_home_page(id: String) -> void:
	if not _home_pages.has(id):return
	_home_page=id
	for key in _page_scrolls:
		_page_scrolls[key].visible=key==id
		_nav_buttons[key].set_pressed_no_signal(key==id)

func _build_home() -> void:
	_home_margin=MarginContainer.new();_home_margin.name="HomeSafeBounds"
	_home_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(_home_margin)
	var page := VBoxContainer.new();page.add_theme_constant_override("separation",12);_home_margin.add_child(page)
	var top := HBoxContainer.new();page.add_child(top)
	_home_title=Label.new();_home_title.text="AETHERHUNT";_styled(_home_title,"Title");top.add_child(_home_title)
	var spacer := Control.new();spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(spacer)
	rank_label=Label.new();_styled(rank_label,"Muted");rank_label.size_flags_vertical=Control.SIZE_SHRINK_CENTER;top.add_child(rank_label)
	var settings := button(top,"Settings",func() -> void:player_settings_panel.open_panel());settings.custom_minimum_size=Vector2(120,50)
	if host!=null:
		var town := button(top,"Town",func() -> void:closed.emit());town.name="TownButton";town.custom_minimum_size=Vector2(120,50)
	var navigation := HBoxContainer.new();navigation.add_theme_constant_override("separation",10);page.add_child(navigation)
	for id in ["loadout","target","forge","quests"]:
		var tab := button(navigation,id.capitalize(),select_home_page.bind(id));tab.toggle_mode=true;tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_styled(tab,"CardButton");_nav_buttons[id]=tab
	_home_body=HBoxContainer.new();_home_body.size_flags_vertical=Control.SIZE_EXPAND_FILL;page.add_child(_home_body)
	_preview_panel=PanelContainer.new();_preview_panel.custom_minimum_size.x=300;_home_body.add_child(_preview_panel)
	_showcase=preload("res://client/ui/hunter_showcase.gd").new();_preview_panel.add_child(_showcase)
	var content := PanelContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_home_body.add_child(content)
	var host := Control.new();host.size_flags_vertical=Control.SIZE_EXPAND_FILL;content.add_child(host)
	var loadout := _home_page_container(host,"loadout");_heading(loadout,"Choose your weapon")
	_weapon_grid=GridContainer.new();_weapon_grid.columns=2;_weapon_grid.add_theme_constant_override("separation",12);loadout.add_child(_weapon_grid)
	for id in WEAPONS:
		weapon_cards[id]=_card(_weapon_grid,Registry.weapon(id).name,WEAPON_BLURB[id],func() -> void:_choose_weapon(id),{"sword_and_shield":"hunter","aether_staff":"staff","marksman":"marksman","crusher":"crusher"}[id])
		weapon_cards[id].custom_minimum_size.y=104
	_growth_label=label(loadout,"",17)
	var jobs:=HBoxContainer.new();jobs.add_theme_constant_override("separation",10);loadout.add_child(jobs)
	for index in 2:
		var option:=button(jobs,"",func()->void:
			var entry:Dictionary=Growth.JOBS[weapon_id][index]
			mutate("specialize",{weapon=weapon_id,id=String(entry.id)}))
		option.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		option.custom_minimum_size.y=62
		option.add_theme_font_size_override("font_size",16)
		specialization_buttons.append(option)
	var target := _home_page_container(host,"target");target.add_theme_constant_override("separation",8);_heading(target,"Choose your target")
	_monster_grid=GridContainer.new();_monster_grid.columns=3;_monster_grid.add_theme_constant_override("separation",12);target.add_child(_monster_grid)
	for id in MONSTERS:monster_cards[id]=_card(_monster_grid,Registry.monster(id).name,MONSTER_BLURB[id],func() -> void:_choose_monster(id),id)
	_heading(target,"Difficulty")
	var tiers := HBoxContainer.new();tiers.add_theme_constant_override("separation",10);target.add_child(tiers)
	tier_cards={"":_card(tiers,"Standard","The regular hunt",func() -> void:_choose_tier("")),"alpha":_card(tiers,"Alpha","Fiercer / 1 win",func() -> void:_choose_tier("alpha")),"elder":_card(tiers,"Elder","Brutal / 5 wins",func() -> void:_choose_tier("elder"))}
	for card in tier_cards.values():card.custom_minimum_size.y=56;card.add_theme_font_size_override("font_size",16)
	var upgrades := _home_page_container(host,"forge")
	var head := HBoxContainer.new();upgrades.add_child(head);_heading(head,"Forge")
	var hs := Control.new();hs.size_flags_horizontal=Control.SIZE_EXPAND_FILL;head.add_child(hs)
	stats_label=Label.new();_styled(stats_label,"Muted");head.add_child(stats_label)
	weapon_row=_upgrade_row(upgrades,"Weapon",func() -> void:upgrade("weapon"))
	armor_row=_upgrade_row(upgrades,"Armor",func() -> void:upgrade("armor"))
	_heading(upgrades,"Materials")
	bag=HFlowContainer.new();bag.add_theme_constant_override("h_separation",8);bag.add_theme_constant_override("v_separation",8);upgrades.add_child(bag)
	_heading(upgrades,"Cards")
	card_box=VBoxContainer.new();card_box.name="CardSlots";card_box.add_theme_constant_override("separation",6);upgrades.add_child(card_box)
	_heading(upgrades,"Card album")
	album_grid=GridContainer.new();album_grid.name="CardAlbum";album_grid.columns=3
	album_grid.add_theme_constant_override("h_separation",10);album_grid.add_theme_constant_override("v_separation",10);upgrades.add_child(album_grid)
	var quests := _home_page_container(host,"quests");_heading(quests,"Today's Trial")
	var trial: Dictionary=Trials.MODIFIERS[_trial_of_today]
	_trial_card=button(quests,"%s\n%s / %s" % [trial.name,trial.text,trial.loot_text],func() -> void:start_hunt(false))
	_trial_card.add_theme_font_size_override("font_size",20);_trial_card.custom_minimum_size.y=84;_trial_card.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_styled(_trial_card,"PrimaryButton")
	_heading(quests,"Daily quests")
	for entry in Quests.progress(profile.get("quests",{})):
		var row := HBoxContainer.new();row.add_theme_constant_override("separation",12);quests.add_child(row)
		var text := label(row,entry.text,17);text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var have := label(row,"",17);have.custom_minimum_size.x=56
		var claim := button(row,"Claim",_claim_quest.bind(entry.id));claim.custom_minimum_size=Vector2(110,48)
		quest_rows[entry.id]={text=text,have=have,button=claim}
	_heading(quests,"How to hunt")
	label(quests,"Hold ATTACK to keep hitting. Drag a skill to aim.\nDodge orange warnings and break parts for loot.\nCollect materials, upgrade your gear, hunt again.",17)
	_hunt_summary=Label.new();_hunt_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_hunt_summary.add_theme_font_size_override("font_size",17);page.add_child(_hunt_summary)
	_home_action_row=BoxContainer.new();_home_action_row.add_theme_constant_override("separation",12);page.add_child(_home_action_row)
	recover_button=button(_home_action_row,"Recover backup",recover)
	abandon_button=button(_home_action_row,"Close unfinished hunt",abandon)
	_practice_button=button(_home_action_row,"Practice",func() -> void:start_hunt(true,"clearing"));_practice_button.custom_minimum_size=Vector2(140,64);_practice_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hunt_button=button(_home_action_row,"HUNT",start_hunt);_styled(hunt_button,"PrimaryButton");hunt_button.custom_minimum_size=Vector2(220,64);hunt_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_explore_button=button(_home_action_row,"Explore fields",start_fields);_explore_button.name="ExploreFieldsButton";_explore_button.custom_minimum_size=Vector2(200,64);_explore_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.add_theme_font_size_override("font_size",16);status.add_theme_color_override("font_color",ThemeKit.GOLD);page.add_child(status)
	select_home_page("loadout")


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
		b.add_theme_constant_override("icon_max_width", 84)
		b.add_theme_font_size_override("font_size", 17)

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
	cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(cost)
	# (where the missing materials come from: which monster, and which hunts guarantee rares)
	var where := Label.new()
	where.name = title + "Hint"
	where.add_theme_font_size_override("font_size", 15)
	where.add_theme_color_override("font_color", ThemeKit.GOLD)
	where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(where)
	return {title = title, name = name, gain = gain, button = go, bar = bar, cost = cost, hint = where}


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
	hunt_button.disabled=profile.is_empty();_practice_button.disabled=profile.is_empty();_trial_card.disabled=profile.is_empty()
	_explore_button.disabled=profile.is_empty()
	for option in specialization_buttons:option.disabled=true
	if profile.is_empty():
		_hunt_summary.text="Save unavailable / Recover your backup to continue"
		stats_label.text="Save unavailable"
		_showcase.present(weapon_id,Registry.weapon(weapon_id),"Character preview")
		for row in [weapon_row,armor_row]:
			row.button.disabled=true;row.name.text=String(row.title)+" / save unavailable"
		for card in monster_cards.values():card.disabled=true
		for card in tier_cards.values():card.disabled=true
		for row in quest_rows.values():row.button.disabled=true
		return
	var kit := Rules.resolve(profile, weapon_id)
	var growth:=Growth.progress(int(profile.adventure.xp))
	_growth_label.text="Adventurer Lv%d / EXP %d of %d / Specialize at Lv2" % [growth.level,growth.have,growth.need]
	for i in specialization_buttons.size():
		var entry:Dictionary=Growth.JOBS[weapon_id][i]
		var selected:bool=profile.adventure.jobs.get(weapon_id,"")==entry.id
		specialization_buttons[i].text=("Selected: " if selected else "")+String(entry.name)+"\n"+String(entry.text)
		specialization_buttons[i].disabled=int(growth.level)<2 or profile.active!="" or selected
	_showcase.present(weapon_id,kit,String(WEAPON_BLURB[weapon_id]))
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
	if tier_id != "" and profile.wins < int(Registry.TIER_GATES.get(tier_id, 0)):
		tier_id = "" # (a save rolled back below the unlock: fall back to the standard hunt)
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
	_hunt_summary.text="%s / %s / %s" % [Registry.weapon(weapon_id).name,Registry.monster(species_id).name,"Standard" if tier_id=="" else tier_id.capitalize()]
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
	_fill_cards()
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


## Each equipped piece's card socket: the card it holds, or one Socket button per owned card that fits.
func _fill_cards() -> void:
	for c in card_box.get_children():
		card_box.remove_child(c);c.queue_free()
	var slots := Plan.card_slots(profile)
	for entry in slots:
		var line := HBoxContainer.new();line.add_theme_constant_override("separation",10);card_box.add_child(line)
		var held: String = entry.card
		var text := label(line,"%s: %s" % [String(entry.slot).capitalize(),"%s (%s)" % [Content.CARDS[held].name,Content.CARDS[held].text] if held != "" else "empty socket"],17)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for card in entry.fits:
			var go := button(line,"Socket "+String(Content.CARDS[card].name),func() -> void:mutate("socket",{"item":entry.item,"card":card}))
			go.name = "Socket_%s_%s" % [entry.slot,card]
			go.custom_minimum_size = Vector2(200,52)
	var offered := {}
	for entry in slots:
		for card in entry.fits: offered[card] = true
	for card in Content.CARDS:
		if int(profile.inventory.get(card, 0)) > 0 and not offered.has(card):
			var where := " or ".join(Content.CARDS[card].slots.map(func(s): return String(s)))
			var idle := label(card_box,"%s ×%d (%s): equip a %s with an empty socket" % [Content.CARDS[card].name,int(profile.inventory[card]),Content.CARDS[card].text,where],16);_styled(idle,"Muted")
	if slots.is_empty():
		var none := label(card_box,"Equip forged gear to socket cards.",16);_styled(none,"Muted")
	label(card_box,"Monster cards: 4% from field defeats, 10% from boss wins. A socketed card stays with its item through upgrades.",15)
	_fill_album()


## Every card: found ones show their effect, slots and copies; unknown ones show only where they drop.
func _fill_album() -> void:
	for c in album_grid.get_children():
		album_grid.remove_child(c);c.queue_free()
	var found := 0
	var album := Plan.card_album(profile)
	for entry in album:
		var tile := PanelContainer.new();tile.name="Album_"+String(entry.id)
		tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL;tile.custom_minimum_size=Vector2(0,96)
		tile.add_theme_stylebox_override("panel",ThemeKit.box(Color("2b3d36") if entry.found else Color("1c2724"),10,Color("f2d16b") if entry.found else Color.TRANSPARENT,2 if entry.found else 0,10))
		var box := VBoxContainer.new();tile.add_child(box)
		var title := label(box,String(entry.name) if entry.found else "???",17)
		if entry.found:
			found += 1
			title.add_theme_color_override("font_color",Color("f2d16b"))
			label(box,"%s · %s" % [entry.text," / ".join(entry.slots.map(func(s):return String(s).capitalize()))],14)
			label(box,"Owned %d · Socketed %d" % [entry.owned,entry.socketed],14)
		else:
			var hint := label(box,"From "+String(entry.where),14);_styled(hint,"Muted")
		for l in box.get_children():(l as Label).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		album_grid.add_child(tile)
	album_grid.tooltip_text="%d of %d cards found" % [found,album.size()]


func _fill_row(row: Dictionary, step: Dictionary, level: int, top: int) -> void:
	row.name.text = "%s   Lv %d / %d" % [row.title, level + 1, top + 1]
	if step.is_empty():
		row.gain.text = "Fully upgraded"
		row.cost.text = ""
		row.hint.text = ""
		row.bar.value = 1.0
		row.button.disabled = true
		row.button.text = "MAX"
		return
	row.gain.text = "Next: " + step.gain
	row.cost.text = Plan.cost_text(profile, step.cost)
	row.bar.value = Plan.progress(profile, step.cost)
	var ready := Plan.can_pay(profile, step.cost)
	row.hint.text = "" if ready else Plan.hint(profile, step.cost)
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
		hunt_button.grab_focus()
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
	# (opened over the town: the hunt replaces the whole town, this screen with it)
	var replaced: Node = host if is_instance_valid(host) else self
	replaced.get_parent().add_child(hunt_scene)
	replaced.queue_free()

func start_fields()->void:
	if profile.is_empty() or profile.active!="":
		status.text="Close the unfinished adventure before entering the fields. Saved materials are kept."
		return
	var replaced:Node=host if is_instance_valid(host) else self
	if replaced.is_queued_for_deletion():return
	var field:Node=load("res://client/field/field_scene.tscn").instantiate()
	field.weapon_id=weapon_id;field.progress_path=profile_path
	var parent:=replaced.get_parent()
	Controls.release_all();replaced.queue_free();parent.add_child.call_deferred(field)
