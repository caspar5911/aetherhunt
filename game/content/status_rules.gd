extends RefCounted
## Immutable status definitions. Counts, deadlines and meters belong to each monster.
const DATA := {
	burn={duration=360, threshold=100.0, resistance=1.4, control=false},
	chill={duration=240, threshold=100.0, resistance=1.4, control=true},
	stun={duration=360, threshold=100.0, resistance=1.4, control=true},
	topple={duration=420, threshold=100.0, resistance=1.4, control=true},
}
