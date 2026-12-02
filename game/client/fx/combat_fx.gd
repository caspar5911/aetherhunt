extends Node3D
## Hit feedback, all visual (the simulation never waits for it): damage numbers, sparks, part-break bursts and banners,
## "Perfect!" on perfect dodges and guards, hit-stop on the hunter's swing and the monster's pose, camera shake
## (adjustable, 0 turns it off) and a red edge flash when the hunter is hit. Pooled lightly: every effect frees itself.

@export var shake_strength := 1.0 # (a setting: 0 = no shake)

var camera: Camera3D
var hunter: Node3D
var monster_view: Node3D
var flash_rect: ColorRect
var _shake := 0.0


func on_sim_event(e: Dictionary) -> void:
	match e.type:
		&"part_hit":
			var at := Vector3(e.at.x, 1.6, e.at.y)
			_number(at, int(round(e.damage)), Color(1.0, 0.85, 0.3) if e.weak else Color.WHITE, e.weak)
			_sparks(at, Color(1.0, 0.9, 0.55), 6 if not e.weak else 10)
			hunter.hit_stop(45)
			monster_view.hit_stop(60)
			_add_shake(0.05)
		&"part_broken":
			var at := Vector3(e.at.x, 1.8, e.at.y)
			_sparks(at, Color(1.0, 0.95, 0.8), 22)
			_banner(at + Vector3(0, 1.2, 0), {&"tusks": "Tusks broken!", &"mane": "Mane broken!"}.get(e.part, "Part broken!"), Color(1.0, 0.8, 0.3))
			hunter.hit_stop(90)
			monster_view.hit_stop(120)
			_add_shake(0.25)
		&"noticed":
			_banner(monster_view.global_position + Vector3(0, 4.4, 0), "It noticed you!", Color(1.0, 0.7, 0.4))
			_add_shake(0.3)
		&"fleeing":
			_banner(monster_view.global_position + Vector3(0, 4.4, 0), "It's fleeing to its nest!", Color(1.0, 0.9, 0.5))
		&"resting":
			_banner(monster_view.global_position + Vector3(0, 4.0, 0), "Asleep in its nest: strike!", Color(0.7, 0.85, 1.0))
		&"woke":
			_banner(monster_view.global_position + Vector3(0, 4.0, 0), "It woke up!", Color(1.0, 0.7, 0.4))
		&"lost_interest":
			_banner(monster_view.global_position + Vector3(0, 4.0, 0), "It lost interest", Color(0.85, 0.85, 0.85))
		&"staggered":
			_banner(monster_view.global_position + Vector3(0, 4.0, 0), "Staggered!", Color(0.6, 0.9, 1.0))
		&"enraged":
			_banner(monster_view.global_position + Vector3(0, 4.2, 0), "Enraged!", Color(1.0, 0.35, 0.25))
			_add_shake(0.2)
		&"exhausted":
			_banner(monster_view.global_position + Vector3(0, 4.0, 0), "Exhausted: attack!", Color(0.7, 1.0, 0.6))
		&"interrupted":
			_banner(monster_view.global_position + Vector3(0, 4.0, 0), "Interrupted!", Color(0.6, 0.9, 1.0))
		&"perfect_dodge", &"perfect_guard":
			_banner(hunter.global_position + Vector3(0, 2.6, 0), "Perfect!", Color(1.0, 0.95, 0.6))
			if e.type == &"perfect_guard":
				_sparks(hunter.global_position + Vector3(0, 1.2, 0) - hunter.global_transform.basis.z * 0.6, Color(0.8, 0.95, 1.0), 12)
				monster_view.hit_stop(90)
		&"hit":
			_add_shake(0.35)
			_edge_flash(Color(1.0, 0.1, 0.05, 0.35))
		&"guarded":
			_add_shake(0.12)
			_sparks(hunter.global_position + Vector3(0, 1.2, 0) - hunter.global_transform.basis.z * 0.6, Color(0.85, 0.9, 1.0), 7)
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
				hunter.hit_stop(120)
				monster_view.hit_stop(160)
		&"shield_absorbed":
			_sparks(hunter.global_position + Vector3(0, 1.2, 0), Color(0.6, 0.85, 1.0), 10)
		&"attack_active":
			if e.attack == &"stomp":
				_add_shake(0.3)


func _process(delta: float) -> void:
	if camera and _shake > 0.0 and shake_strength > 0.0:
		var s := _shake * shake_strength
		camera.h_offset = randf_range(-s, s) * 0.5
		camera.v_offset = randf_range(-s, s) * 0.5
		_shake = maxf(0.0, _shake - delta * 2.5)
	elif camera:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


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
	_shake = minf(0.6, _shake + amount)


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
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, ^"global_position:y", at.y + 1.2, 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, ^"modulate:a", 0.0, 0.6).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)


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


func _edge_flash(c: Color) -> void:
	if flash_rect == null:
		return
	flash_rect.color = c
	var tw := flash_rect.create_tween()
	tw.tween_property(flash_rect, ^"color:a", 0.0, 0.3)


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
