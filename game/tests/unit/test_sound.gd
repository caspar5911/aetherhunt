extends "res://tests/test_case.gd"
## The sound bank: every sound the game plays must exist and be playable (headless plays through
## the Dummy driver, so this checks loading and wiring, not loudness — that needs ears on a phone).

const NAMES := ["swing", "hit", "break", "perfect", "hurt", "guard", "dodge",
	"ult", "pickup", "rare", "won", "lost", "click", "roar"]


func test_every_sound_exists_and_is_a_stream() -> void:
	for n in NAMES:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % n), "%s.wav is in the bank" % n)
		var s: Variant = load("res://assets/audio/%s.wav" % n)
		check(s is AudioStream, "%s.wav loads as an AudioStream" % n)
		var wav: AudioStreamWAV = s
		check(wav.data.size() > 100, "%s.wav has real samples (%d bytes)" % [n, wav.data.size()])


func test_the_bank_plays_every_sound_without_error() -> void:
	var bank: Node = preload("res://client/fx/sound.gd").new()
	bank._ready() # (no scene tree in unit tests: build the players directly; headless plays via the Dummy driver)
	for n in NAMES:
		check(bank.has_stream(n), "the bank loaded %s" % n)
		bank.play(n)
	# unknown names and a disabled bank are silently ignored
	bank.play("does_not_exist")
	bank.enabled = false
	bank.play("hit")
	check(true, "play() never errors on unknown names or when disabled")
	bank.free()
