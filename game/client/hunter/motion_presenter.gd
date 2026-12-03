extends RefCounted
## Owns visible pose playback only. Combat ticks remain authoritative for attacks and cancellation.
const Sampler := preload("res://client/hunter/attack_phase_sampler.gd")
const PROFILES := {
 "sword_and_shield": {chain=["SlashA","SlashB","Bash"],skill_1="Cleave",skill_2="Charge",ultimate="Slam"},
 "aether_staff": {chain=["Bolt","Bolt","Bolt"],skill_1="Field",skill_2="Pierce",ultimate="Channel"},
 "crusher": {chain=["Overhead","Sidewinder","Sunder"],skill_1="Quake",skill_2="Vault",ultimate="Channel"},
 "marksman": {chain=["Shot","Shot","Shot"],skill_1="Implode",skill_2="Pierce",ultimate="Channel"},
}
var playing := ""
var locomotion_rate := 1.0
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _clips := {}
var _metadata := {}
var _kit := {}
var _role := "sword_and_shield"
var _clock := 0.0
var _terminal_ticks := 0.0
var _freeze_until := 0.0
var _active_clip := ""
var _active_move := &""
var _action_tick := -10000
var _contact_tick := -1
var _phase := &""
var _phase_start := 0
var _phase_duration := 1
var _phase_until := 0
var _restart_pending := false
var _dodge_start := -10000
var _dodge_duration := 1
var _downed_start := -1
var _flinch_start := -1
var _blend_from: Array[Transform3D] = []
var _blend_age := 0.0
var _blend_duration := .1

func setup(player: AnimationPlayer, skeleton: Skeleton3D, clips: Dictionary, kit: Dictionary, role: String, metadata: Dictionary) -> void:
 _player=player
 _skeleton=skeleton
 _clips=clips
 _kit=kit
 _role=role
 _metadata=metadata
 _player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for name in metadata.loops:
  if _clips.has(name):_player.get_animation(_clips[name]).loop_mode=Animation.LOOP_LINEAR

func _profile(move_name: StringName, step: int) -> String:
 var profile: Dictionary=PROFILES[_role]
 var name := ""
 if move_name==&"chain":name=profile.chain[clampi(step,0,2)]
 elif move_name==_kit.cleave.get("id",&"cleave"):name=profile.skill_1
 elif move_name==_kit.shield_charge.get("id",&"shield_charge"):name=profile.skill_2
 elif move_name==_kit.ultimate.get("id",&"bulwark_slam"):name=profile.ultimate
 return "Aether_"+name if name!="" else "Aether_Ready"

func begin_move(move_name: StringName, step: int, tick: int) -> void:
 _active_move=move_name
 _active_clip=_profile(move_name,step)
 _action_tick=tick
 _contact_tick=-1
 _phase=&""
 _restart_pending=true
 _dodge_start=-10000
 _flinch_start=-1

func contact(move_name: StringName, step: int, tick: int, combat: RefCounted) -> void:
 # Delayed skills emit a cast/mark strike without move_started; they still get a visible channel.
 if _active_clip=="" or _active_move!=move_name:begin_move(move_name,step,tick)
 _contact_tick=tick
 _phase=&"recover"
 _phase_start=tick
 _phase_until=int(combat.state_until)
 _phase_duration=maxi(1,_phase_until-tick)
 _ensure_clip(_active_clip,0.0,_restart_pending)
 _restart_pending=false
 _blend_from.clear()
 _player.speed_scale=0.0
 _player.seek(float(_metadata.contacts.get(_active_clip,.4)),true)
 if _skeleton!=null:_skeleton.force_update_all_bone_transforms()

func dodge(tick: int, seconds: float) -> void:
 _dodge_start=tick
 _dodge_duration=maxi(1,roundi(seconds*60.0))
 _active_clip=""
 _active_move=&""
 _restart_pending=true
 _flinch_start=-1

func flinch(tick: int) -> void:
 _flinch_start=tick
 _active_clip=""
 _active_move=&""
 _dodge_start=-10000
 _restart_pending=true

func hit_stop(milliseconds: int) -> void:
 _freeze_until=maxf(_freeze_until,_clock+maxi(milliseconds,0)/1000.0)
 _player.speed_scale=0.0

func reset() -> void:
 _active_clip=""
 _active_move=&""
 _dodge_start=-10000
 _flinch_start=-1
 _downed_start=-1
 _freeze_until=0.0
 _terminal_ticks=0.0
 _blend_from.clear()
 playing=""

