extends Node3D
## While a skill is being aimed (Controls.aiming), shows on the ground exactly where it will strike, in blue (red over
## the cancel spot). The shapes come from the kit data through HunterCombat.strike_shape, the same function the
## simulation strikes with: what the player sees is the hitbox.
## Not dragged far yet = assisted aim: it shows the direction the tap would take (towards the monster when close).

const HunterCombat := preload("res://simulation/hunter_combat.gd")
const HuntSim := preload("res://simulation/hunt_sim.gd")
const Geo := preload("res://simulation/geometry.gd")
const BristlebackView := preload("res://client/monster/bristleback_view.gd")

var hunter: Node3D
var controller: Node
var kit: Dictionary
var _area: MeshInstance3D
var _path: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.no_depth_test = true # (always readable, even under the monster)
	_area = MeshInstance3D.new()
	_area.material_override = _mat
	add_child(_area)
	_path = MeshInstance3D.new()
	_path.material_override = _mat
	add_child(_path)
	visible = false


## The direction an aim (or a tap) would cast in, on the ground.
func aim_direction(screen_dir: Vector2) -> Vector2:
	var d: Vector2 = controller.world_aim(screen_dir)
	if d != Vector2.ZERO:
		return d
	var me := Vector2(hunter.global_position.x, hunter.global_position.z)
	var to: Vector2 = controller.sim.monster.pos - me
	if to.length() < HuntSim.ASSIST_RANGE and to.length() > 0.01:
		return to.normalized()
	var f: Vector3 = -hunter.global_transform.basis.z
	return Vector2(f.x, f.z).normalized()


## Where Bulwark Slam would land for this aim (the same rule as the simulation: drag length × leap range; a tap lands
## just short of the monster's body).
func landing_spot(screen_dir: Vector2) -> Vector2:
	var me := Vector2(hunter.global_position.x, hunter.global_position.z)
	var leap := float(kit.ultimate.leap_max)
	var d: Vector2 = controller.world_aim(screen_dir)
	if d != Vector2.ZERO:
		return me + d * leap * clampf(screen_dir.length(), 0.0, 1.0)
	var m = controller.sim.monster
	var to: Vector2 = m.pos - me
	if to.length() < 0.01:
		return me
	return me + to.normalized() * clampf(to.length() - float(m.data.body_radius), 0.0, leap)


func _process(_delta: float) -> void:
	var a: Dictionary = Controls.aiming
	if a.is_empty() or hunter == null or controller == null or hunter.combat == null or hunter.combat.is_downed():
		visible = false
		return
	visible = true
	var me := Vector2(hunter.global_position.x, hunter.global_position.z)
	var dir := aim_direction(a.dir)
	_mat.albedo_color = Color(1.0, 0.3, 0.25, 0.35) if a.cancel else Color(0.35, 0.7, 1.0, 0.45)
	match a.action:
		&"skill_1":
			_area.mesh = BristlebackView._shape_mesh(HunterCombat.strike_shape(kit.cleave, me, dir), 1.0)
			_path.visible = false
		&"ultimate":
			var u: Dictionary = kit.ultimate
			var land := landing_spot(a.dir)
			var path := land - me
			_path.visible = path.length() > 0.1
			if _path.visible:
				_path.mesh = BristlebackView._shape_mesh(Geo.lane(me, path, path.length(), 0.3), 1.0)
			_area.mesh = BristlebackView._shape_mesh(HunterCombat.strike_shape(u, land, dir), 1.0)
		&"skill_2":
			var sc: Dictionary = kit.shield_charge
			var end := me + dir * float(sc.dash)
			_path.mesh = BristlebackView._shape_mesh(Geo.lane(me, dir, float(sc.dash), 0.45), 1.0)
			_path.visible = true
			_area.mesh = BristlebackView._shape_mesh(HunterCombat.strike_shape(sc, end, dir), 1.0)
