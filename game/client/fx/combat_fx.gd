extends Node3D
## Hit feedback, all visual (the simulation never waits for it): damage numbers, sparks, part-break bursts and banners,
## "Perfect!" on perfect dodges and guards, hit-stop on the hunter's swing and the monster's pose, camera shake
## (adjustable, 0 turns it off) and a red edge flash when the hunter is hit. Pooled lightly: every effect frees itself.

@export var shake_strength := 1.0 # (a setting: 0 = no shake)

var camera: Camera3D
var hunter: Node3D
var monster_view: Node3D
var flash_rect: ColorRect
var sound: Node # (client/fx/sound.gd, set by the hunt scene: play(name) fires one of the bank's sounds)
const ShakeEnvelope := preload("res://client/fx/shake_envelope.gd")
var _shake_state := ShakeEnvelope.new()
var reduce_flashes := false
var _flash_tween: Tween


func _sfx(name: String) -> void:
	if sound != null:
		sound.play(name)


func on_sim_event(e: Dictionary) -> void:
	match e.type:
		&"part_hit":
			var at := Vector3(e.at.x, 1.6, e.at.y)
			_number(at, int(round(e.damage)), Color(1.0, 0.85, 0.3) if e.weak else Color.WHITE, e.weak)
			_sparks(at, Color(1.0, 0.9, 0.55), 6 if not e.weak else 10)
			hunter.hit_stop(45)
			monster_view.hit_stop(60)
			_add_shake(0.05)
			_sfx("hit")
		&"part_broken":
			var at := Vector3(e.at.x, 1.8, e.at.y)
			_sparks(at, Color(1.0, 0.95, 0.8), 22)
			var names := {&"tusks": "Tusks broken!", &"mane": "Mane broken!", &"horns": "Horns broken!",
				&"eyes": "Eyes popped!", &"wings": "Wing torn!", &"cap": "Cap split!", &"frills": "Frills wilted!"}
			_banner(at + Vector3(0, 1.2, 0), names.get(e.part, "%s broken!" % String(e.part).capitalize()), Color(1.0, 0.8, 0.3))
			hunter.hit_stop(100)
			monster_view.hit_stop(110)
			_add_shake(0.25)
			_sfx("break")
		&"noticed":
			_banner(_overhead(4.4), "It noticed you!", Color(1.0, 0.7, 0.4))
			_add_shake(0.3)
			_sfx("roar")
		&"fleeing":
			_banner(_overhead(4.4), "It's fleeing to its nest!", Color(1.0, 0.9, 0.5))
		&"resting":
			_banner(_overhead(4.0), "Asleep in its nest: strike!", Color(0.7, 0.85, 1.0))
		&"woke":
			_banner(_overhead(4.0), "It woke up!", Color(1.0, 0.7, 0.4))
		&"lost_interest":
			_banner(_overhead(4.0), "It lost interest", Color(0.85, 0.85, 0.85))
		&"staggered":
			_banner(_overhead(4.0), "Staggered!", Color(0.6, 0.9, 1.0))
		&"last_stand":
			_banner(_overhead(4.6), "LAST STAND!", Color(1.0, 0.3, 0.2))
			_add_shake(0.35)
			if sound != null:
				sound.play("roar", 0.0)
		&"enraged":
			_banner(_overhead(4.2), "Enraged!", Color(1.0, 0.35, 0.25))
			_add_shake(0.2)
		&"exhausted":
			_banner(_overhead(4.0), "Exhausted: attack!", Color(0.7, 1.0, 0.6))
		&"interrupted":
			_banner(_overhead(4.0), "Interrupted!", Color(0.6, 0.9, 1.0))
		&"perfect_dodge", &"perfect_guard":
			_banner(hunter.global_position + Vector3(0, 2.6, 0), "Perfect!", Color(1.0, 0.95, 0.6))
			_sfx("perfect")
			if e.type == &"perfect_guard":
				_sparks(hunter.global_position + Vector3(0, 1.2, 0) - hunter.global_transform.basis.z * 0.6, Color(0.8, 0.95, 1.0), 12)
				monster_view.hit_stop(90)
		&"hit":
			_add_shake(0.35)
			_edge_flash(Color(1.0, 0.1, 0.05, 0.35))
			_sfx("hurt")
		&"guarded":
			_add_shake(0.12)
			_number(hunter.global_position + Vector3(0, 1.4, 0), int(round(e.damage)), Color(0.78, 0.8, 0.85), false) # (a small grey number: blocked)
			_sparks(hunter.global_position + Vector3(0, 1.2, 0) - hunter.global_transform.basis.z * 0.6, Color(0.85, 0.9, 1.0), 7)
			_sfx("guard")
		&"strike":
			if e.move in [&"chain", &"cleave"]:
				_slash(hunter.global_position + Vector3(0, 1.0, 0), hunter.rotation.y)
			if e.move == &"bulwark_slam":
				var c: Vector2 = e.shape.centre
				var at := Vector3(c.x, 0.3, c.y)
				_shockwave(at, float(e.shape.radius))
				_sparks(at + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.45), 26)
				_banner(at + Vector3(0, 3.0, 0), "Bulwark Slam!", Color(1.0, 0.82, 0.35))
				_add_shake(0.6)
				hunter.hit_stop(110)
				monster_view.hit_stop(130)
				_sfx("ult")
			elif e.move == &"quake_slam":
				# (the Crusher's Quake Slam: the ground breaks — ring, dust, and the screen shakes)
				var c: Vector2 = e.shape.centre
				var at := Vector3(c.x, 0.25, c.y)
				_shockwave(at, float(e.shape.radius))
				_dust(at, float(e.shape.radius))
				_add_shake(0.55)
				hunter.hit_stop(95)
				monster_view.hit_stop(115)
				_sfx("ult")
			elif e.move == &"meteor_drop":
				# (the mark: the meteor falls while the delay ticks — it lands with a blast)
				var c: Vector2 = e.shape.centre
				_meteor(Vector3(c.x, 0.25, c.y), float(e.definition.delay_ticks) / 60.0, float(e.definition.radius))
			elif e.move == &"hammer_vault":
				# (the vault lands: a puff of dust where the hammer hits)
				_dust(Vector3(e.shape.centre.x, 0.2, e.shape.centre.y), 1.8)
				_add_shake(0.3)
			elif e.move == &"chain" and int(e.definition.get("step", 0)) == 2 and e.get("family",&"melee")==&"melee":
				# (Sunder, the chain finisher: enough weight to kick dust)
				_dust(Vector3(e.shape.centre.x, 0.2, e.shape.centre.y), 1.4)
		&"shield_absorbed":
			_sparks(hunter.global_position + Vector3(0, 1.2, 0), Color(0.6, 0.85, 1.0), 10)
		&"attack_active":
			if e.attack == &"stomp":
				_add_shake(0.3)


