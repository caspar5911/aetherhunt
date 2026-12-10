extends Node3D
## A townsperson: a tinted CC0 character model with idle/walk/wave, a name tag and a chat bubble.
## Talkable NPCs (Hunt Master, Smith, Elder, Trainer) stand at their post, turn to the hunter and wave when it comes
## close. Villagers walk their loop and chatter now and then. Presentation only: no combat, no group "hunters".

const VIEW := preload("res://client/monster/bristleback_view.gd") # (the shared ink-outline pass)
const MODEL_SCALE := 1.3
const ANIM_PREFIX := "CharacterArmature|"
## The models' cloth materials (by name) and how far each is pulled to the NPC's colour.
const CLOTH := {"White": 0.85, "Orange": 0.75, "Black": 0.55, "LightBrown": 0.55, "DarkBrown": 0.3, "Grey": 0.25}
const TAG_RANGE := 11.0 # (name tags and chatter show only near the hunter, so a wide view stays readable)

var entry: Dictionary = {}
var talkable := false
var observer: Node3D # (the hunter: NPCs face it and greet it)
var _model: Node3D
var _player: AnimationPlayer
var _playing := ""
var _bubble: Label3D
var _tag: Label3D
var _route: Array = []
var _leg := 0
var _pause := 0.0
var _chat_in := 0.0
var _bubble_until := 0.0
var _clock := 0.0
var _greeted := false
var _oneshot_until := 0.0
var _alert: Label3D
var _close := false
var _rng := RandomNumberGenerator.new()


func setup(definition: Dictionary, is_talkable: bool) -> void:
	entry = definition
	talkable = is_talkable
	name = String(definition.get("id", definition.name)).capitalize().replace(" ", "")
	_route = definition.get("route", [])
	_rng.seed = hash(String(definition.name))
	_chat_in = _rng.randf_range(2.0, 7.0)
	var start: Vector2 = definition.at if definition.has("at") else _route[0]
	position = Vector3(start.x, 0, start.y)
	var face: Vector2 = definition.get("facing", Vector2(0, 1))
	rotation.y = atan2(face.x, face.y)


func _ready() -> void:
	var path := "res://assets/models/%s.glb" % String(entry.get("model", "hunter_hooded"))
	if ResourceLoader.exists(path):
		_model = (load(path) as PackedScene).instantiate()
		_model.scale = Vector3.ONE * MODEL_SCALE
		add_child(_model)
		# (only the four people you talk to get the ink outline; nobody but the hunter casts a shadow: cheaper on phones)
		_tint(_model, entry.get("tint", Color.WHITE), talkable)
		var players := _model.find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty():
			_player = players[0]
	_tag = Label3D.new()
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.fixed_size = true
	_tag.pixel_size = 0.0011
	_tag.font_size = 30
	_tag.outline_size = 10
	_tag.position = Vector3(0, 3.05, 0)
	_tag.modulate = Color("f3d79e") if talkable else Color("f1eedf")
	_tag.outline_modulate = Color(0.05, 0.07, 0.1, 0.9)
	_tag.text = ("%s\n%s" % [entry.name, entry.role]) if talkable else String(entry.name)
	_tag.visible = talkable
	add_child(_tag)
	_bubble = Label3D.new()
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	_bubble.fixed_size = true
	_bubble.pixel_size = 0.0011
	_bubble.font_size = 28
	_bubble.outline_size = 12
	_bubble.width = 420
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.position = Vector3(0, 4.35 if talkable else 3.4, 0)
	_bubble.modulate = Color.WHITE
	_bubble.outline_modulate = Color(0.08, 0.1, 0.14, 0.95)
	_bubble.visible = false
	add_child(_bubble)
	_play("Idle")


## Say a line for a few seconds.
func say(text: String, seconds: float = 3.5) -> void:
	_bubble.text = text
	_bubble.visible = true
	_bubble_until = _clock + seconds
	if talkable:
		_tag.visible = false


