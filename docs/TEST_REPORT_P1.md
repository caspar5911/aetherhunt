# P1 completion verification — 2026-12-01

Branch: `codex/p1-completion`. Base: `aebec8b61889a614ac14edb598264d286ed37302` (`p1-bristleback`). The owner's request was to complete pending work; this run finishes the current P1 slice and prepares its remaining physical-device gate. No P2 systems, public deployment or automatic merge.

## Environment and final command

Ubuntu 26.04 in WSL; Godot `4.7.2.stable.official.ed1daf0bf`; the existing user-local Temurin 17 and Android SDK. No new dependencies or external assets installed.

```bash
GODOT=/home/casparlzk/.local/bin/godot BOT_SEEDS=7,11,42,99,2026 tools/check.sh --export
```

Final result: **exit 0**, including both exports. Units: **23 tests / 0 failures**. Real-scene smoke: **62 checks / 0 failures**, including actual touch events at 1280×720. Focused real-scene regressions: **20 checks / 0 failures**. These are headless simulations, not phone tests.

## Bot gate

Each bot uses the real scene and input layer, including the ultimate. Time is simulated, not device performance.

| Seed | Careless bot | Faints | Skilled bot | Faints | Skilled hits taken |
|---|---|---|---|---|---|
| 7 | Failed, 80.2 s | 3 | Won, 133.1 s | 0 | None |
| 11 | Failed, 79.7 s | 3 | Won, 109.8 s | 0 | None |
| 42 | Failed, 78.8 s | 3 | Won, 125.2 s | 0 | One charge |
| 99 | Failed, 80.2 s | 3 | Won, 152.0 s | 0 | None |
| 2026 | Failed, 80.0 s | 3 | Won, 135.4 s | 0 | None |

All ten runs met the existing lose/win gate. This does not prove human enjoyment or general balance across all seeds.

## Failures observed and repaired

- The inherited implementation passed its original 20 unit tests, scene smoke and seed 7 bots. New rules tests then failed five assertions: missing ally shielding, six-second shield duration instead of five, and gauge refill from an ultimate part break. Fixed and rerun to green.
- Real-scene regressions reproduced a late finger-up casting after focus loss, an old finger preventing a fresh joystick touch, a pending cast surviving pause, post-slam sliding, and an old dodge steering a new leap. Each was observed failing before the fix, then passed.
- Independent static review found OS-canceled touches casting, a skill buffered in the combat simulation surviving pause, and a monster collider blocking the advertised leap. New tests reproduced those failures. Added tests also covered an occupied destination and solid scenery; the final collision policy passes these checks. The isolated monster fixture is at the clearing's empty center so decorative rocks cannot silently alter its premise.
- Five-seed bot run initially failed because careless bots won seeds 11 and 2026 with the new ultimate. Ordinary damage charge gain changed from 0.08 to 0.05; perfect-defense and non-ultimate part-break gains remain 15. The final five-seed run passed without changing the bots' win/loss assertions or increasing monster damage.

## Build evidence

Android file: `build/android/aetherhunt-debug.apk` — **28,598,064 bytes** (about 28.6 MB), package `org.aetherhunt.game`, version `0.1.0` / code `1`, arm64-v8a, minimum SDK 24, target SDK 36. It is a debug build.

SHA-256:
```text
2b84dd6af425d871147873226530215f8d32c5e6e8d1c3a3c9a1730f424dc4d8
```

Signature verification with the pinned Java and `apksigner.jar verify --verbose`: **exit 0**, `Verifies`, APK signature schemes **v2 and v3 true**, one signer. The shell wrapper initially failed to find Java; invoking the existing pinned Java directly resolved the tooling issue. No signing key was created or copied into the repository.

Browser export: `build/web/index.html` and associated runtime, `index.pck` **111,316 bytes**. Exporter logs are retained locally in `build/logs/`. Build outputs are ignored by Git and were not published.

`aapt2 dump badging` completed with a warning about an optional themed launcher-icon XML resource in the template. Package metadata and signature checks succeeded. Launcher appearance and installation are still to be checked on the phone; no release readiness is claimed.

## Actual rendered inspection

```bash
godot --path game --rendering-method gl_compatibility --audio-driver Dummy \
  --fixed-fps 60 -s res://tests/capture_p1.gd
```

Command completed with exit 0 under WSLg, OpenGL 4.5 / Mesa llvmpipe software rendering. Four PNGs in `build/verification/` show the ready ultimate, ground aim, leap and slam/shield. The aim and slam frames were visually inspected. The capture's simulation recorded 45 shield HP at tick 59 with expiry tick 357. A driver warning says V-Sync changes are unsupported. FPS displayed in these captures is **not** a phone performance result.

## Remaining gate and limits

- No physical Android installation, human touch-feel test, device FPS/frame-time measurement, renderer comparison or 20-minute thermal test was performed. Follow `PLAYTEST_P1.md`; the P1 milestone gate remains open.
- Art is still greybox/procedural. MotionBricks evaluation and production animation remain unperformed; nothing from those tools was imported.
- Local multi-hunter rules tests are not multiplayer implementation. P2 progression and P3 online authority remain future work.
- Collision policy: vault the current monster, stop before solid scenery, pull occupied destinations back to free ground. Moving obstacles may invalidate a destination after casting; record that case during physical playtesting. Online authority must recompute landings independently.
- Shield/guard order remains the inherited rule (active shield absorbs before guard); shields refresh rather than stack. These are prototype balance choices, not evidence from a human playtest.

## Review disposition

The independent reviewer reported three Important findings and no Critical findings. All three were reproduced and fixed with regression tests, followed by a green full suite. The reviewer did not judge shield/guard order or stacking; the retained policies are recorded above. No review finding was silently dropped. Claude's source worktree and its 15 uncommitted files were left intact.

## Subsequent publication authorized by the owner

The owner then requested deployment to Releases. On 2026-12-01, published [v0.1.2-p1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.1.2-p1), a prerelease targeting source `18ff951ad7046f3f72dfb46438b661e6952794c5`. Rechecked the APK's local SHA-256 and v2/v3 signature, uploaded the same bytes as `Aetherhunt-P1-debug.apk` with `SHA256SUMS.txt`, and verified GitHub's asset digest and size before publication. Confirmed the release is published (`draft=false`, `prerelease=true`) and the remote tag points to the verified source. No new gameplay changes or device-test claims were introduced by publication.