func _process(delta: float) -> void:
	var offset: Vector2=_shake_state.step(delta,shake_strength)
	if is_instance_valid(camera):
		camera.h_offset=offset.x
		camera.v_offset=offset.y
	if reduce_flashes and is_instance_valid(flash_rect) and flash_rect.color.a>0.0:
		_clear_flash()


func configure_feedback(strength: float, reduced: bool) -> void:
	shake_strength=clampf(strength,0.0,1.0) if is_finite(strength) else 0.0
	reduce_flashes=reduced
	if shake_strength<=0.0:
		_shake_state.reset()
		_clear_camera()
	if reduce_flashes:_clear_flash()


func _clear_camera() -> void:
	if is_instance_valid(camera):
		camera.h_offset=0.0
		camera.v_offset=0.0


func _clear_flash() -> void:
	if _flash_tween!=null and _flash_tween.is_valid():_flash_tween.kill()
	if is_instance_valid(flash_rect):flash_rect.color=Color(0,0,0,0)


func reset_feedback() -> void:
	_shake_state.reset()
	_clear_camera()
	_clear_flash()


func _exit_tree() -> void:
	reset_feedback()


## A gold ring that sweeps out over the slam's area and fades.
func _shockwave(at: Vector3, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 40
	ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.34, 0.86, 0.88, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = m
	add_child(ring)
	ring.global_position = at
	ring.scale = Vector3.ONE * 0.3
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, ^"scale", Vector3(radius, 1.0, radius), 0.35)
	tw.tween_property(m, ^"albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)


func _add_shake(amount: float) -> void:
	if shake_strength>0.0:_shake_state.add_impact(amount*2.0)


func _number(at: Vector3, value: int, colour: Color, big: bool) -> void:
	var l := Label3D.new()
	l.text = str(value)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 64 if big else 48
	l.outline_size = 12
	l.modulate = colour
	l.pixel_size = 0.006
	add_child(l)
	l.global_position = at + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
	l.scale = Vector3.ONE * 0.5 # (a spawn pop: it snaps up to size, so the number is read at a glance)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, ^"scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, ^"global_position:y", at.y + 1.2, 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, ^"modulate:a", 0.0, 0.6).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)


## Where a monster banner goes: above its nameplate when it has one (field monsters are small and their plate sits
## where a big monster's banner would), else the given height over the monster.
func _overhead(height: float) -> Vector3:
	var plate: Node3D = monster_view.get_node_or_null("Nameplate")
	if plate != null and plate.visible:
		return plate.global_position + Vector3(0, 1.1, 0)
	return monster_view.global_position + Vector3(0, height, 0)


func _banner(at: Vector3, text: String, colour: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 72
	l.outline_size = 14
	l.modulate = colour
	l.pixel_size = 0.006
	add_child(l)
	l.global_position = at
	l.scale = Vector3.ONE * 0.6
	var tw := l.create_tween()
	tw.tween_property(l, ^"scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(l, ^"modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


func _sparks(at: Vector3, colour: Color, count: int) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.08, 0.28, 0.08)
	for i in count:
		var s := MeshInstance3D.new()
		s.mesh = mesh
		s.material_override = m
		add_child(s)
		s.global_position = at
		s.rotation = Vector3(randf()*TAU,randf()*TAU,randf()*TAU)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.2, 1.2), randf_range(-1, 1)).normalized() * randf_range(0.8, 1.8)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, ^"global_position", at + dir, 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, ^"scale", Vector3.ONE * 0.1, 0.25)
		tw.chain().tween_callback(s.queue_free)


