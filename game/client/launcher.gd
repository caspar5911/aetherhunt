extends Control
const Registry := preload("res://content/content_registry.gd")
var weapon_id := "sword_and_shield"
var species_id := "bristleback"
var weapon_picker: OptionButton
var monster_picker: OptionButton

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("142624")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = 520
	panel.add_theme_constant_override("separation",18)
	centre.add_child(panel)
	var title := Label.new()
	title.text = "AETHERHUNT"
	title.add_theme_font_size_override("font_size",44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var desc := Label.new()
	desc.text = "Combat preview 0.2.0 · Solo development build\nChoose a weapon and a monster. Hold Attack to keep firing."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(desc)
	weapon_picker = OptionButton.new()
	weapon_picker.custom_minimum_size.y = 64
	for id in ["sword_and_shield","aether_staff"]:
		weapon_picker.add_item(Registry.weapon(id).name)
	weapon_picker.item_selected.connect(func(i): weapon_id = ["sword_and_shield","aether_staff"][i])
	panel.add_child(weapon_picker)
	monster_picker = OptionButton.new()
	monster_picker.custom_minimum_size.y = 64
	for id in ["bristleback","moss_golem"]:
		monster_picker.add_item(Registry.monster(id).name)
	monster_picker.item_selected.connect(func(i): species_id = ["bristleback","moss_golem"][i])
	panel.add_child(monster_picker)
	var play := Button.new()
	play.text = "Start hunt"
	play.custom_minimum_size.y = 72
	play.add_theme_font_size_override("font_size",26)
	play.pressed.connect(start_hunt)
	panel.add_child(play)
	var note := Label.new()
	note.text = "Drag skills to aim · Release over Cancel to cancel\nWASD / arrows · J attack · K / L skills · Space dodge · I ultimate\nProgression, open map and online play are still in development."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(note)
	play.grab_focus()

func start_hunt() -> void:
	var hunt: Node = load("res://client/main.tscn").instantiate()
	hunt.weapon_id = weapon_id
	hunt.species_id = species_id
	Controls.release_all()
	get_parent().add_child(hunt)
	queue_free()
