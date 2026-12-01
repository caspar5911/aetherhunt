---
name: aetherhunt-testing
description: >
  How to test Aetherhunt properly, the way its maintainers do: the full check script, unit tests, scene checks driven
  by real touch events, game-playing bots (careless must lose, skilled must win), rendered screenshots you actually
  look at (Godot captures and Playwright browser shots of the web build), and building and verifying the Android APK.
  Use after any change to Aetherhunt and before saying work is done or publishing a test build.
---

# Testing Aetherhunt

Golden rule: **report only what you actually ran and saw.** "Tests pass" means you ran them and read the output.
A screenshot counts only if you opened the image. A phone test counts only if it happened on a phone.

## 0. Setup (once)
- Godot **4.7.2** (the editor binary works headless). Commands below call it `godot`; set `GODOT=/path/to/godot`.
- Import the project after pulling or adding assets: `godot --headless --path game --import`
- Android builds also need JDK 17, the Android SDK (build-tools 35) and a debug keystore (see `docs/TOOLCHAIN.md`).

## 1. The full check (always, before "done")
```
GODOT=/path/to/godot tools/check.sh            # everything: import, unit, scenes, bots, network, saves
GODOT=/path/to/godot tools/check.sh --export   # plus the web build and the Android debug APK
```
Pass = it ends with `== all checks passed` and exit code 0. It prints only the last lines of each step; when a step
fails it prints that step's whole log (also in `build/logs/<step>.log`). Look for `FAIL`, `SCRIPT ERROR`, `ERROR:`.

## 2. Unit tests (rules)
`godot --headless --path game -s res://tests/run_tests.gd` → `N tests, 0 failed`.
- One file per area in `game/tests/unit/test_*.gd`, extending `res://tests/test_case.gd`; every `func test_*` runs.
- Use `check(cond, "what it means")` and `check_eq(a, b, "...")`. Write the test first, see it fail, then fix.
- Rules are deterministic (fixed 60 Hz tick, seeded RNG): step `HuntSim`/`MonsterSim`/`HunterCombat` directly with
  hand-made inputs; no nodes, no timers, no randomness without a seed.
- A script with a parse error makes the runner fail at once with `does not load`: read the error above it.

## 3. Scene checks (the real game, headless)
Each is a `SceneTree` script: `godot --headless --path game -s res://tests/<name>.gd` → `0 failed`.
smoke, p1_regressions, open_world, playable_content, progression_loop, progression_navigation, forest_rewards.
How they drive the game like a player:
- **Never call game functions to fake input.** Go through the `Controls` autoload: `Controls.press(&"attack")`,
  `Controls.release(...)`, `Controls.touch_move = Vector2(1, 0)` (the stick), `Controls.cast(&"skill_1", aim)`.
- **Real touches**: build `InputEventScreenTouch` / `InputEventScreenDrag` and send them with
  `root.push_input(event, true)`. (Headless Godot silently drops `Input.parse_input_event`.)
- **Phone-shaped screen**: `root.size = Vector2i(1280, 720)` before loading the scene (headless starts square).
- Wait in physics frames: `await physics_frame` (60 per simulated second). Headless frames run faster than real
  time, so anything measured in real milliseconds (e.g. the win screen's delay) needs a wall-clock wait:
  `Time.get_ticks_msec()`.
- Pause the monster for movement checks: `main.controller.sim.monster.paused = true`.
- Read results from the simulation (`main.controller.sim`, `sim.monster.hp`, events from
  `main.controller.sim_event`), never from what is drawn.

## 4. Bots (balance and stuck states)
```
godot --headless --fixed-fps 60 --path game -s res://tests/bot_hunt.gd -- seeds=7,11,42,99,2026
godot --headless --fixed-fps 60 --path game -s res://tests/bot_hunt.gd -- seeds=7,11,42,99,2026 world=emerald_forest
godot --headless --fixed-fps 60 --path game -s res://tests/bot_hunt.gd -- seeds=7 species=moss_golem
```
Two scripted players use only `Controls`: **careless** (holds ATTACK, never dodges) must LOSE; **skilled** (reads
telegraphs, dodges, uses skills) must WIN (forest: within 6 minutes). Each line logs result, time, faints, hits per
attack, parts broken, moves used and forest events (fleeing, resting, lost interest). If the careless bot wins,
find out why from those logs (a loophole?) before retuning data in `game/content/`; never weaken the bot. About
20x faster than real time.

## 5. Look at it: rendered screenshots (needs a display; WSLg works)
```
godot --path game --rendering-driver opengl3 -s res://tests/capture_forest.gd    # camp, meadow, monster, nest, loot
godot --path game --rendering-driver opengl3 -s res://tests/capture_menu.gd      # home screen (+ with loot)
godot --path game --rendering-driver opengl3 -s res://tests/capture_monster.gd   # monster close-ups per state
```
Images land in `build/verification/*.png`. **Open and inspect every image** for: washed-out or dark colours,
overlapping UI, things off screen, giant or tiny models (skeleton scale!), missing textures, text clipped.
To add a capture: copy one of these scripts, place the scene, `await RenderingServer.frame_post_draw`, then
`root.get_texture().get_image().save_png(path)`.
Model tools: `tests/inspect_model.gd -- /abs/path.glb` (animations, size, triangles) and
`tests/measure_model.gd -- res://assets/models/x.glb` (real size in the scene, bones, materials).

## 6. Browser screenshots with Playwright (the web build)
1. Export: `godot --headless --path game --export-release "Web" ../build/web/index.html`
2. Serve it: `python3 -m http.server 8151 --bind 127.0.0.1 --directory build/web`
3. Run `node .agents/skills/aetherhunt-testing/scripts/web_shots.mjs build/verification/web` (needs the
   `playwright-core` package and a Chromium; set `CHROME=/path/to/chrome` or `chrome-headless-shell`). It waits for
   the game to load, plays (keys and mouse-as-touch), takes screenshots and prints any console errors.
- Headless Chrome needs software WebGL: launch with `--use-angle=swiftshader --enable-unsafe-swiftshader`.
- The web build uses the Compatibility renderer (phones use Mobile): colours differ slightly, logic is the same.
- Keys: WASD move, J attack, K/L skills, I ultimate, Space dodge, Shift guard. The mouse acts as a finger
  (`emulate_touch_from_mouse`), so drags on skill buttons test drag-to-aim.
- Stop the server afterwards.

## 7. Android APK
After `tools/check.sh --export`: `build/android/aetherhunt-debug.apk`.
- Verify: `apksigner verify build/android/aetherhunt-debug.apk` and record `sha256sum`.
- Install on a connected phone: `adb install -r build/android/aetherhunt-debug.apk` (only if a device is attached;
  `adb devices` shows it). Otherwise say plainly that no phone test happened.
- For a release, publish the APK as a GitHub pre-release and check the downloaded file's SHA-256 matches.

## 8. CI
GitHub Actions runs `tools/check.sh` on pushes (see `.github/workflows/checks.yml`). Check it with
`gh run list -b <branch>` and read failures with `gh run view <id> --log-failed | grep FAIL`. Known issue: the
trusted-progression real-process tests are timing-flaky on CI (a different check fails each run); read the FAIL line
before treating a red run as your regression.
