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
			var mesh := MeshInstance3D.new()
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.albedo_color = Color(0.25,0.8,1.0,0.45) if strike.family == &"field" else Color(1.0,0.65,0.2,0.7)
			mesh.material_override = mat
			if strike.family != &"projectile" and strike.shape.kind == &"circle":
				var ring := ShaderMaterial.new()
				ring.shader = preload("res://client/art/area_effect.gdshader")
				ring.set_shader_parameter("center", strike.shape.centre)
				ring.set_shader_parameter("radius", float(strike.shape.radius))
				ring.set_shader_parameter("tint", Color("7ad4e0") if strike.family == &"field" else Color("f0c67b"))
				mesh.material_override = ring
			mesh.set_meta("family",strike.family)
			add_child(mesh)
			_nodes[key] = mesh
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
			if _nodes[key].get_meta("family") == &"delayed":
				var flash := _nodes[key] as MeshInstance3D
				_nodes.erase(key)
				var tween := create_tween()
				if flash.material_override is ShaderMaterial:
					var ring := flash.material_override as ShaderMaterial
					ring.set_shader_parameter("tint", Color("b9f2f1"))
					tween.tween_method(func(value: float) -> void: ring.set_shader_parameter("opacity",value),1.0,0.0,0.45)
				else:
					var mat := flash.material_override as StandardMaterial3D
					mat.albedo_color = Color(0.8,0.9,1.0,0.95)
					tween.tween_property(mat,"albedo_color:a",0.0,0.45)
				tween.tween_callback(flash.queue_free)
				continue
			_nodes[key].queue_free()
			_nodes.erase(key)

func on_sim_event(event: Dictionary) -> void:
	if event.type != &"strike" or event.get("family") != &"pierce":
		return
	var mesh := MeshInstance3D.new()
	mesh.mesh = Shapes._shape_mesh(event.shape,1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5,0.85,1.0,0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	add_child(mesh)
	var tween := create_tween()
	tween.tween_property(mat,"albedo_color:a",0.0,0.25)
	tween.tween_callback(mesh.queue_free)
