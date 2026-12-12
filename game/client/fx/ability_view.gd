extends Node3D
## Presentation follows the real effect objects/deadlines. It never schedules gameplay.
const Shapes := preload("res://client/monster/bristleback_view.gd")
const Geo := preload("res://simulation/geometry.gd")
var sim: RefCounted
var _nodes := {}

func _process(_delta: float) -> void:
	var seen := {}
	for effect in sim.effects:
		var strike: Dictionary = effect.strike
		var key := "%s:%s:%s" % [strike.hunter,strike.move,effect.end]
		seen[key] = true
		if not _nodes.has(key):
			_nodes[key] = _spawn(strike)
		var mesh: MeshInstance3D = _nodes[key]
		if strike.family == &"projectile":
			if mesh.mesh == null:
				var ball := SphereMesh.new()
				ball.radius = float(strike.definition.radius)
				ball.height = ball.radius * 2
				mesh.mesh = ball
			mesh.position = Vector3(effect.pos.x,1.1,effect.pos.y)
		else:
			mesh.mesh = Shapes._shape_mesh(strike.shape,1.0)
			mesh.position.y = 0.04
	for key in _nodes.keys():
		if not seen.has(key):
			_expire(_nodes[key])
			_nodes.erase(key)


## A hot emissive effect: an HDR core that the environment's glow pass blooms, plus a soft
## transparent shell so it reads at a glance — the way ability flashes read in a polished MOBA.
func _spawn(strike: Dictionary) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if strike.family == &"field":
		# (a burning/frost field: hot rim, cool body)
		mat.albedo_color = Color(1.4,0.75,0.3,0.5)
	else:
		# (a shot: white-hot core colour, >1.0 so the glow pass blooms it)
		mat.albedo_color = Color(2.6,1.6,0.6,0.85)
	mesh.material_override = mat
	if strike.family != &"projectile" and strike.shape.kind == &"circle":
		var ring := ShaderMaterial.new()
		ring.shader = preload("res://client/art/area_effect.gdshader")
		ring.set_shader_parameter("center",strike.shape.centre)
		ring.set_shader_parameter("radius",float(strike.shape.radius))
		ring.set_shader_parameter("tint",Color("7ad4e0") if strike.family==&"field" else Color("f0c67b"))
		mesh.material_override=ring
	mesh.set_meta("family",strike.family)
	if strike.family == &"projectile":
		# (a soft outer shell around the core: one extra pass, still one node)
		var shell := StandardMaterial3D.new()
		shell.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shell.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shell.cull_mode = BaseMaterial3D.CULL_DISABLED
		shell.albedo_color = Color(2.2,1.1,0.35,0.28)
		var outer := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = float(strike.definition.radius) * 1.9
		s.height = s.radius * 2.0
		outer.mesh = s
		outer.material_override = shell
		outer.name = "Shell"
		mesh.add_child(outer)
	add_child(mesh)
	return mesh


## Every effect ends with a quick bright pop, not a silent vanish.
func _expire(node: MeshInstance3D) -> void:
	var expired_root:=node
	if node.material_override is ShaderMaterial:
		var ring := node.material_override as ShaderMaterial
		var fade := create_tween()
		fade.tween_method(func(value: float) -> void: ring.set_shader_parameter("opacity",value),1.0,0.0,0.3)
		fade.tween_callback(node.queue_free)
		return
	var mat := node.material_override as StandardMaterial3D
	if node.get_meta("family") == &"projectile" and node.get_child_count() > 0:
		node = node.get_child(0) # (pop the bright shell where the shot died)
		mat = node.material_override as StandardMaterial3D
	mat.albedo_color = Color(mat.albedo_color.r, mat.albedo_color.g, mat.albedo_color.b, minf(mat.albedo_color.a + 0.35, 1.0))
	var tween := create_tween()
	tween.tween_property(mat,"albedo_color:a",0.0,0.3)
	tween.tween_callback(expired_root.queue_free)

func on_sim_event(event: Dictionary) -> void:
	if event.type != &"strike" or event.get("family") != &"pierce":
		return
	var mesh := MeshInstance3D.new()
	mesh.mesh = Shapes._shape_mesh(event.shape,1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.4,2.0,2.8,0.9) # (HDR: the glow pass blooms the pierce flash)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	add_child(mesh)
	var tween := create_tween()
	tween.tween_property(mat,"albedo_color:a",0.0,0.25)
	tween.tween_callback(mesh.queue_free)