func sync(combat: RefCounted, tick: int, delta: float, local_velocity: Vector3, model_scale: float, hunt_finished: bool=false) -> void:
 _clock+=maxf(0.0,delta)
 if _clock<_freeze_until:
  _player.speed_scale=0.0
  return
 # Results stop authoritative ticks; finish presentation locally without mutating combat.
 if hunt_finished:
  _terminal_ticks+=maxf(0.0,delta)*60.0
  tick+=floori(_terminal_ticks)
  local_velocity=Vector3.ZERO
 else:_terminal_ticks=0.0
 if combat.is_downed():
  if _downed_start<0:_downed_start=tick;_restart_pending=true
  _sample_once("Death",float(tick-_downed_start)/60.0,delta,.12)
  return
 _downed_start=-1
 if _flinch_start>=0 and combat.state==&"flinch":
  _sample_once("HitRecieve",float(tick-_flinch_start)/60.0,delta,.035)
  return
 _flinch_start=-1
 if tick<_dodge_start+_dodge_duration:
  var clip := "Aether_Blink" if _role=="aether_staff" else "Roll"
  if _clips.has(clip):
   var length: float=_player.get_animation(_clips[clip]).length
   _sample_once(clip,length*clampf(float(tick-_dodge_start)/_dodge_duration,0,1),delta,.035)
  return
 if combat.state in [&"windup",&"dash",&"recover"] and _active_clip!="" and (not hunt_finished or tick<int(combat.state_until)):
  if _phase!=combat.state or _phase_until!=int(combat.state_until):
   _phase=combat.state
   _phase_until=int(combat.state_until)
   _phase_start=_action_tick if _phase in [&"windup",&"dash"] else (_contact_tick if _contact_tick>=_action_tick else tick)
   _phase_duration=maxi(1,_phase_until-_phase_start)
  if _ensure_clip(_active_clip,.05,_restart_pending):
   _restart_pending=false
   var length: float=_player.get_animation(_clips[_active_clip]).length
   var contact_time := float(_metadata.contacts.get(_active_clip,.4))
   var time := Sampler.sample(_phase,tick-_phase_start,_phase_duration,length,contact_time)
   _player.speed_scale=0.0
   _player.seek(time,true)
   _apply_blend(delta)
  return
 _active_clip=""
 _active_move=&""
 var speed := Vector2(local_velocity.x,local_velocity.z).length()
 var clip := "Aether_Guard" if combat.guarding and not hunt_finished and _role=="sword_and_shield" else "Aether_Ready"
 if speed>.15:
  var direction := "Run"
  if absf(local_velocity.x)>absf(local_velocity.z)*1.2:direction="Run_Left" if local_velocity.x<0 else "Run_Right"
  elif local_velocity.z>.15:direction="Run_Back"
  elif speed<2.4:direction="Walk"
  clip="Aether_"+("Guard_" if combat.guarding and not hunt_finished and _role=="sword_and_shield" else "")+direction
  var nominal := float(_metadata.locomotion_mps.get(clip,2.5))*maxf(model_scale,.001)
  locomotion_rate=clampf(speed/nominal,0.0,3.5)
 else:locomotion_rate=1.0
 if _ensure_clip(clip,.12,_restart_pending):
  _restart_pending=false
  _player.speed_scale=1.0
  _player.advance(delta*locomotion_rate)
  _apply_blend(delta)

func _sample_once(clip: String, time: float, delta: float, blend: float) -> void:
 if not _ensure_clip(clip,blend,_restart_pending):return
 _restart_pending=false
 var length: float=_player.get_animation(_clips[clip]).length
 _player.speed_scale=0.0
 _player.seek(clampf(time,0.0,length),true)
 _apply_blend(delta)

func _ensure_clip(clip: String, blend: float, restart: bool) -> bool:
 if not _clips.has(clip):return false
 if playing!=clip or restart:
  _blend_from.clear()
  if playing!="" and blend>0 and _skeleton!=null:
   for bone in _skeleton.get_bone_count():_blend_from.append(_skeleton.get_bone_pose(bone))
   _blend_age=0.0
   _blend_duration=blend
  playing=clip
  _player.play(_clips[clip],0.0)
 return true

func _apply_blend(delta: float) -> void:
 if _blend_from.is_empty():return
 _blend_age+=maxf(0.0,delta)
 var weight := smoothstep(0.0,_blend_duration,_blend_age)
 for bone in _skeleton.get_bone_count():_skeleton.set_bone_pose(bone,_blend_from[bone].interpolate_with(_skeleton.get_bone_pose(bone),weight))
 _skeleton.force_update_all_bone_transforms()
 if _blend_age>=_blend_duration:_blend_from.clear()
