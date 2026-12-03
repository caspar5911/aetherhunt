extends AnimatableBody3D
## Shows the Bristleback that the simulation runs: follows its position and facing, poses for each state (hoof scrape
## before a charge, head down before a sweep, rearing before a stomp, wobbling when staggered, panting when
## exhausted, a red glow in rage, tipping over when defeated), hides broken parts, and draws each attack's warning on
## the ground, filling up as the wind-up runs out. Original boar rig and licensed species models; greybox fallback stays available.

const Geo := preload("res://simulation/geometry.gd")
## Real models (CC0, see docs/ASSET_LICENSES.md), fitted to the simulation's body: the hit zones and telegraphs do
## not change. Species without a model keep the greybox boxes.
## The owner chose a cute cartoon style: Quaternius "Ultimate Monsters" (CC0). Each entry maps the game's actions to
## the model's own animations. (A first spike with a cube-style pig was rejected.)
const MONSTER_ANIMS := {graze = "Idle", idle = "Idle", walk = "Walk", run = "Run", sweep = "Weapon", stomp_up = "Jump",
	stomp_down = "Jump_Land", throw = "Punch", stagger = "HitReact", rest = "Duck", death = "Death"}
## The Emberwing flies: it hovers instead of standing and beats its wings instead of walking.
const WYVERN_ANIMS := {graze = "Flying_Idle", idle = "Flying_Idle", walk = "Fast_Flying", run = "Fast_Flying",
	sweep = "Headbutt", stomp_up = "Headbutt", stomp_down = "Headbutt", throw = "Punch",
	stagger = "HitReact", rest = "Flying_Idle", death = "Death"}
const MODELS := {
	&"bristleback": {path = "res://assets/models/aether/bristleback.glb", scale = 1.0, anims = MONSTER_ANIMS, quadruped = true},
	&"moss_golem": {path = "res://assets/models/aether/moss_golem.glb", scale = 1.9, anims = MONSTER_ANIMS},
	&"bogfrog": {path = "res://assets/models/monster_frog.glb", scale = 2.3, anims = MONSTER_ANIMS, eyes = true,
		tint = Color(0.62, 0.78, 0.5)},
	&"gloomling": {path = "res://assets/models/monster_gloomling.glb", scale = 2.1, anims = MONSTER_ANIMS, horns = true,
		tint = Color(0.52, 0.62, 0.9)},
	&"emberwing": {path = "res://assets/models/monster_emberwing.glb", scale = 2.5, anims = WYVERN_ANIMS,
		tint = Color(0.85, 0.45, 0.3), hover = 2.2},
	&"sporeling": {path = "res://assets/models/monster_sporeling.glb", scale = 2.6, anims = MONSTER_ANIMS,
		tint = Color(0.62, 0.72, 0.42)},
}

var definition: Dictionary = {}
var plates := {}
var core_mesh: MeshInstance3D
var sim: RefCounted # (simulation/monster_sim.gd)
var _rig: Node3D # (everything that poses: pitched, rolled, bobbed)
var _head: Node3D
var _tusks: Array[Node3D] = []
var _bristles: Array[Node3D] = []
var _frog_eyes: Array[Node3D] = []
var _horns: Array[Node3D] = []
var _mane: Node3D
var _mats: Array[StandardMaterial3D] = []
var _base_emission := {}
var _eyes: StandardMaterial3D
var _telegraph: MeshInstance3D
var _telegraph_fill: MeshInstance3D
var _tele_mat: StandardMaterial3D
var _fill_mat: StandardMaterial3D
## The Emberwing's torn wing (sags the hover) and the Sporeling's split cap (droops the posture).
var _wing_torn := false
var _cap_torn := false
var _tele_start := 0
var _tele_ticks := 1
var _tele_attack := &""
var _anim_paused_until := 0.0
var _t := 0.0
var _model: Node3D # (the real model, when this species has one)
var _player: AnimationPlayer
var _anims := {} # (short name -> full animation name)
var _playing := ""
var _anim_map := {} # (game action -> this model's animation short name)
var _raging := false
var _quadruped := false
var _framing_bounds: RefCounted
var _skeleton: Skeleton3D
var _blend_from: Array[Transform3D] = []
var _blend_age := 0.0
var _recover_interrupted := false
var _phase_key := ""
var _phase_start_tick := 0
var _phase_ticks := 1
var _last_motion_tick := -1
var _last_motion_pos := Vector2.ZERO
var _motion_speed := 0.0


