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


## Fire and forget: plays `name` with a little pitch variation so repeats don't sound machine-made.
func play(name: String, pitch_jitter: float = 0.06) -> void:
	if not enabled or not _players.has(name) or _streams.get(name) == null:
		return
	var p: AudioStreamPlayer = _players[name]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()


func has_stream(name: String) -> bool:
	return _streams.get(name) != null
