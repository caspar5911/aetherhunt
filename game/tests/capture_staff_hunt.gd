extends SceneTree
var suffix := ""
var expected_clip := ""
var expected_time := 0.0
var pose_player: AnimationPlayer
var capture_size := Vector2i(1280,720)
func _initialize() -> void:run.call_deferred()
func shot(label: String) -> bool:
 if root.size!=capture_size:root.size=capture_size
 for i in range(3):await process_frame
 await RenderingServer.frame_post_draw
 var path := ProjectSettings.globalize_path("res://../build/verification/staff-hunt-"+label+suffix+".png")
 if expected_clip!="":
  if pose_player.current_animation!=expected_clip or absf(pose_player.current_animation_position-expected_time)>.00001:
   push_error("Hunt pose reset: expected "+expected_clip+" at "+str(expected_time)+" got "+pose_player.current_animation+" at "+str(pose_player.current_animation_position));quit(1);return false
 var screenshot := root.get_texture().get_image()
 if screenshot.get_size()!=capture_size:
  push_error("capture resized: expected "+str(capture_size)+" got "+str(screenshot.get_size()));quit(1);return false
 if screenshot.save_png(path)!=OK:push_error("capture save failed");quit(1);return false
 print("Saved ",path," size=",screenshot.get_size());return true
func run() -> void:
 if "--surfaced" in OS.get_cmdline_user_args():suffix="-surfaces"
 if "--compat" in OS.get_cmdline_user_args():suffix+="-compat"
 var size := Vector2i(1706,720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280,720)
 if size.x>1280:suffix+="-wide"
 capture_size=size
 preload("res://tests/capture_setup.gd").prepare(root,size)
 root.unresizable=true
 var main: Node3D=load("res://client/main.tscn").instantiate()
 main.weapon_id="aether_staff"
 main.world_id="emerald_forest"
 main.seed_value=7
 main.training=true
 root.add_child(main)
 main.controller.set_physics_process(false)
 main.hunter.set_physics_process(false)
 main.hunter.set_process(false)
 main.set_process(false)
 var sim: RefCounted=main.controller.sim.monster
 sim.aware=true
 sim.facing=Vector2(-.2,1).normalized()
 main.hunter.global_position=Vector3(sim.pos.x-3,.2,sim.pos.y+5)
 main.monster_view.sync(100,1.0)
 pose_player=main.hunter._model_player
 pose_player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 expected_clip=main.hunter._model_anims.Aether_Ready;expected_time=0.0
 pose_player.play(expected_clip);pose_player.seek(0,true)
 main.camera._place(1.0)
 if not await shot("idle"):return
 pose_player=main.hunter._model_player
 expected_clip=main.hunter._model_anims.Aether_Bolt;expected_time=.4
 main.hunter._model_player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 main.hunter._model_player.play(main.hunter._model_anims.Aether_Bolt)
 main.hunter._model_player.seek(.4,true)
 if not await shot("bolt-pose"):return
 expected_clip=main.hunter._model_anims.Aether_Ready;expected_time=0.0
 main.hunter._model_player.play(main.hunter._model_anims.Aether_Ready)
 main.hunter._model_player.seek(0,true)
 sim.state=&"windup"
 sim.attack=&"stomp"
 sim.attack_data=sim.data.attacks.stomp
 sim.state_until=148
 main.monster_view.on_sim_event({type=&"telegraph",ticks=48,attack=&"stomp"},100)
 main.monster_view.sync(132,.016)
 if not await shot("stomp-tell"):return
 sim.state=&"active"
 sim.state_until=157
 main.monster_view.on_sim_event({type=&"attack_active"},148)
 main.monster_view.sync(148,.016)
 if not await shot("stomp-contact"):return
 sim.state=&"idle"
 main.monster_view.on_sim_event({type=&"part_broken",part=&"tusks"},160)
 main.monster_view.on_sim_event({type=&"part_broken",part=&"mane"},160)
 main.monster_view.sync(160,.016)
 if not await shot("broken"):return
 main.queue_free()
 await process_frame
 quit()