func _ready() -> void:
	add_to_group(&"lockable")
	set_meta(&"size", 5.5 if definition.get("geometry") == &"colossus" else 3.0)
	set_meta(&"display_name", definition.get("name","Bristleback"))
	sync_to_physics = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.2, 4.4)
	shape.shape = box
	shape.position.y = 1.1
	add_child(shape)
	_rig = Node3D.new()
	add_child(_rig)
	var model: Dictionary = MODELS.get(StringName(definition.get("id", &"bristleback")), {})
	if not model.is_empty() and ResourceLoader.exists(model.path):
		_build_model(model)
	elif definition.get("geometry") == &"colossus":
		_build_colossus()
	else:
		var body := _box(_rig, Vector3(2.4, 2.0, 4.0), Vector3(0, 1.3, 0), Color("7a5a44"))
		body.name = "Body"
		_head = Node3D.new()
		_head.position = Vector3(0, 1.4, -2.2)
		_rig.add_child(_head)
		_box(_head, Vector3(1.6, 1.4, 1.4), Vector3(0, 0, -0.3), Color("6a4c39"))
		_box(_head, Vector3(0.7, 0.5, 0.4), Vector3(0, -0.25, -1.1), Color("c9907a")) # (snout)
		for side in [-1.0, 1.0]:
			var tusk := _box(_head, Vector3(0.16, 0.16, 1.0), Vector3(side * 0.55, -0.35, -1.3), Color("ece3cf"))
			tusk.rotation.x = -0.35
			_tusks.append(tusk)
			var eye := _box(_head, Vector3(0.16, 0.16, 0.06), Vector3(side * 0.45, 0.25, -1.01), Color("1b1410"))
			if _eyes == null:
				_eyes = eye.material_override
			else:
				eye.material_override = _eyes
		_mats.erase(_eyes) # (the hit flash must not switch off the rage glow in its eyes)
		_mane = _box(_rig, Vector3(1.9, 0.7, 3.2), Vector3(0, 2.5, 0.1), Color("4a3b33"))
		for side in [-1.0, 1.0]:
			for z in [-1.3, 1.3]:
				_box(_rig, Vector3(0.55, 1.0, 0.55), Vector3(side * 0.85, 0.35, z), Color("5f4535"))
		_box(_rig, Vector3(0.18, 0.18, 0.7), Vector3(0, 1.8, 2.3), Color("5f4535")) # (tail)
	_tele_mat = _ground_mat(Color(1.0, 0.25, 0.15, 0.22))
	_fill_mat = _ground_mat(Color(1.0, 0.3, 0.1, 0.45))
	_telegraph = MeshInstance3D.new()
	_telegraph.material_override = _tele_mat
	_telegraph.top_level = true
	_telegraph.visible = false
	add_child(_telegraph)
	_telegraph_fill = MeshInstance3D.new()
	_telegraph_fill.material_override = _fill_mat
	_telegraph_fill.top_level = true
	_telegraph_fill.visible = false
	add_child(_telegraph_fill)

	if _model!=null and _skeleton!=null:
		var profiles := preload("res://client/camera/monster_framing.gd")
		var id := String(definition.get("id","bristleback"))
		if profiles.DATA.has(id):_framing_bounds=preload("res://client/camera/framing_bounds.gd").new(_model,_skeleton,profiles.DATA[id])


func get_framing_points() -> Array[Vector3]:
	var points: Array[Vector3]=[]
	var size: float=float(get_meta("size",3.0))
	var box: AABB=_framing_bounds.world_bounds() if _framing_bounds!=null else AABB(global_position-Vector3(size*.5,0,size*.5),Vector3(size,size,size))
	for i in 8:points.append(box.get_endpoint(i))
	var radius: float=float(definition.get("body_radius",1.5))+1.0
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:points.append(global_position+dir*radius)
	return points


func get_head_framing_points() -> Array[Vector3]:
	var points: Array[Vector3]=[]
	if _framing_bounds==null:return points
	var box: AABB=_framing_bounds.head_bounds()
	for i in 8:points.append(box.get_endpoint(i))
	return points