func _dust(at: Vector3, radius: float) -> void:
	# (ground dust kicked up by a heavy impact: puffs that linger, drift up and fade slowly —
	# heavier than sparks, so the blow reads as weight)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.64, 0.52, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := SphereMesh.new()
	mesh.radius = 0.28
	mesh.height = 0.56
	for i in 10:
		var puff := MeshInstance3D.new()
		puff.mesh = mesh
		puff.material_override = m
		add_child(puff)
		var spread := Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)).normalized() * radius * randf_range(0.15, 0.8)
		puff.global_position = at + spread + Vector3(0, 0.25, 0)
		var grow := randf_range(1.6, 2.6)
		var tw := puff.create_tween().set_parallel()
		tw.tween_property(puff, ^"global_position", puff.global_position + Vector3(spread.x * 0.4, randf_range(0.7, 1.4), spread.z * 0.4), 0.9).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, ^"scale", Vector3.ONE * grow, 0.9).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, ^"albedo_color:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(puff.queue_free)


func _meteor(at: Vector3, delay: float, radius: float) -> void:
	# (Meteor Drop: a burning core falls from the sky for exactly the delay the sim granted,
	# then bursts — embers, dust, ring — so the blast lands when the damage does)
	var core := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.45
	ball.height = 0.9
	core.mesh = ball
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.55, 0.15)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.5, 0.1)
	m.emission_energy_multiplier = 2.4
	core.material_override = m
	add_child(core)
	var tail := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.38
	cone.bottom_radius = 0.05
	cone.height = 2.2
	tail.mesh = cone
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(1.0, 0.65, 0.2, 0.45)
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tail.material_override = tm
	tail.position = Vector3(0, 1.35, 0) # (the trail streams behind, up toward the sky)
	core.add_child(tail)
	core.global_position = at + Vector3(0.8, 9.0, -0.6) # (comes in on a slight angle: falling, not dropped)
	var tw := core.create_tween()
	tw.tween_property(core, ^"global_position", at, delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		core.queue_free()
		_sparks(at + Vector3(0, 0.8, 0), Color(1.0, 0.6, 0.2), 30)
		_dust(at, radius)
		_shockwave(at, radius)
		_add_shake(0.7)
		_sfx("ult"))


func _edge_flash(c: Color, duration: float=0.3) -> void:
	if not is_instance_valid(flash_rect):return
	_clear_flash()
	if reduce_flashes:return
	flash_rect.color=c
	_flash_tween=flash_rect.create_tween()
	_flash_tween.tween_property(flash_rect,^"color:a",0.0,duration)


## Brief original crescent trail. Presentation only; no extra damage or simulation delay.
func _slash(at: Vector3, facing: float) -> void:
	var mesh := ImmediateMesh.new()
	var node := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(.55,.94,.94,.65)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var a := -2.4+float(i)*1.9/16.0
		var b := -2.4+float(i+1)*1.9/16.0
		var outer_a := Vector3(cos(a)*1.8,0,sin(a)*1.8)
		var outer_b := Vector3(cos(b)*1.8,0,sin(b)*1.8)
		var inner_a := outer_a*.78
		var inner_b := outer_b*.78
		for v in [inner_a,outer_a,outer_b,inner_a,outer_b,inner_b]:mesh.surface_add_vertex(v)
	mesh.surface_end()
	node.mesh=mesh
	node.material_override=material
	add_child(node)
	node.global_position=at
	node.rotation.y=facing
	var tween := node.create_tween().set_parallel()
	tween.tween_property(node, ^"rotation:y", facing+.7,.18)
	tween.tween_property(material, ^"albedo_color:a",0.0,.2)
	tween.chain().tween_callback(node.queue_free)
