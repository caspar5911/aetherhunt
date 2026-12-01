# Status
Updated: 2026-12-01 | Milestone: **P1 Big-monster slice: built and bot-tested; device playtest pending**

## What exists and was actually verified
### P0 (foundation)
- Godot 4.7.2-stable project; input layer (touch, keys, gamepad); floating joystick + MOBA button arc; hunter
  movement; camera (lock-on in P0, replaced by auto-target in P1-11); greybox Emerald Forest clearing; Android debug APK (arm64, target SDK 36, signed and
  verified); web build for visual checks; CI.

### P1 (Sword and Shield vs the Bristleback)
- **Combat simulation** (pure rules, fixed 60 Hz tick, seeded): hit zones on five parts, tusk and mane breaks,
  stagger (threshold grows), rage (faster, Triple Charge then exhausted), death; Charge (locks direction, no homing),
  Tusk Sweep (shorter with broken tusks), Stomp; a calm opening (grazes until you come within 11 m or hit it).
- **Sword and Shield:** 3-hit chain, Cleave, Shield Charge, guard, perfect guard (Resolve), two-charge dodge with
  i-frames and perfect dodge, flinch, downed → back to camp, 3 faints.
- **Shown:** greybox Bristleback posing per state, ground warnings that fill up during each wind-up, hit feedback
  (numbers, sparks, part-break banners, hit-stop, shake, red flash), HUD (monster bar with rage, hunter health,
  Resolve, faints, end screen with time and parts broken, Hunt again), cooldown rings on the buttons.
- **MOBA controls (owner feedback, ADR 0003):** auto-target (no LOCK button), fixed camera, hold ATTACK to keep
  attacking (walks in when out of reach), skills tap = assisted / drag = aim with a blue ground shape from the real
  hitbox / ✕ = cancel, thumb-sized buttons (ATTACK about 24% of the screen height), ULT dimmed until built.
- **Tests:** unit tests **19 passed**; smoke test **56 checks passed** (movement, dodges, auto-target, boundary,
  buttons on screen / not overlapping / big enough on a 1280×720 screen, strikes, cooldowns, HUD; through real touch events: a Cleave
  dragged right strikes right, cancel spends nothing, holding ATTACK walks in 9.2 → 3.1 m and swings 7 times, the
  camera never turns; telegraph before every hit; no stuck inputs).
- **Bot playtests (5 seeds, with the MOBA controls):** the **careless bot (holds ATTACK, never dodges) lost every
  time** (3 faints at 78–79 s, Cleave 9 times a fight); the **skilled bot (reads telegraphs, drag-aims Shield Charge) won every time** in
  103–152 s with no hits taken. Balance from the first bot run: Bristleback HP 2400 → 3000, damage +20–25%.
  The bots run about 20× faster than real time; one seed runs in `tools/check.sh` and CI.
- **Browser check** (software rendering): the fight renders; telegraph arc, target ring, HUD and cooldown rings
  seen; after the MOBA change: the new button layout, the blue Cleave aim and the red ✕ cancel state seen. It showed
  three problems, fixed (the aim shape showed while knocked out): the monster charged while the game was still loading (now the calm opening)
  and trees hid the hunter near the edge (the camera now stays inside the tree line).

## Not verified yet
- **On a real phone:** touch feel, the 0.15 s perfect-dodge and perfect-guard windows (touch latency may need wider
  windows: they are data in `content/sword_and_shield.gd`), readability of telegraphs, FPS and heat (P0-09/10, P1-10).
- The Mobile renderer's look; real animation (greybox boxes and procedural poses only).
- The ultimate (Bulwark Slam, P1-09) is not built yet.

## Blockers
None. The owner's phone playtest is the gate for P1.

## Next
P1-09 (the ultimate), then P2 per BACKLOG once the owner's playtest says the fight is fun.
