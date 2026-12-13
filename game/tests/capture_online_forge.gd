extends SceneTree
## Rendered Online Forge with a sample trusted view (review only; no server). Writes build/verification/online-forge.png.
const Rules:=preload("res://simulation/progression_rules.gd")
func _initialize()->void:run.call_deferred()
func run()->void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var p:=Rules.fresh("online-sample")
	p.adventure.xp=700;p.wins=2;p.rank=2
	p.inventory={"bogfrog_common":10,"bogfrog_part":5,"bogfrog_rare":2,"bogfrog_card":1,"gloomling_common":4}
	p=Rules.apply(p,"h","craft",{recipe="bogfrog_helm",source=""}).profile
	p=Rules.apply(p,"e","equip",{slot="helm",item="online-sample:h"}).profile
	var forge:Node=preload("res://client/party/online_forge.gd").new()
	root.add_child(forge)
	for i in 2:await process_frame
	forge.set_process(false) # (no server in a capture: keep the status line as a real save shows it)
	forge.client.view=Rules.view(p);forge.status.text="Saved.";forge.refresh()
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var out:=ProjectSettings.globalize_path("res://../build/verification/online-forge.png")
	root.get_texture().get_image().save_png(out);print("Saved ",out);quit(0)
