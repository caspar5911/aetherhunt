extends Control
const Registry := preload("res://content/content_registry.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")
const LocalStore := preload("res://network/local_progression_store.gd")
const Worlds := preload("res://content/worlds.gd")
var weapon_id := "sword_and_shield"
var species_id := "bristleback"
var world_id := "emerald_forest" # (Start hunt goes to the open forest; the clearing stays for practice)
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

func _ready() -> void:
	if profile_path.is_empty():
		profile_path = OS.get_environment("AETHERHUNT_LOCAL_PROFILE")
		if profile_path.is_empty(): profile_path = "user://development-profile.json"
	store = LocalStore.new(profile_path)
	var loaded: Dictionary = store.load_profile()
	if loaded.ok: profile = loaded.profile
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("142624")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","top","right","bottom"]: margin.add_theme_constant_override("margin_"+side,24)
	add_child(margin)
	var scroll := ScrollContainer.new()
	margin.add_child(scroll)
	var all := VBoxContainer.new()
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_theme_constant_override("separation",10)
	scroll.add_child(all)
	label(all,"AETHERHUNT · Forge & preparation",30)
	label(all,"0.2.1 · Solo development profile · Saved on this device; separate from online progress",18)
	summary = label(all,"",17)
	status = label(all,"",18)
	status.modulate = Color("f9da8b")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",28)
	all.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 490
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 490
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	label(left,"Hunt loadout",24)
	weapon_picker = picker(left)
	for id in ["sword_and_shield","aether_staff"]: weapon_picker.add_item(Registry.weapon(id).name)
	weapon_picker.item_selected.connect(func(i): weapon_id = ["sword_and_shield","aether_staff"][i]; refresh())
	monster_picker = picker(left)
	for id in ["bristleback","moss_golem"]: monster_picker.add_item(Registry.monster(id).name)
	monster_picker.item_selected.connect(func(i): species_id = ["bristleback","moss_golem"][i])
	world_picker = picker(left)
	for id in Worlds.IDS: world_picker.add_item(Worlds.NAMES[id])
	world_picker.select(Worlds.IDS.find(StringName(world_id)))
	world_picker.item_selected.connect(func(i): world_id = String(Worlds.IDS[i]))
	var play := button(left,"Start hunt · earn materials",start_hunt)
	button(left,"Training · no rewards",func(): start_hunt(true))
	essence_picker = picker(left)
	button(left,"Equip selected essence",func():
		var i := picked(essence_picker,essence_ids)
		if i >= 0: mutate("essence",{"id":essence_ids[i]}))
	button(left,"Mastery: toggle Focused skill variant",func(): mutate("variant",{"id":"focused" if profile.get("variant","") == "" else "","weapon":weapon_id}))
	label(left,"Focused unlocks after 3 weapon wins: +50% skill stagger, +0.2s recovery. Moss Golem unlocks after your first victory.",16)
	label(right,"Forge · account-bound equipment",24)
	recipe_picker = picker(right)
	button(right,"Craft / upgrade selected recipe",craft)
	item_picker = picker(right)
	button(right,"Equip selected owned item",equip)
	button(right,"Remove all equipped gear",func():
		for slot in ["weapon","helm","body","boots"]:
			if not mutate("equip",{"slot":slot,"item":""}): break)
	button(right,"Recover backup (only after save error)",recover)
	button(right,"Abandon interrupted hunt (keep parts)",abandon)
	label(right,"First victory guarantees a helm or weapon craft and that species’ essence. Upgrades consume the base item. Rare materials have a five-win pity limit.",16)
	if not loaded.ok: status.text = "Save refused: "+loaded.reason+". Your files have been preserved."
	refresh()
	play.grab_focus()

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

func refresh() -> void:
	if profile.is_empty(): return
	var kit := Rules.resolve(profile,weapon_id)
	var gear := []
	for id in profile.equipped.values(): gear.append(profile.items[id].recipe.replace("_"," ").capitalize())
	summary.text = "HR %d · Wins %d · Weapon mastery %d / 3 · HP %d · Basic damage %.1f · Essence: %s\nMaterials: %s\nEquipped: %s\nLast hunt rewards: %s" % [profile.rank,profile.wins,profile.mastery.get(weapon_id,0),int(kit.hunter_hp),float(kit.chain[0].damage),profile.essence.capitalize() if profile.essence != "" else "none",counts(profile.inventory),", ".join(gear) if not gear.is_empty() else "starter gear",counts(profile.last_rewards)]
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
	if item_ids.is_empty():
		status.text = "Craft an item first."
		return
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

func start_hunt(training: bool = false) -> void:
	if profile.is_empty(): return
	if profile.active != "":
		status.text = "An interrupted hunt remains. Abandon it to keep earned parts and prepare again."
		return
	if not training and species_id == "moss_golem" and profile.wins < 1:
		status.text = "Defeat Bristleback once to unlock Moss Golem; training is always available."
		return
	var hunt_scene: Node = load("res://client/main.tscn").instantiate()
	hunt_scene.weapon_id = weapon_id
	hunt_scene.species_id = species_id
	hunt_scene.world_id = world_id
	hunt_scene.progress_path = profile_path
	hunt_scene.training = training
	Controls.release_all()
	get_parent().add_child(hunt_scene)
	queue_free()
