# Feel study: what makes mobile-MOBA combat feel good

Updated: 2026-12-02 · Branch `claude/mechanics-foundation` line · **Clean-room note: every number below comes
from public knowledge (observation of gameplay videos, patch notes and wikis, and general game-feel practice).
Nothing was decompiled, extracted or copied from Mobile Legends or any commercial game; no art, names, sounds
or UI from any commercial game is referenced.** Specific engine values are unobservable anyway; the targets are
ranges that the genre has converged on, cross-checked against general game-feel literature.

---

## 1. Method
Watch high-level mobile-MOBA gameplay at 0.25× speed and count frames. A 60 fps recording gives ~16.7 ms per
frame; one frame ≈ 1 tick of Aetherhunt's 60 Hz simulation, so numbers transfer directly. For each topic below:
what good feels like, why it feels that way, and a concrete target range. Section 2 compares these targets with
Aetherhunt's current values; the gaps drive the improvements in section 3.

---

## 2. What makes MOBA combat feel good (observed behaviour, with target ranges)

### 2.1 Joystick: dead zone and response curve
**Why it matters.** The stick is touched thousands of times per match. Two failure modes: drift (the hunter
creeps while the thumb rests) and mush (a long distance of travel that does almost nothing before full speed).
Good MOBA sticks feel "attached to the thumb": nothing below the dead zone, then near-linear response with a
gentle ramp, full tilt reached by about 70–80% of the travel so the last bit of travel is forgiving, not lost.

**Targets (original, from observation and practice):**
| Item | Target range |
|---|---|
| Dead zone radius | 12–18% of stick radius (smaller on direct-touch floating sticks than on physical pads) |
| Response curve | Near-linear with a slight ease-in; full output by 75–90% of travel |
| Floating (dynamic) stick | Base follows the thumb so the stick can never "run out of travel" at the rim |
| Re-centre | Release → velocity drops toward zero within ~60–100 ms (a slide, not a stop and not a glide) |
| Inner ramp | Never a hard cut from 0 to full inside the dead zone edge (avoids a speed pop at the edge) |

### 2.2 Auto-target rules
**Why.** With no lock-on button, target choice must be invisible but correct. What the genre does:
- Target = nearest **visible** enemy by default, with slight **stick-direction preference** when several are
  within a similar distance (the hunter faces roughly where you push).
- Target is picked at **action time** (when you press), never re-picked mid-swing.
- Target lost (dead, out of range for long) → hunter keeps its facing; it does not spin.
- **Auto-face** on cast: a tap turns the hunter to the target if within assist range (typically ~7–10 m at MOBA
  scale); beyond that, the cast goes where the hunter faces.

**Targets:** nearest-target with small stick bias; pick at press time; assist range 6–10 m; facing never snaps
after a swing has started; no re-facing while winding up.

### 2.3 Tap vs drag-to-aim
**Why.** A tap must be instant and reliable; a drag must be readable and forgiving. Observed rules:
- Tap (no drag, or a tiny drag) = assisted cast at the target. Threshold: **18–30 px** of finger travel (at
  ~420 px/cm this is roughly 4–7 mm) — enough to not misread a wobbly tap as a drag.
- Drag = aim with the ground hitbox drawn. The aim direction should be **live** (updates while dragging) and the
  drawn shape is the real hitbox.
- Drag range is generous: full aim reached at **0.8–1.2× the skill button's radius from centre**, not at the
  screen edge.