## Imports the original metre-scale Bristleback or the licensed shared species models.
## Separate skinned part nodes follow animation and can disappear when broken.
func _build_model(model: Dictionary) -> void:
	_quadruped=model.get("quadruped",false)
	_model = (load(model.path) as PackedScene).instantiate()
	_model.scale = Vector3.ONE * float(model.scale)
	_model.rotation.y = PI # (the model faces +Z; the simulation's forward is -Z)
	_rig.add_child(_model)
	var skeleton: Skeleton3D = null
	for n in _all(_model):
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if String(mi.name).begins_with("Swept_Tusk"):
				_tusks.append(mi)
			elif String(mi.name).begins_with("Bristle_Crest"):
				_bristles.append(mi)
			elif String(mi.name).begins_with("Plate_"):
				plates[StringName(String(mi.name).trim_prefix("Plate_"))] = mi
			elif mi.name == &"Crystal_Heart":
				core_mesh = mi
			for s in mi.mesh.get_surface_count():
				var base := mi.mesh.surface_get_material(s)
				var m: StandardMaterial3D = (base.duplicate() if base is StandardMaterial3D else StandardMaterial3D.new())
				m.roughness = 0.82
				m.metallic = 0.0
				m.rim_enabled = true
				m.rim = 0.25
				m.rim_tint = 0.4
				if model.has("tint"):
					m.albedo_color = model.tint
					m.albedo_texture = null # (a tint replaces the model's own colour, not multiplies with it)
				if definition.has("tint"): # (a tier variant, e.g. the Alpha: tinted so it reads at a glance)
					m.albedo_color = (m.albedo_color as Color).lerp(definition.tint, 0.8)
					m.emission_enabled = true
					m.emission = (definition.tint as Color) * 0.55
					m.emission_energy_multiplier = 0.7
				# (style pass: a rim light so the silhouette pops off the background, the way a
				# polished MOBA hero does — bright edges, no copy of anyone's assets)
				m.rim_enabled = true
				m.rim = 0.7
				m.rim_tint = 0.55
				# (ink outline: the same mesh drawn again slightly grown along its normals,
				# back faces only — the standard cartoon look; original shader-free technique)
				m.next_pass = _ink_pass()
				mi.set_surface_override_material(s, m)
				_mats.append(m)
				_base_emission[m.get_instance_id()] = [m.emission_enabled, m.emission, m.emission_energy_multiplier]
		elif n is AnimationPlayer:
			_player = n as AnimationPlayer
		elif n is Skeleton3D:
			skeleton = n as Skeleton3D
	_skeleton=skeleton
	if _player != null:
		if _quadruped:_player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for full in _player.get_animation_list():
			var short := String(full).get_slice("|", String(full).get_slice_count("|") - 1)
			_anims[short] = full
			if short in ["Idle", "Graze", "Rest", "Idle_Eating", "Walk", "Run", "Run2", "Jump_Loop", "Duck", "Jump_Idle"]:
				_player.get_animation(full).loop_mode = Animation.LOOP_LINEAR
	_anim_map = model.get("anims", {})
	_head = Node3D.new() # (head poses come from the animations; this stays for the shared pose code)
	_rig.add_child(_head)
	_mane = Node3D.new()
	_rig.add_child(_mane)
	_eyes = StandardMaterial3D.new() # (models have their own eyes: rage tints the whole body instead)
	if skeleton == null or skeleton.find_bone("Head") < 0:
		return
	var head := BoneAttachment3D.new()
	head.bone_name = "Head"
	skeleton.add_child(head)
	# Imported rigs carry a separate 100x armature scale. Compensate the actual bone-world scale,
	# not just the model scale, so metre-sized breakable parts stay on the animated head.
	var bone_world := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head"))
	var scale_world := bone_world.basis.get_scale().abs()
	var s := Vector3(1.0/maxf(scale_world.x,.000001),1.0/maxf(scale_world.y,.000001),1.0/maxf(scale_world.z,.000001))
	if model.get("eyes", false):
		for side in [-1.0, 1.0]:
			# (the Bogfrog's eyes: the breakable part is these two, sitting on the head bone)
			var eye := _box(head, Vector3(0.26, 0.26, 0.12) * s, Vector3(side * 0.34, 0.32, 0.55) * s, Color("f5e6a3"))
			(eye.material_override as StandardMaterial3D).roughness = 0.6
			_frog_eyes.append(eye)
		for e in _frog_eyes: # (part visuals keep their own materials: no hit flash or rage glow on them)
			_mats.erase(e.material_override)
	if model.get("horns", false):
		for side in [-1.0, 1.0]:
			# (the Gloomling's horns: the breakable part, curving up from the head bone)
			var horn := _box(head, Vector3(0.14, 0.5, 0.14) * s, Vector3(side * 0.3, 0.42, 0.05) * s, Color("d8d4e8"))
			horn.rotation.z = -0.5 * side
			_horns.append(horn)
		for h in _horns: # (part visuals keep their own materials)
			_mats.erase(h.material_override)


