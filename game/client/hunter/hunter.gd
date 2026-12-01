extends CharacterBody3D
## The hunter: moves with the stick relative to the camera, turns to face where it goes (or the locked target), and
## dodges (two charges, a short invulnerable window). Greybox body for now: a capsule with a sword and a shield.

const DodgeCharges := preload("res://simulation/dodge_charges.gd")
const Steering := preload("res://simulation/steering.gd")

signal dodged

@export var run_speed := 5.5
@export var acceleration := 40.0
@export var turn_speed := 14.0
@export var dodge_distance := 4.0
@export var dodge_time := 0.24
@export var invulnerable_time := 0.2

var dodges := DodgeCharges.new(2, 1.2)
var lock_target: Node3D = null
var _dodge_left := 0.0
var _dodge_dir := Vector3.ZERO
var _invulnerable_left := 0.0
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))


func _ready() -> void:
	add_to_group(&"hunters")
	_build_body()
	Controls.action_pressed.connect(_on_action)


func _exit_tree() -> void:
	if Controls.action_pressed.is_connected(_on_action):
		Controls.action_pressed.disconnect(_on_action)


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


func _on_action(action: StringName) -> void:
	if action == &"dodge":
		dodge()


## Dodges along the stick (or backwards from the facing if the stick is idle). Returns whether it happened.
func dodge() -> bool:
	if _dodge_left > 0.0 or not dodges.try_use():
		return false
	var dir := _stick_direction()
	if dir.length() < 0.1:
		dir = global_transform.basis.z # (backwards from where the hunter faces)
	_dodge_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	_dodge_left = dodge_time
	_invulnerable_left = invulnerable_time
	dodged.emit()
	return true


func _stick_direction() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var yaw := cam.global_rotation.y if cam else 0.0
	return Steering.world_direction(Controls.get_move(), yaw)


func _physics_process(delta: float) -> void:
	dodges.tick(delta)
	_invulnerable_left = maxf(0.0, _invulnerable_left - delta)
	var horizontal: Vector3
	if _dodge_left > 0.0:
		_dodge_left -= delta
		horizontal = _dodge_dir * (dodge_distance / dodge_time)
	else:
		var wish := _stick_direction() * run_speed
		horizontal = Vector3(velocity.x, 0.0, velocity.z).move_toward(wish, acceleration * delta)
	velocity = Vector3(horizontal.x, velocity.y - _gravity * delta if not is_on_floor() else 0.0, horizontal.z)
	move_and_slide()
	_face(delta, horizontal)


func _face(delta: float, horizontal: Vector3) -> void:
	var look := horizontal
	if is_instance_valid(lock_target) and _dodge_left <= 0.0:
		look = lock_target.global_position - global_position
	look.y = 0.0
	if look.length() < 0.05:
		return
	var target_yaw := atan2(-look.x, -look.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.8
	body.mesh = mesh
	body.position.y = 0.9
	body.material_override = _flat(Color("3b6ea8"))
	add_child(body)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.28
	hm.height = 0.56
	head.mesh = hm
	head.position = Vector3(0, 1.95, 0)
	head.material_override = _flat(Color("f1c9a5"))
	add_child(head)
	var sword := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.1, 0.1, 1.1)
	sword.mesh = sm
	sword.position = Vector3(0.55, 1.0, -0.45)
	sword.material_override = _flat(Color("d9dde3"))
	add_child(sword)
	var shield := MeshInstance3D.new()
	var shm := CylinderMesh.new()
	shm.top_radius = 0.42
	shm.bottom_radius = 0.42
	shm.height = 0.08
	shield.mesh = shm
	shield.position = Vector3(-0.5, 1.05, -0.15)
	shield.rotation = Vector3(0.0, 0.0, PI / 2.0)
	shield.material_override = _flat(Color("c8913a"))
	add_child(shield)


static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m
