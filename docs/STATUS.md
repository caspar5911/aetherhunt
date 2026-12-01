# Status
Updated: 2026-12-01 | Milestone: **P0 Foundation: done (device check pending)** → starting P1

## What exists and was actually verified
- Godot 4.7.2-stable project in `game/`; imports headless with no errors.
- Input layer, touch controls (floating joystick + MOBA button arc), hunter movement and two-charge dodge, hunt camera
  with lock-on, greybox Emerald Forest clearing, a boar-shaped Bristleback stand-in.
- **Unit tests: 5 passed, 0 failed.** **Smoke test: 24 checks passed, 0 failed** (movement, facing, dodges and refusal,
  recharge, lock-on and release, boundary in 4 directions, all touch buttons on screen, no stuck inputs).
- **Web debug build** renders in headless Chrome (software WebGL, Compatibility renderer): screenshots checked by eye
  (colours, shadows, joystick, button arc, lock-on ring). First attempt was washed out and the touch buttons were
  off screen; both fixed and the buttons are now covered by the smoke test.
- **Android debug APK** built: `build/android/aetherhunt-debug.apk` (about 28 MB, arm64-v8a, target SDK 36), signed
  (APK signature schemes v2 and v3 verified by apksigner).
- CI workflow added (runs import, unit tests and smoke test on GitHub).

## Not verified yet
- **On a real phone:** install, touch feel, FPS and heat (P0-09, P0-10). Emulator or browser results are not device
  results.
- The Mobile renderer's look (the browser check uses Compatibility).

## Blockers
None. The owner's phone test is needed for P0-09/P0-10.

## Next
P1: the combat simulation core, then the Bristleback and the Sword and Shield kit (BACKLOG P1-01 … P1-08).
