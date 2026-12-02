extends Node
## Every sound in the hunt: a small bank of original, procedurally generated WAVs
## (tools/make_sfx.py), each with its own pooled player so sounds can overlap. The headless
## build plays through the Dummy driver, so this stays silent but must never error there.

const NAMES: Array[String] = ["swing", "hit", "break", "perfect", "hurt", "guard", "dodge",
	"ult", "pickup", "rare", "won", "lost", "click", "roar"]
## How loud each sound plays, in dB (the bank's mix: the uglier the sound, the quieter).
const LEVELS := {"swing": -14.0, "hit": -8.0, "break": -7.0, "perfect": -9.0, "hurt": -8.0,
	"guard": -12.0, "dodge": -14.0, "ult": -6.0, "pickup": -10.0, "rare": -7.0,
	"won": -6.0, "lost": -6.0, "click": -12.0, "roar": -9.0}
## The looping bed: forest ambience and a slow pad loop, both original (tools/make_sfx.py).
const LOOPS := {"ambience": -16.0, "music": -12.0}

var _streams := {}
var _players := {}
var enabled := true


func _ready() -> void:
	for n in NAMES:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
		var p := AudioStreamPlayer.new()
		p.name = n
		p.volume_db = float(LEVELS.get(n, -10.0))
		p.max_polyphony = 3 # (a rapid chain must not cut its own hits off)
		add_child(p)
		_players[n] = p
	for n in LOOPS:
		var path := "res://assets/audio/%s.wav" % n
		var p := AudioStreamPlayer.new()
		p.name = n
		p.volume_db = float(LOOPS[n])
		if ResourceLoader.exists(path):
			var stream: AudioStreamWAV = load(path)
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD # (loop is a stream setting, not the player's)
			stream.loop_begin = 0
			stream.loop_end = stream.data.size() / 2 # (16-bit mono: two bytes per frame)
			_streams[n] = stream
			p.stream = stream
		add_child(p)
		_players[n] = p
		# (headless runs cannot hear anything and leak playback objects at exit: start the bed only where
		# there is a real audio device; the smoke test checks the configuration instead)
		if is_inside_tree() and DisplayServer.get_name() != "headless":
			p.play()


## One loudness for the whole bank (a settings slider calls this, 0..1; 0 mutes).
func set_volume(v: float) -> void:
	AudioServer.set_bus_mute(0, v <= 0.0) # (Master; mute at 0 instead of -inf dB)
	if v > 0.0:
		AudioServer.set_bus_volume_linear(0, v)


func _exit_tree() -> void:
	# (stop before the audio server lets go of the players: a clean exit, no leaked playbacks)
	for p in _players.values():
		(p as AudioStreamPlayer).stop()


## Fire and forget: plays `name` with a little pitch variation so repeats don't sound machine-made.
func play(name: String, pitch_jitter: float = 0.06) -> void:
	if not enabled or not is_inside_tree() or not _players.has(name) or _streams.get(name) == null:
		return
	var p: AudioStreamPlayer = _players[name]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()


func has_stream(name: String) -> bool:
	return _streams.get(name) != null


## Is the looping bed actually playing? (the headless Dummy driver plays silently but does run)
func is_looping(name: String) -> bool:
	return _players.has(name) and (_players[name] as AudioStreamPlayer).playing
