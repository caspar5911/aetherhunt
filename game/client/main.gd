extends Node3D
## Boot: builds the greybox clearing, the hunter, a stand-in Bristleback, the camera, the touch controls and a small
## debug readout. Everything is built in code for P0 so it can be reviewed as text.

const Clearing := preload("res://client/world/clearing.gd")
const TrainingBoar := preload("res://client/world/training_boar.gd")
const Hunter := preload("res://client/hunter/hunter.gd")
const HuntCamera := preload("res://client/camera/hunt_camera.gd")
const TouchControls := preload("res://client/ui/touch_controls.gd")

var hunter: Hunter
var camera: HuntCamera
var boar: Node3D
var _debug: Label
var _lock_ring: MeshInstance3D


func _ready() -> void:
	add_child(Clearing.new())
	boar = TrainingBoar.new()
	boar.name = "TrainingBoar"
	boar.position = Vector3(0.0, 0.0, -9.0)
	add_child(boar)
	hunter = Hunter.new()
	hunter.name = "Hunter"
	hunter.position = Vector3(0.0, 0.2, 6.0)
	add_child(hunter)
	camera = HuntCamera.new()
	camera.name = "HuntCamera"
	camera.follow = hunter
	add_child(camera)
	camera.make_current()
	camera.lock_changed.connect(_on_lock_changed)
	_lock_ring = _make_lock_ring()
	add_child(_lock_ring)
	var ui := CanvasLayer.new()
	ui.name = "UI"
	add_child(ui)
	var touch := TouchControls.new()
	touch.name = "TouchControls"
	ui.add_child(touch)
	_debug = Label.new()
	_debug.position = Vector2(12, 8)
	_debug.add_theme_font_size_override(&"font_size", 15)
	_debug.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_debug.add_theme_constant_override(&"outline_size", 4)
	ui.add_child(_debug)


func _on_lock_changed(target: Node3D) -> void:
	_lock_ring.visible = target != null


func _process(_delta: float) -> void:
	if is_instance_valid(camera.target):
		_lock_ring.global_position = camera.target.global_position + Vector3(0, 0.05, 0)
	_debug.text = "Aetherhunt P0  |  %d FPS  |  dodges %d/%d  |  %s" % [
		Engine.get_frames_per_second(), hunter.dodges.charges, hunter.dodges.max_charges,
		("locked: " + str(camera.target.get_meta(&"display_name", "target"))) if is_instance_valid(camera.target) else "LOCK to target"]


func _make_lock_ring() -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 3.1
	torus.outer_radius = 3.4
	torus.rings = 32
	ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.85, 0.35)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = m
	ring.visible = false
	return ring
