# P1 physical Android playtest

Status: prepared, not performed. P0-09, P0-10 and P1-10 require a real Android phone and owner feedback. Automated touch events and desktop software rendering do not complete these tasks.

## Install

Use the APK from this worktree: `build/android/aetherhunt-debug.apk`. Copy it to the phone and open it, allowing installation from that source, or use your existing ADB connection:
```bash
adb devices
adb install -r build/android/aetherhunt-debug.apk
```
The package is `org.aetherhunt.game`, arm64-v8a, debug signed. This is a private local development build. Do not submit it to a store or expose a development server.

## Test a fight

1. Move, hold Attack to approach, and release it. Confirm movement and attack stop as expected. Try moving and attacking with two fingers.
2. Tap Cleave, then drag it in different directions. Its blue shape must match the attack. Drag to Cancel: it must spend no cooldown.
3. Dodge a warning, hold Guard, and try perfect defenses. Note whether the 0.15-second timing window feels achievable on the phone.
4. Fill the ultimate naturally. Check that its ready glow is obvious. Tap it, then charge it again and aim it with different drag lengths. Check the leap, slam, shield feedback and five-second shield duration.
5. Cancel an aimed ultimate. Aim again, switch apps, return and lift the old finger: there must be no cast. Confirm a new joystick finger and a new aim work immediately.
6. Aim over the monster, into scenery and near the clearing boundary. The landing circle must show a reachable position; note any disagreement during a moving-monster fight.
7. Get knocked out, return to camp, finish or fail the hunt and select Hunt again. There must be no stuck movement, attacks or old charge carried into a new hunt.
8. Play repeated hunts for 20 minutes. Record heat, crashes and visible FPS changes. The displayed FPS alone is not a p95 frame-time benchmark.

## Record each device and tester

| Field | Actual observation |
|---|---|
| Tester/date | Pending |
| Phone / Android version / screen resolution | Pending |
| APK SHA-256 (from TEST_REPORT_P1.md) | Pending |
| Renderer actually used (Mobile or Compatibility fallback) | Pending |
| First-fight result / time / faints | Pending |
| Touch, aim/cancel, dodge/guard and ultimate feel | Pending |
| Telegraph and HUD readability | Pending |
| FPS at start / after 20 minutes; heat | Pending |
| Crash, stuck input or landing mismatch | Pending |
| Want another hunt? Why / why not? | Pending |

P1-10 asks for 3–5 testers who want to fight again. Record failures as well as successes. Renderer selection remains provisional until Mobile and Compatibility are compared on target hardware. A separate Compatibility build can be made in an isolated branch for that comparison; do not change the pinned default based on desktop software rendering.