## The animation for what the simulation is doing (the leaning poses still come from _pose, on top).
func _animate(tick: int, delta: float=0.0) -> void:
	if _quadruped:
		_animate_quadruped(tick,delta)
		return
	if _player == null:
		return
	var s: StringName = sim.state
	var action := "idle"
	var speed := 1.0
	match s:
		&"dead":
			action = "death"
		&"roam", &"approach":
			action = "walk"
			speed = 1.3 if s == &"approach" else 0.9
		&"flee":
			action = "run"
		&"active":
			match sim.attack:
				&"charge", &"root_line":
					action = "run"
					speed = 1.6
				&"stomp", &"hammer_fist", &"hop_slam":
					action = "stomp_down"
				&"boulder_toss":
					action = "throw"
				_:
					action = "sweep"
		&"windup":
			match sim.attack:
				&"stomp", &"hammer_fist", &"hop_slam":
					action = "stomp_up"
				&"charge":
					action = "idle" # (the hoof-scrape shudder comes from the pose)
				&"tongue_lash":
					action = "sweep"
					speed = 0.4 # (the throat swells slowly: it reads as the warning)
				_:
					action = "sweep"
					speed = 0.5 # (a slow wind-up of the same swing: it reads as the warning)
		&"staggered":
			action = "stagger"
		&"idle":
			action = "idle" if sim.aware else "graze"
		&"resting", &"exhausted":
			action = "rest"
			speed = 0.6
	var want: String = _anim_map.get(action, action.capitalize())
	if sim.is_enraged(tick):
		speed *= 1.2
	_player.speed_scale = 0.0 if _t < _anim_paused_until else speed
	if want != _playing and _anims.has(want):
		_playing = want
		_player.play(_anims[want], 0.15)


## Phase clips are sampled against actual simulation ticks. Contact starts on the damage tick,
## including shortened rage windups; these clips never drift on an independent playback clock.
func _animate_quadruped(tick: int, delta: float) -> void:
	if _player==null:return
	if _t<_anim_paused_until:
		_player.speed_scale=0.0
		return
	var state: StringName=sim.state
	var key := String(state)+":"+String(sim.attack)
	if key!=_phase_key:
		_recover_interrupted=state==&"recover" and _phase_key.get_slice(":",0)=="windup"
		_blend_from.clear()
		if _skeleton!=null and (state in [&"dead",&"staggered"] or _recover_interrupted):
			for bone in _skeleton.get_bone_count():_blend_from.append(_skeleton.get_bone_pose(bone))
			_blend_age=0.0
		_phase_key=key
		_phase_start_tick=tick
		_phase_ticks=maxi(1,sim.state_until-tick)
		if state==&"windup" and _tele_attack==sim.attack:
			_phase_start_tick=_tele_start
			_phase_ticks=_tele_ticks
	var want := "Idle" if sim.aware else "Graze"
	var phase_clip := false
	match state:
		&"roam",&"approach":want="Walk"
		&"flee":want="Run"
		&"windup":
			want={&"charge":"ChargeWindup",&"tusk_sweep":"SweepWindup",&"stomp":"StompWindup"}.get(sim.attack,"Idle")
			phase_clip=true
		&"active":
			want={&"charge":"Run",&"tusk_sweep":"Sweep",&"stomp":"Stomp"}.get(sim.attack,"Idle")
			phase_clip=sim.attack!=&"charge"
		&"recover":
			want="Recover" if _recover_interrupted else {&"tusk_sweep":"SweepRecover",&"charge":"ChargeRecover"}.get(sim.attack,"Recover")
			phase_clip=true
		&"staggered":want="HitReact";phase_clip=true
		&"exhausted",&"resting":want="Rest"
		&"dead":want="Death";phase_clip=true
	if not _anims.has(want):return
	if _playing!=want:
		_playing=want
		_player.play(_anims[want],0.0 if phase_clip else .12)
	if phase_clip:
		_player.speed_scale=0.0
		var length: float=_player.get_animation(_anims[want]).length
		var duration := float(_phase_ticks)
		if state==&"dead":duration=maxf(1.0,length*60.0)
		var k := clampf(float(tick-_phase_start_tick)/duration,0.0,1.0)
		_player.seek(length*k,true)
	else:
		# Stance travels stride/stance_fraction per cycle, not just stride.
		var nominal := 1.1/.62/.9 if want=="Walk" else 1.6/.62/(37.0/60.0)
		_player.speed_scale=clampf(_motion_speed/nominal,0.0,6.0) if want in ["Walk","Run"] else 1.0
		_player.advance(delta)
	if not _blend_from.is_empty():
		_blend_age+=maxf(0.0,delta)
		var weight := smoothstep(0.0,.12,_blend_age)
		for bone in _skeleton.get_bone_count():
			_skeleton.set_bone_pose(bone,_blend_from[bone].interpolate_with(_skeleton.get_bone_pose(bone),weight))
		_skeleton.force_update_all_bone_transforms()
		if _blend_age>=.12:_blend_from.clear()