- **Release = cast.** No extra confirmation. Release over the ✕ = cancel, no cooldown.
- **Cancel spot** is generous (≥ 0.8× the attack button's diameter) and placed above the skill row, inside
  comfortable thumb reach.
- **Cancel-without-cooldown** must also hold when the OS steals the touch (a phone call, a notification shade):
  an OS-canceled touch never casts and never spends anything.

### 2.4 Attack button: hold to chain, walking in
**Why.** The single most-pressed button. Observed MOBA behaviour: hold = repeat basic attacks; if the target is
out of reach the character walks toward it and starts swinging as soon as it connects. The player never has to
tap-tap-tap to walk up to a monster.
- Attack button diameter: **22–26% of the short screen edge** (~17 mm on a 6.5" phone).
- Skill buttons: **60–70% of the attack button**.
- Walk-in speed should not feel slower than running (it *is* running; the press just queues the swing).
- Held attack repeats at the chain's natural rhythm with **no dead gap** between chain steps when queued
  (buffered) during recovery.

### 2.5 Skill wind-up, recovery, cancels
**Why.** Wind-up is anticipation (readable), recovery is punishment (fair), and cancels are expression
(skill). MOBA-feel numbers, observed and from general practice:
| Item | Target range |
|---|---|
| Basic-attack wind-up | 0.08–0.15 s (2–9 ticks at 60 Hz) — feels instant but not teleporty |
| Basic-attack recovery | 0.18–0.30 s; shorter on later chain steps for light weapons |
| Skill wind-up | 0.15–0.35 s for point-blank skills; longer for big ones (0.3–0.6 s) |
| Skill recovery | 0.25–0.40 s |
| Chain buffer window | A press during recovery queues the next step; buffered input expires after 0.4–0.8 s |
| Dodge-cancel | Recovery is dodge-cancelable from its first frames (the commitment is the wind-up, not the tail) |
| Flinch on being hit | 0.25–0.4 s (long enough to be punished, short enough to not feel cheated) |
| Cast while turning | Cast snaps facing **at press time** (the game does not wait for the body to turn) |

### 2.6 Cooldown pacing
**Why.** Cooldowns set the combat rhythm. Observed genre norms for basic-damage skills: 4–8 s (skill 1), 7–10 s
(skill 2), ults 45–90 s equivalent. What matters for feel is the **ratio**: with 5 s and 8 s CDs and ~1.5 s
between swings, every ~2 swings one skill is back. If both skills come back at once every time, the game becomes
rotation-memory; staggered returns feel livelier. CDR/casting-speed effects should be **multiplicative**, shown
on the button.

**Targets:** skill 1: 4–6 s; skill 2: 7–10 s; a full-gauge ult roughly every 35–55 s of active fighting; the
two skills' CDs deliberately different lengths.

### 2.7 Movement speed
**Why.** Mobile MOBAs run 3.6–4.2 m/s equivalent (at ~1.6 m character height); a monster roughly 0.9–1.1× that.
The feel-critical numbers are ratios:
| Item | Target range |
|---|---|
| Hunter run speed | 5.0–6.0 m/s (Aetherhunt scale: characters ~2 m tall on screen) |
| Monster walk/chase | 0.85–1.05× hunter run speed while hunting |
| Walk-in-to-attack | = run speed, not slower |
| Dodge distance | 3.5–4.5 m; dodge duration 0.20–0.28 s |
| Dodge recharge | 1.0–1.5 s per charge (2 charges) |
| Dodge i-frames | 0.15–0.25 s |

### 2.8 Hit-stop
**Why.** Hit-stop (a 1–8 frame freeze of both bodies at the moment of impact) is the cheapest, most reliable
impact amplifier. Observed: light hits ~2–4 frames, medium 4–6, heavy (ult) 8–12 frames; the same hit-stop is
applied to attacker and victim, and **the camera does not stop** — only the bodies and their animation. Too
long (>200 ms) reads as lag; too short (<30 ms) does not register.
**Targets:** light hit 40–70 ms both bodies; heavy/ult 90–140 ms; part-break 100–150 ms. Camera must never
freeze with the bodies.

### 2.9 Screen shake
**Only on the camera, never on the world** (never moving the hunter's body). Strong events only: being hit,
part break, monster slam, ult landing. Per-event amplitude ranges: light 0.02–0.05 of screen height, medium
0.05–0.12, big 0.12–0.25; decay to zero in 0.2–0.4 s; **a setting from 0 (off) to 1**, default 0.8–1.0.
Random direction each frame (the classic shake look), never a smooth sine.

### 2.10 Damage numbers
**Observed style:** white or gold, **billboarded, no depth test**, pop up and float up over 0.5–0.8 s, scale pop
(scale ~1.0→1.15→1.0 over 0.1 s) on spawn, gold/oversized for weak-point and crit hits, small grey for blocked
damage, staggered vertical offsets so simultaneous hits stack readably. Large outline (8–14 px at 48 px font).
Crit/weak-point numbers are 20–35% larger than normal.

### 2.11 Button layout
- Attack: bottom-right, centre ~0.72 × attack-diameter in from the corner; skills in an arc around it,
  ~1.0–1.8 diameters from the corner; dodge/guard further left at ~2.4–3.0 diameters; all within a
  **thumb-arc sweep** of ~70° from bottom-right.
- Cancel ✕ above the skill row (not between two skill buttons where a slipped thumb can hit a skill).
- Cool-down rings: radial sweep + darkened face; when ready again, a **quick pulse or flash** so the player
  notices without looking.
- The ULT button pulses when the gauge is full (Aetherhunt already does this well).
- The resting joystick hint at the left, faint (≤ 25% alpha), showing where the thumb goes.

---

## 3. Gap analysis vs Aetherhunt today

Files: `game/content/*.gd`, `game/client/input/controls.gd`, `game/client/ui/touch_controls.gd`,
`game/client/fx/combat_fx.gd`, `game/simulation/steering.gd`, `game/simulation/hunter_combat.gd`,
`game/client/hunt/hunt_controller.gd`, `game/client/hunter/hunter.gd`.

| # | Topic | Study target | Aetherhunt today | Gap |
|---|---|---|---|---|
| 1 | Joystick response | Near-linear, full speed by 75–90% travel, no speed pop at dead-zone edge | `Steering.dead_zone(v, 0.15)` in `simulation/steering.gd`: hard cut — 0 below 0.15, then (l−0.15)/0.85, so full speed only at l=1.0 and a speed pop right at the edge. `Controls.get_move()` (`client/input/controls.gd`) applies the dead zone to the gamepad vector only: the touch stick (`touch_move`) writes straight through with **no** dead zone. | **Big**: touch drift moves the hunter, and the speed jumps at the dead-zone edge. |
| 2 | Tap-vs-drag threshold | 18–30 px, same on every device | `DRAG_DEADZONE = 22.0` px, fixed | OK in range; not resolution-scaled (22 px is ~5% of a 720p short edge but ~2.5% at 1440p). Minor: scale with screen height. |
| 3 | Drag reach for full aim | 0.8–1.2× button radius | full aim at `_unit() * 1.1` | OK. |
| 4 | Cancel spot | ≥0.8× attack diameter, above the skill row | `CANCEL = [(-1.0, -2.75), 0.62]` → diameter 0.62u vs ATTACK 1.0u | Slightly small (0.62× vs ≥0.8×); also it sits 2.75u above the bottom-right corner, which is above the skill row — fine. **Improve: 0.8.** |
| 5 | Auto-face on cast | Face the target at press time | Implemented (`hunt_sim.gd` face events; ASSIST_RANGE 8 m) | OK. |
| 6 | Basic wind-up | 0.08–0.15 s | 0.12 s | OK. |
| 7 | Basic recovery | 0.18–0.30 s | 0.22 / 0.22 / 0.38 s | OK; the finisher's 0.38 s is slightly above the range but acceptable for a heavy third step. |
# Gap analysis vs Aetherhunt today (continued)

| # | Topic | Study target | Aetherhunt today | Gap |
|---|---|---|---|---|
| 8 | Input buffering (mashing attack) | A press during wind-up or recovery queues the next step; buffer expires after 0.4–0.8 s | Pressing during recovery queues the next chain step (`hunter_combat.gd` step: `queued = a`), and it fires the moment the chain returns to idle. But a press during **wind-up is dropped** (the action loop only starts from idle or queues from recover), so mashing attack loses every tap that lands mid-swing | **Fix: a tap during a chain wind-up also queues the next step, with a 0.5 s buffer window so a queued press can never linger.** |
| 9 | Dodge-cancel recovery | Recovery dodge-cancelable | Already dodge-cancelable (`_try_dodge` cancels recover) | OK |
| 10 | Flinch on hit | 0.25–0.4 s | 0.35 s | OK |
| 11 | Skill CDs | 4–6 s / 7–10 s | Cleave 5.0 s, Shield Charge 9.0 s | OK. |
| 12 | Dodge numbers | 3.5–4.5 m, 0.20–0.28 s, 2 charges, recharge 1.0–1.5 s, i-frames 0.15–0.25 s | 4.0 m, 0.24 s, 2 charges, 1.2 s recharge, i-frames 0.2 s | OK (all in range) |
| 13 | Hit-stop | light 40–70 ms, heavy 90–140 ms, part-break 100–150 ms | part_hit: 45/60 ms; part_broken: 90/120 ms; ult 120/160 ms | Mostly OK; part-break is just under the 100–150 ms target on the hunter side (90 ms); ult's 160 ms on the monster is above the 90–140 ms target (a long freeze reads as lag). Nudge: part-break 90→100 ms hunter / 120→110 ms monster; ult 120/160→110/130 ms. |
| 14 | Screen shake | light 0.02–0.05, medium 0.05–0.12, big 0.12–0.25, decay 0.2–0.4 s, random direction, clamp | `_add_shake` amounts 0.05 (hit), 0.25 (break), 0.35 (hurt), 0.6 (ult) clamped to 0.6, decay 2.5/s → 0.24–0.4 s, random each frame | Amplitude cap 0.6 exceeds the 0.25 target → a very big ult shake; decay at 2.5/s is slightly fast. **Improve: cap 0.35, decay ~3.0/s, and scale to screen fraction semantics.** |
| 15 | Damage numbers | pop-scale on spawn, weak-point 20–35% larger, small grey for blocked, float up 0.5–0.8 s | 48/64 px, float 0.6 s, gold vs white, no spawn pop, no blocked-small style (guarded shows sparks only) | **Improve: spawn pop (1.0→1.15→1.0 over 0.1 s), guarded damage as small grey numbers.** |
| 16 | Skill-ready flash | Quick pulse/flash when a skill comes off cooldown | None (the ring just completes) | **Improve: a brief rim flash when readiness crosses 1.0.** |
| 17 | Walk-in speed | = run speed | approach uses `run_speed` | OK. |
| 18 | Attack/skill button sizes | attack 22–26% short edge, skills 60–70% | unit = 24% (clamped 110–260 px); skills 0.66u, ULT 0.7u, dodge 0.6u, guard 0.56u | OK. |
| 19 | Stick base follows the thumb | Base follows so travel never runs out | Implemented (base re-centres at 1.6× radius) | OK. |
| 20 | Release-to-stop | velocity eases to 0 in ~60–100 ms | acceleration 40 m/s² → 5.5/40 ≈ 0.14 s | Slightly slow-ish but fine; lower priority. |
| 21 | Cooldown ring readability | radial sweep + dark face + ready flash | ring + dark face, no ready flash | see #16 |
| 22 | Stick filtering on touch | dead zone applied to touch stick too | touch stick has **no** dead zone | **Fix together with #1.** |

## 4. The improvements to implement (highest feel-per-risk first)

1. **Stick response curve (#1, #22)** — a filtered floating stick: dead zone with a smooth ramp (no speed pop),
   full output by ~85% travel, dead zone applied to the touch stick as well as the pad, and full tilt reached
   before the rim. Deterministic, pure function in `steering.gd`, unit-testable.
2. **Mash-friendly buffering (#8)** — a tap during a chain wind-up queues the next swing (taps during recovery
   already do), and any queued press expires after 0.5 s so it can never linger. Pure rule in
   `hunter_combat.gd`, unit-testable.
3. **Feel polish on the client only (no rule changes):**
   - Cancel spot 0.62→0.8 units.
   - DRAG_DEADZONE scales with screen height (≈3% of min dimension, clamped 14–40 px).
   - Hit-stop retune (part-break 100/110 ms; ult 110/130 ms).
   - Shake cap 0.6→0.35, decay 2.5→3.0/s.
   - Damage-number spawn pop; guarded hits show small grey numbers.
   - Skill-ready rim flash when readiness crosses 1.0.
4. **Skill-ready flash** (part of 3, listed separately for the report).

All client-only changes are presentation; the only rule change is the chain-buffer expiry, which gets unit
tests (RED→GREEN). Stick curve lives in `steering.gd` (pure, deterministic) with unit tests.

## 5. How to test on a phone
1. `tools/check.sh --export` builds `build/android/aetherhunt-debug.apk`.
2. `adb install -r build/android/aetherhunt-debug.apk` (or copy the APK to the phone and install).
3. Stick: rest the thumb in the left half; the hunter must not creep. Tilt slowly: speed ramps smoothly, no pop
   at any point. Full tilt ≈ 85% of travel; the stick never "runs out" at the rim (base follows).
4. Chain buffering: tap attack, then tap again during the swing (wind-up or recovery) — the next swing plays;
   mashing never drops taps.
5. Cancel: press-drag a skill, release over the ✕ — nothing casts and no cooldown starts. The ✕ is easier to
   hit now (bigger).
6. Hit-stop and shake: land a Cleave on the Bristleback — the freeze is noticeable but not laggy; part breaks
   and the ult feel punchy, with the camera shaking but the world steady.
7. Ready flash: throw a Cleave, watch the button — a quick rim flash the moment it comes back.
