extends "res://tests/test_case.gd"
## The sound bank: every sound the game plays must exist and be playable (headless plays through
## the Dummy driver, so this checks loading and wiring, not loudness — that needs ears on a phone).

const NAMES := ["swing", "hit", "break", "perfect", "hurt", "guard", "dodge",
	"ult", "pickup", "rare", "won", "lost", "click", "roar"]


func test_every_sound_exists_and_is_a_stream() -> void:
	for n in NAMES + ["ambience", "music"]:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % n), "%s.wav is in the bank" % n)
		var s: Variant = load("res://assets/audio/%s.wav" % n)
		check(s is AudioStream, "%s.wav loads as an AudioStream" % n)
		var wav: AudioStreamWAV = s
		check(wav.data.size() > 100, "%s.wav has real samples (%d bytes)" % [n, wav.data.size()])


func test_the_loops_loop_seamlessly() -> void:
	# (the loop is configured by the bank on its own stream instance: check it there)
	var bank: Node = preload("res://client/fx/sound.gd").new()
	bank._ready()
	for n in ["ambience", "music"]:
		var wav: AudioStreamWAV = bank._streams[n]
		var frames := wav.data.size() / 2 # (16-bit mono: two bytes per frame)
		check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s loops forward" % n)
		check_eq(int(wav.loop_end), int(frames), "%s loops over its whole length (%d frames)" % [n, frames])
		check((bank._players[n] as AudioStreamPlayer).stream == wav, "%s's player has the looping stream" % n)
	bank.free()


func test_the_bank_configures_its_players() -> void:
	# (the bank is built without a tree here: playback itself is checked by the smoke test, which runs a scene)
	var bank: Node = preload("res://client/fx/sound.gd").new()
	bank._ready()
	for n in NAMES:
		check(bank.has_stream(n), "the bank loaded %s" % n)
	# the volume control: 0 mutes the Master bus, values above 0 unmute it
	bank.set_volume(0.0)
	check(AudioServer.is_bus_mute(0), "volume 0 mutes")
	bank.set_volume(0.8)
	check(not AudioServer.is_bus_mute(0), "volume above 0 unmutes")
	check_near(AudioServer.get_bus_volume_linear(0), 0.8, 0.001, "the slider value reaches the bus")
	bank.free()
