extends SceneTree
const Fixture := preload("res://tests/debrief_fixture.gd")
func _initialize() -> void:run.call_deferred()
func frames(n: int=6) -> void:
 for i in n:await process_frame
func shot(label: String) -> void:
 await frames()
 await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/debrief-"+label+".png")
 root.get_texture().get_image().save_png(path)
 print("Saved ",path)
func run() -> void:
 var wide := "--wide" in OS.get_cmdline_user_args()
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1706,720) if wide else Vector2i(1280,720))
 var path := "/tmp/aether-debrief-capture-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
 var hunt: Node=load("res://client/main.tscn").instantiate()
 hunt.progress_path=path;hunt.seed_value=7
 root.add_child(hunt)
 hunt.controller.set_physics_process(false)
 var store: RefCounted=hunt.progression.store
 store.path=path+"/missing/profile.json"
 Fixture.win(hunt)
 hunt._save_retry_at=9223372036854775807
 await shot("pending-wide" if wide else "pending")
 store.path=path
 hunt.progression.retry()
 hunt.loot._process(2.0)
 await create_timer(.5).timeout
 hunt._process(0);hunt.hud._process(0)
 await shot("won-wide" if wide else "won")
 hunt.queue_free();await frames()
 var practice: Node=load("res://client/main.tscn").instantiate()
 practice.training=true;practice.seed_value=7
 root.add_child(practice)
 Fixture.win(practice)
 await shot("practice-wide" if wide else "practice")
 practice.queue_free();await frames()
 for suffix in ["",".bak",".tmp"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
 quit()