## The shared ink-outline pass: the mesh re-drawn slightly grown along its normals, back faces only,
## flat dark ink, unshaded. Cheap (one extra primitive per surface), the standard cartoon-ink look.
## (StandardMaterial3D.grow renders on the Mobile/Vulkan renderer the game ships on; it draws nothing
## under desktop Compatibility/llvmpipe, so captures must use --rendering-method mobile --rendering-driver vulkan.)
static func _ink_pass() -> StandardMaterial3D:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.08, 0.07, 0.09)
	ink.cull_mode = BaseMaterial3D.CULL_FRONT
	ink.grow = true
	ink.grow_amount = 0.0003
	return ink


static func _all(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out


func _build_colossus() -> void:
	_box(_rig,Vector3(2.2,2.2,1.8),Vector3(0,2.1,0),Color("596b53"))
	_head = Node3D.new()
	_head.position = Vector3(0,3.7,0)
	_rig.add_child(_head)
	var face := _box(_head,Vector3(1.2,1.1,1),Vector3.ZERO,Color("7f946c"))
	_eyes = face.material_override
	for side in [-1.0,1.0]:
		_box(_rig,Vector3(0.8,1.5,0.8),Vector3(side*0.7,0.7,0),Color("495f43"))
		_box(_rig,Vector3(0.9,2.2,1),Vector3(side*1.7,2,0),Color("6f8167"))
	for part in definition.parts:
		if part.id == definition.core:
			core_mesh = _box(_rig,Vector3(0.7,0.9,0.3),Vector3(0,2.5,-1.01),Color("62e9ce"))
			continue
		var x := float(part.local.x)
		plates[part.id] = _box(_rig,Vector3(0.95,1.2,0.35),Vector3(x,2.4,-1.18),Color("95aa70"))
	_mane = Node3D.new()
	_rig.add_child(_mane)


func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = at
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.9
	mi.material_override = m
	_mats.append(m)
	parent.add_child(mi)
	return mi


static func _ground_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	return m


## Simulation events about the monster.
func on_sim_event(e: Dictionary, tick: int) -> void:
	match e.type:
		&"telegraph":
			_tele_start = tick
			_tele_ticks = int(e.ticks)
			_tele_attack = e.attack
			_telegraph.visible = true
			_telegraph_fill.visible = true
		&"attack_active", &"staggered", &"interrupted", &"monster_dead":
			_telegraph.visible = false
			_telegraph_fill.visible = false
		&"part_broken":
			if e.part == &"tusks":
				for t in _tusks:
					t.hide() # Remove the original ivory shell; the base jaw remains.
			elif e.part == &"mane":
				_mane.scale = Vector3(0.8, 0.45, 0.8)
				for bristle in _bristles:
					bristle.hide()
			elif e.part == &"eyes":
				for eye in _frog_eyes:
					eye.visible = false # (the Bogfrog's eyes pop: the part is broken)
			elif e.part == &"horns":
				for horn in _horns:
					horn.scale = Vector3(0.4, 0.2, 0.4) # (snapped to stumps)
			elif e.part == &"wings":
				# (the Emberwing's wing tears: it sagged to half span — the flyer visibly wounded)
				_wing_torn = true
			elif e.part == &"cap":
				_cap_torn = true # (the Sporeling's cap splits: it lists to one side, dimmer)
				for m in _mats:
					m.albedo_color = (m.albedo_color as Color).darkened(0.25)
		&"enraged":
			_set_rage(true)
		&"calmed":
			_set_rage(false)
		&"part_hit":
			_flash()


func _set_rage(on: bool) -> void:
	_raging = on
	if _model != null:
		for m in _mats:
			if on:
				m.emission_enabled = true
				m.emission = Color(1.0, 0.15, 0.05)
				m.emission_energy_multiplier = 0.75
			else:
				_restore_emission(m)
		return
	_eyes.emission_enabled = on
	_eyes.emission = Color(1.0, 0.2, 0.1)
	_eyes.emission_energy_multiplier = 3.0
	_eyes.albedo_color = Color(1.0, 0.25, 0.1) if on else Color("1b1410")


func _flash() -> void:
	for m in _mats:
		m.emission_enabled = true
		m.emission = Color(1, 1, 1)
		m.emission_energy_multiplier = 0.75
	get_tree().create_timer(0.07).timeout.connect(func() -> void:
		for m in _mats:
			_restore_emission(m)
		if _raging and _model != null:
			_set_rage(true))


## Hit-stop: the monster's pose holds still for a moment (visual only).
func hit_stop(ms: int) -> void:
	_anim_paused_until = _t + ms / 1000.0


func sync(tick: int, delta: float) -> void:
	if sim == null:
		return
	_t += delta
	if _last_motion_tick>=0 and tick>_last_motion_tick:
		_motion_speed=sim.pos.distance_to(_last_motion_pos)/(float(tick-_last_motion_tick)/60.0)
	if tick!=_last_motion_tick:
		_last_motion_tick=tick
		_last_motion_pos=sim.pos
	var target := Vector3(sim.pos.x, 0.0, sim.pos.y)
	global_position = global_position.lerp(target, clampf(delta * 30.0, 0.0, 1.0)) if global_position.distance_to(target) < 3.0 else target
	rotation.y = atan2(-sim.facing.x, -sim.facing.y)
	if _t >= _anim_paused_until:
		_pose(tick)
	_animate(tick,delta)
	_update_telegraph(tick)
	for id in plates:
		plates[id].visible = not sim.broken.has(id)
	if core_mesh != null:
		core_mesh.visible = sim.part_available(definition.core)


func _pose(tick: int) -> void:
	if _quadruped:return # Authored clips own the original rig; do not double-pose the body.
	var s: StringName = sim.state
	var pitch := 0.0
	var roll := 0.0
	var bob := 0.0
	var head_pitch := 0.0
	var k := float(tick - _tele_start) / float(maxi(1, _tele_ticks))
	if _cap_torn and s != &"dead":
		roll = 0.12 # (a split cap: it lists to one side)
	var hover := float(definition.get("hover", 0.0)) # (a flyer rides this high above the ground)
	if _wing_torn:
		hover *= 0.6 # (a torn wing: it flies lower, visibly wounded)
	if sim.state == &"dead":
		hover = 0.0 # (a fallen wyvern is on the ground)
	if not sim.aware:
		# (grazing: head down, rooting about)
		head_pitch = 0.55 + sin(_t * 2.5) * 0.12
		_head.rotation.y = sin(_t * 0.9) * 0.3
	match s:
		&"approach", &"roam":
			bob = absf(sin(_t * (9.0 if s == &"approach" else 6.0))) * 0.12
		&"flee":
			bob = absf(sin(_t * 11.0)) * 0.16 # (a limping run home)
			roll = sin(_t * 5.5) * 0.06
			head_pitch = 0.3
		&"resting":
			# (asleep in the nest: low, slow breathing)
			bob = -0.35 + (sin(_t * 1.6) * 0.5 + 0.5) * 0.06
			head_pitch = 0.7
		&"windup":
			match sim.attack:
				&"charge":
					head_pitch = 0.35
					roll = sin(_t * 30.0) * 0.04 # (hoof scrape shudder)
					pitch = 0.08
				&"tusk_sweep":
					head_pitch = 0.45 * k
				&"stomp":
					pitch = -0.4 * k # (rears up)
		&"active":
			match sim.attack:
				&"charge":
					pitch = 0.12
					bob = absf(sin(_t * 16.0)) * 0.18
					head_pitch = 0.3
				&"tusk_sweep":
					_head.rotation.y = lerpf(_head.rotation.y, -0.9, 0.5)
				&"stomp":
					pitch = 0.1
		&"staggered":
			roll = sin(_t * 7.0) * 0.18
			head_pitch = 0.5
		&"exhausted":
			bob = (sin(_t * 6.0) * 0.5 + 0.5) * 0.08
			head_pitch = 0.55
		&"dead":
			roll = lerpf(_rig.rotation.z, PI / 2.0, 0.08)
	if sim.aware and not (s == &"active" and sim.attack == &"tusk_sweep"):
		_head.rotation.y = lerpf(_head.rotation.y, 0.0, 0.2)
	_rig.rotation.x = lerpf(_rig.rotation.x, -pitch, 0.25)
	_rig.rotation.z = roll if s == &"dead" else lerpf(_rig.rotation.z, roll, 0.4)
	_rig.position.y = bob + hover
	_head.rotation.x = lerpf(_head.rotation.x, head_pitch, 0.25)


func _update_telegraph(tick: int) -> void:
	if not _telegraph.visible or sim.state != &"windup":
		_telegraph.visible = false
		_telegraph_fill.visible = false
		return
	var k := clampf(float(tick - _tele_start) / float(maxi(1, _tele_ticks)), 0.0, 1.0)
	var shape: Dictionary = sim.attack_shape(_tele_attack)
	_telegraph.mesh = _shape_mesh(shape, 1.0)
	_telegraph_fill.mesh = _shape_mesh(shape, k)
	_fill_mat.albedo_color.a = 0.25 + 0.4 * k


## A flat mesh of an attack shape on the ground; `fill` 0..1 grows it from its origin (the warning filling up).
static func _shape_mesh(shape: Dictionary, fill: float) -> Mesh:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_shape(im,shape,fill)
	im.surface_end()
	return im

static func _add_shape(im: ImmediateMesh, shape: Dictionary, fill: float) -> void:
	var y := 0.06 + fill * 0.01
	match shape.kind:
		&"cross":
			for arm in shape.arms:
				_add_shape(im,arm,fill)
		&"circle":
			var c: Vector2 = shape.centre
			var r := float(shape.radius) * fill
			for i in 32:
				var a0 := TAU * i / 32.0
				var a1 := TAU * (i + 1) / 32.0
				im.surface_add_vertex(Vector3(c.x, y, c.y))
				im.surface_add_vertex(Vector3(c.x + cos(a0) * r, y, c.y + sin(a0) * r))
				im.surface_add_vertex(Vector3(c.x + cos(a1) * r, y, c.y + sin(a1) * r))
		&"sector":
			var c: Vector2 = shape.centre
			var f: Vector2 = shape.facing
			var r := float(shape.radius) * fill
			var half := float(shape.half_angle)
			for i in 20:
				var d0 := f.rotated(-half + 2.0 * half * i / 20.0) * r
				var d1 := f.rotated(-half + 2.0 * half * (i + 1) / 20.0) * r
				im.surface_add_vertex(Vector3(c.x, y, c.y))
				im.surface_add_vertex(Vector3(c.x + d0.x, y, c.y + d0.y))
				im.surface_add_vertex(Vector3(c.x + d1.x, y, c.y + d1.y))
		&"lane":
			var s: Vector2 = shape.start
			var f: Vector2 = shape.facing
			var rt := Geo.right_of(f) * float(shape.half_width)
			var e := s + f * float(shape.length) * fill
			var quad := [s - rt, s + rt, e + rt, s - rt, e + rt, e - rt]
			for p in quad:
				im.surface_add_vertex(Vector3(p.x, y, p.y))


func _restore_emission(m: StandardMaterial3D) -> void:
	var base: Array = _base_emission.get(m.get_instance_id(), [false, Color.BLACK, 1.0])
	m.emission_enabled = base[0]
	m.emission = base[1]
	m.emission_energy_multiplier = base[2]
