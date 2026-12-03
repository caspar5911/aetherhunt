extends RefCounted

## Pure, deterministic sampler mapping elapsed ticks to normalized clip time.
## No Nodes, no IO, no side effects.

const PHASE_WINDUP := &"windup"
const PHASE_DASH := &"dash"
const PHASE_RECOVER := &"recover"


static func sample(phase: StringName, elapsed_ticks: int, duration_ticks: int, clip_length: float, contact_time: float) -> float:
	# --- Validate inputs ---
	if not _is_finite(clip_length) or clip_length < 0.0:
		return 0.0
	if not _is_finite(contact_time) or contact_time < 0.0:
		return 0.0
	if duration_ticks <= 0:
		return 0.0
	if phase != PHASE_WINDUP and phase != PHASE_DASH and phase != PHASE_RECOVER:
		return 0.0

	# --- Clamp contact_time to clip_length ---
	var contact: float = minf(contact_time, clip_length)

	# --- Clamp elapsed progress to 0..1 ---
	var t := float(elapsed_ticks) / float(duration_ticks)
	if t < 0.0:
		t = 0.0
	elif t > 1.0:
		t = 1.0

	# --- Map phase to clip segment ---
	match phase:
		PHASE_WINDUP, PHASE_DASH:
			# Anticipation segment: [0, contact]
			return t * contact
		PHASE_RECOVER:
			# Recovery segment: [contact, clip_length]
			# Exact elapsed 0 must equal clamped contact_time (damage tick).
			return contact + t * (clip_length - contact)

	# Unreachable given validation, but keep finite guarantee.
	return 0.0


static func _is_finite(v: float) -> bool:
	return not (is_nan(v) or is_inf(v))