## A gold "!" over the head: this NPC has something for the hunter (an affordable upgrade, a quest to claim).
func set_alert(on: bool) -> void:
	if _alert == null:
		_alert = Label3D.new()
		_alert.name = "Alert"
		_alert.text = "!"
		_alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_alert.no_depth_test = true
		_alert.fixed_size = true
		_alert.pixel_size = 0.0011
		_alert.font_size = 72
		_alert.outline_size = 14
		_alert.modulate = Color("ffd04a")
		_alert.outline_modulate = Color(0.25, 0.12, 0.02, 0.95)
		_alert.position = Vector3(0, 3.75, 0)
		add_child(_alert)
		var bob := _alert.create_tween().set_loops()
		bob.tween_property(_alert, "position:y", 3.95, 0.5).set_trans(Tween.TRANS_SINE)
		bob.tween_property(_alert, "position:y", 3.75, 0.5).set_trans(Tween.TRANS_SINE)
	_alert.visible = on


func has_alert() -> bool:
	return _alert != null and _alert.visible


func bubble_text() -> String:
	return _bubble.text if _bubble.visible else ""


func _process(delta: float) -> void:
	_clock += delta
	if _bubble.visible and _clock >= _bubble_until:
		_bubble.visible = false
	var near := false
	if is_instance_valid(observer):
		var to: Vector3 = observer.global_position - global_position
		to.y = 0.0
		near = to.length() < 3.6
		_close = to.length() < TAG_RANGE
		if talkable:
			_tag.visible = _close and not _bubble.visible
			if near:
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-6.0 * delta))
				if not _greeted:
					_greeted = true
					say(String(entry.hello), 4.0)
					_oneshot("Wave", 1.6)
			elif to.length() > 5.0:
				_greeted = false
	if not _route.is_empty():
		_walk(delta, near)
	elif _oneshot_until <= _clock:
		_play("Idle")
	_chat_in -= delta
	if _chat_in <= 0.0:
		_chat_in = _rng.randf_range(6.0, 12.0)
		var lines: Array = entry.get("lines", [])
		if not lines.is_empty() and not _bubble.visible and _close and not near:
			say(String(lines[_rng.randi() % lines.size()]))



func _oneshot(anim: String, seconds: float) -> void:
	_play(anim)
	_oneshot_until = _clock + seconds


func _walk(delta: float, near: bool) -> void:
	if _oneshot_until > _clock:
		return
	if near and is_instance_valid(observer):
		# (a villager stops and waves when the hunter walks up)
		var to: Vector3 = observer.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-6.0 * delta))
		if not _greeted:
			_greeted = true
			_oneshot("Wave", 1.4)
			return
		_play("Idle")
		return
	_greeted = false
	if _pause > 0.0:
		_pause -= delta
		_play("Idle")
		return
	var goal: Vector2 = _route[_leg]
	var me := Vector2(position.x, position.z)
	var step := goal - me
	var speed := float(entry.get("speed", 1.2))
	if step.length() <= speed * delta:
		position = Vector3(goal.x, 0, goal.y)
		_leg = (_leg + 1) % _route.size()
		_pause = _rng.randf_range(0.5, 2.5)
		return
	var dir := step.normalized()
	position += Vector3(dir.x, 0, dir.y) * speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-8.0 * delta))
	_play("Walk")


func _play(anim: String) -> void:
	if _player == null or _playing == anim:
		return
	var full := ANIM_PREFIX + anim
	if not _player.has_animation(full):
		return
	_playing = anim
	_player.play(full, 0.2)


## Per-NPC colours: each surface's albedo pulled towards the NPC's tint (cloth more than skin), with the ink outline.
static func _tint(root: Node, tint: Color, ink: bool) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mesh_node.mesh.get_surface_count():
			var source := mesh_node.get_active_material(s) as StandardMaterial3D
			if source == null:
				continue
			var mat := source.duplicate() as StandardMaterial3D
			# (only the clothes take the tint: skin, hair, eyes and metal keep their own colours)
			var weight: float = CLOTH.get(source.resource_name, 0.0)
			if weight > 0.0:
				mat.albedo_color = mat.albedo_color.lerp(tint, weight)
			mat.next_pass = VIEW._ink_pass() if ink else null
			mesh_node.set_surface_override_material(s, mat)
