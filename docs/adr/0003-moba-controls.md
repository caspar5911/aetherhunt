# ADR 0003: MOBA controls (auto-target, fixed camera, drag-to-aim)
Status: **Accepted** (2026-12-01) | Supersedes the lock-on part of MASTER_PLAN §4 and GDD §2

## Context
The owner played the first P1 build and said it was not what they expected: it should play like the big mobile MOBAs,
with the monster targeted automatically, skills aimed by dragging, and bigger buttons. The first build had a lock-on
button, a camera that turned to look past the hunter at the monster, tap-only skills and small buttons (the attack
button was about 13% of the screen height).

## Decision
- **Auto-target:** the hunted monster is the target from the start. No lock-on button.
- **Fixed camera angle** (never turns). A turning camera rotates the meaning of the stick and of a drag under the
  thumb; a fixed one keeps "up" as "up". It still frames the monster and pulls back for size and distance.
- **Attack:** hold to keep attacking; out of reach the hunter walks in by itself (client side); the stick always
  takes over. The rules only swing when the monster is within reach (no swings at thin air while held).
- **Skills:** tap = assisted cast; press-drag-release = aimed cast, with the real hitbox drawn on the ground (the same
  shape function the rules strike with); release over ✕ = cancel, no cooldown spent. The aim travels in the input as a
  world direction, so the future server receives the same thing.
- **Thumb-sized buttons:** attack about 24% of the screen height (about 17 mm on a phone), skills about two thirds of
  that; checked by the smoke test (on screen, no overlaps, attack big enough).
- The hunter faces where it runs, the monster while guarding; attacks turn it through the rules.

## Alternatives
- **Keep the lock-on camera** (as in console hunting games): rejected by the owner's playtest; also fights drag-aim.
- **Twin-stick aiming** (right stick always aims): no room on a phone next to the skill buttons, and less readable.
- **Auto-attack without holding:** removes too much agency from a fight built on reading telegraphs.

## Consequences
- Big monsters can sit at the bottom of the screen under the buttons when the hunter is north of them; the camera
  pull-back helps; revisit with device playtests (a slight lean of the focus towards the monster may be needed).
- Part targeting (aiming at a specific part) is now done by positioning and drag-aim rather than a lock-on switch.
- Gamepad: skills use assisted aim for now (no right-stick aiming).
