extends RefCounted
## Deterministic screenshot window and silent audio cleanup; never used by game scenes.
static func prepare(window: Window, dimensions: Vector2i) -> void:
	window.min_size=dimensions
	window.max_size=dimensions
	window.unresizable=true
	window.size=dimensions
	var sound := window.get_node_or_null("SoundBank")
	if sound != null:
		sound.enabled=false
		for child in sound.get_children():
			if child is AudioStreamPlayer:
				child.stop()
				child.stream=null
