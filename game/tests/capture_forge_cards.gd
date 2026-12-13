extends SceneTree
## Rendered capture of the Forge page with monster cards (one socketed, one ready to socket). Review only: the
## profile lives in a temporary file. Usage: godot --path game --rendering-driver opengl3 -s res://tests/capture_forge_cards.gd
const Rules := preload("res://simulation/progression_rules.gd")

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var p := Rules.fresh("capture-cards")
	p.inventory = {"bogfrog_common": 20, "bogfrog_part": 10, "bogfrog_rare": 4, "bristleback_common": 20, "bristleback_part": 10, "bristleback_rare": 4, "bogfrog_card": 1, "sporeling_card": 1}
	for step in [["w","craft",{"recipe":"bristleback_sword_and_shield","source":""}],["h","craft",{"recipe":"bogfrog_helm","source":""}],
			["ew","equip",{"slot":"weapon","item":"capture-cards:w"}],["eh","equip",{"slot":"helm","item":"capture-cards:h"}],
			["s","socket",{"item":"capture-cards:h","card":"bogfrog_card"}]]:
		p = Rules.apply(p, step[0], step[1], step[2]).profile
	var path := OS.get_user_data_dir().path_join("capture-forge-cards-%d.json" % Time.get_ticks_usec())
	preload("res://network/local_progression_store.gd").new(path).save_profile(p)
	var menu: Node = load("res://client/launcher.tscn").instantiate()
	menu.profile_path = path
	menu.focus_upgrades = true
	root.add_child(menu)
	for i in 6:
		await process_frame
	var cards: Control = menu.card_box
	var scroll := cards.get_parent()
	while scroll != null and not scroll is ScrollContainer: scroll = scroll.get_parent()
	if scroll != null: (scroll as ScrollContainer).ensure_control_visible(cards)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := ProjectSettings.globalize_path("res://../build/verification/forge-cards.png")
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	root.get_texture().get_image().save_png(out)
	print("Saved ", out)
	if scroll != null: (scroll as ScrollContainer).ensure_control_visible(menu.album_grid)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	out = ProjectSettings.globalize_path("res://../build/verification/forge-album.png")
	root.get_texture().get_image().save_png(out)
	print("Saved ", out)
	DirAccess.remove_absolute(path)
	quit(0)
