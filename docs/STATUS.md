# Status
Updated: 2026-12-01 | Milestone: **P1 Big-monster slice: built and bot-tested; device playtest pending**

## What exists and was actually verified
### P0 (foundation)
- Godot 4.7.2-stable project; input layer (touch, keys, gamepad); floating joystick + MOBA button arc; hunter
  movement; lock-on camera; greybox Emerald Forest clearing; Android debug APK (arm64, target SDK 36, signed and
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
- **Tests:** unit tests **17 passed**; smoke test **33 checks passed** (movement, dodges, lock-on, boundary, touch
  layout, strikes damage the monster, cooldowns, HUD, telegraph before every hit, no stuck inputs).
- **Bot playtests (5 seeds):** the **careless bot (never dodges) lost every time** (3 faints at 70–80 s); the **skilled
  bot (reads telegraphs) won every time** in 130–175 s with no hits taken, breaking tusks and/or mane, 3 staggers.
  Balance changed to get there: Bristleback HP 2400 → 3000, damage +20–25% (the careless bot first won 2 of 3).
  The bots run about 20× faster than real time; one seed runs in `tools/check.sh` and CI.
- **Browser check** (software rendering): the fight renders; telegraph arc, lock-on ring, HUD and cooldown rings
  seen. It showed two problems, fixed: the monster charged while the game was still loading (now the calm opening)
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
