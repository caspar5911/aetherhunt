# ADR 0004 — P1 Bulwark Slam landing and charge tuning

Status: implemented for the local P1 prototype | Date: 2026-12-01

## Decisions

- Implement the existing GDD's five-second area shield, including living allies inside the landing circle. Do not shield downed hunters or stack shield amounts. This is simulation coverage, not a claim of implemented multiplayer.
- Ultimate damage and ultimate-triggered part breaks never refill its own gauge. Ordinary hits, perfect dodges/guards and non-ultimate breaks still charge it.
- A leap can vault the hunted monster. Solid scenery and the arena wall remain barriers. Sweep the hunter's capsule while excluding the hunted monster; then pull an occupied destination back to open ground. Preview and cast share this calculation. Ignore the monster's body collider during the leap and restore collision on landing. Stop residual dash movement on landing and clear a prior dodge when the leap starts.
- Preserve actions already underway across an input reset, but clear unfinished gestures and both client and simulation queues. A canceled OS touch event is cancellation, never a cast.
- Set Aether gain from ordinary damage to 0.05 per damage (from the unfinished implementation's 0.08); retain 15 per perfect defense and ordinary part break. The original five-seed run after adding the ultimate let careless bots win seeds 11 and 2026. This tuning restores the existing lose/win bot gate without increasing monster damage; its effect must still be judged by people on phones.

## Alternatives and limits

Keeping the ground dash made the advertised landing wrong when crossing the monster. Ignoring all collisions would allow wall escapes and landings in rocks. Full airborne 3D physics adds a larger movement change than P1 needs; the chosen policy reuses the existing body movement and confines the exception to one known monster.

Moving obstacles can change after a cast. Automated regressions cover the current static arena, a paused monster and scenery; real moving-fight cases remain in the phone checklist. If the world becomes more complex at P2, revisit destination revalidation and the collision policy. From P3 the server must compute and validate movement and landings against its own world; the local adapter's capsule query is not online authority.
