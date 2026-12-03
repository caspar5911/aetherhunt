extends SceneTree
func _initialize() -> void:run.call_deferred()
func shot(label: String) -> void:
 for i in range(3):await process_frame
 await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/craft-forest-"+label+".png")
 root.get_texture().get_image().save_png(path)
 print("Saved ",path)
func run() -> void:
 preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
 var main: Node3D=load("res://client/main.tscn").instantiate()
 main.world_id="emerald_forest"
 main.seed_value=7
 main.training=true
 root.add_child(main)
 main.controller.set_physics_process(false)
 main.hunter.set_physics_process(false)
 main.set_process(false)
 var sim: RefCounted=main.controller.sim.monster
 sim.aware=true
 sim.facing=Vector2(-.2,1).normalized()
 main.hunter.global_position=Vector3(sim.pos.x-3,.2,sim.pos.y+5)
 main.monster_view.sync(100,1.0)
 main.camera._place(1.0)
 await shot("idle")
 sim.state=&"windup"
 sim.attack=&"stomp"
 sim.attack_data=sim.data.attacks.stomp
 sim.state_until=148
 main.monster_view.on_sim_event({type=&"telegraph",ticks=48,attack=&"stomp"},100)
 main.monster_view.sync(132,.016)
 await shot("stomp-tell")
 sim.state=&"active"
 sim.state_until=157
 main.monster_view.on_sim_event({type=&"attack_active"},148)
 main.monster_view.sync(148,.016)
 await shot("stomp-contact")
 sim.state=&"idle"
 main.monster_view.on_sim_event({type=&"part_broken",part=&"tusks"},160)
 main.monster_view.on_sim_event({type=&"part_broken",part=&"mane"},160)
 main.monster_view.sync(160,.016)
 await shot("broken")
 main.queue_free()
 await process_frame
 quit()
