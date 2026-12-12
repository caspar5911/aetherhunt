extends SceneTree
func _initialize()->void:run.call_deferred()
func shot(label:String)->void:
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../build/verification/party-"+label+".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var image:=root.get_texture().get_image()
	if image.get_width()!=root.size.x or image.get_height()!=root.size.y:printerr("FAIL capture dimensions");quit(1);return
	if image.save_png(path)!=OK:printerr("FAIL party UI capture");quit(1);return
	print("Party capture ",path)
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var wide:=args.has("--wide")
	var variant:="wide-" if wide else ("cutout-" if args.has("--cutout") else "")
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1600,720) if wide else Vector2i(1280,720))
	var screen:Node=load("res://client/party/party_screen.gd").new();root.add_child(screen)
	for frame in 12:await process_frame
	if args.has("--cutout"):screen.apply_safe_bounds(Rect2(80,24,1140,660))
	await shot(variant+"invite")
	screen.invite_input.text="invalid";screen.join_button.pressed.emit()
	for frame in 3:await process_frame
	await shot(variant+"invalid-invite")
	quit(0)
