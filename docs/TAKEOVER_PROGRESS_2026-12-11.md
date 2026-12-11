# Aetherhunt takeover and hunt-loop stability

Owner request: check actual progress and continue development, taking over from Claude. Standing authorization: publish checked playable milestones and continue; no main merge, paid services or public game hosting is implied.

## Starting point

- Latest source/release: `fae8f2b`, `claude/hunt-loop`, [v0.35.0-loop1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.35.0-loop1). Draft PR30's headless CI passed.
- Active Codex branch: `codex/hunt-loop-stability` in the existing isolated `/home/casparlzk/projects/aetherhunt/.claude/worktrees/town`. The clean Claude branch is retained at its original commit. The older Codex mechanics worktree has two pre-existing documentation edits and was left untouched.
- Four kits: Sword and Shield, Aether Staff, Marksman and Crusher. Six species: Bristleback, Moss Golem, Bogfrog, Gloomling, Emberwing and Sporeling.
- Current implemented loop: walkable Mossbrook NPC hub, forest combat, local roaming/chain encounters, Standard/Alpha/Elder tuning, quests/trials, loot, saved gear/essences/mastery, four weapon levels and reinforced armor.
- Architecture already includes dedicated authority/strict intents and separate trusted progression. Two/four process checks are real evidence of those components; a complete playable party/lobby/reconnect client is still missing. The ENet/DTLS experiment is a transport candidate, not a deployed co-op service.
- Later owner direction supersedes the initial design's tracking/gathering/expedition/flee requirements: emphasize fighting, loot, upgrading and repeating. Preserve the new last stand and town rather than restarting an old milestone.

## Baseline verified

`GODOT=/home/casparlzk/.local/bin/godot bash tools/check.sh` at the unchanged latest runtime: exit 0. 102 GDScript units, 90 Python art tests, all listed scene/UI/combat/world checks, clearing/forest/Alpha bots, saved forest rewards, two/four-client synchronization and six transactional store tests plus actual authority/relaunch/lost-ack recovery integration passed. This does not replace device testing.

## Reproduced defects and corrections

1. **Repeated navigation opens multiple hunts.** NEXT, Replay and Home all schedule deferred scene removal. A second successful action in the same frame could create another destination. One hunt then received `invalid_hunt` because the other already owned the profile's active record, leaving a playable scene unable to settle or leave. Shared departure now refuses a new transition once this scene is queued for removal. Failed writes do not queue removal, so they remain retryable.
2. **Roamer positions ignored scenery.** The generator checked ground boundaries with a fixed radius but ignored the shared rock/landmark footprints. Existing seed 3 placed a Golem inside the old tree; correction on its first physics ticks visibly moved it. Species is selected before candidate placement, and its actual radius must fit both ground and obstacles with a small clearance.
3. **Last stand had a hidden expiry.** The supposedly permanent last stand used a ten-minute rage deadline. It could calm and slow during a long hunt. Last stand is now an explicit rage condition with no timed expiry or calm event; ordinary timed rage retains its prior behavior.

## Regression evidence

- Before runtime changes, the new scene runner reported **22 failures** across rapid/repeated/mixed successful navigation.
- New units reported **33 failures**: four last-stand assertions and 29 generated-spawn overlaps over 32 seeds.
- After the minimal fixes: **105 unit tests, zero failures**; `tests/hunt_chain_stability.gd`, **zero failures**. Its nine navigation pairs exercise actual combat victory, persistent win/carve, destination count and ownership; no mocked navigation or player save is used.
- The previous failed-write navigation regression remains part of the full gate. New test scripts use unique temporary profiles and are included in normal CI checks.

## Delivery status

Published [v0.35.1-loop2](https://github.com/caspar5911/aetherhunt/releases/tag/v0.35.1-loop2), source `42b6c08c8cffcaa5e581fd9b77f051240e35f7d1`, with [draft PR31](https://github.com/caspar5911/aetherhunt/pull/31) stacked on `claude/hunt-loop`. Android version code57. Main and the original Claude branch remain unchanged.

- Final command: `GODOT=/home/casparlzk/.local/bin/godot BOT_SEEDS=7,11,42,99,2026 FOREST_BOT_SEEDS=7,11,42,99,2026 bash tools/check.sh --export`, **exit0/all checks passed**. 105 GDScript units, all scene suites, 90 Python art tests, five clearing/five forest seeds (skilled wins without faints, careless loses), Alpha fight, saved rewards, two/four-process authority synchronization, six store tests and full progression/lost-ACK/recovery integration passed.
- Clean-runner [CI48766506166/job149919476985](https://github.com/caspar5911/aetherhunt/actions/runs/48766506166) passed at the release source. Independent read-only fix review found no Critical, Important or Minor issues.
- Actual WSLg Compatibility captures from `tests/capture_roaming.gd` inspected at1280×720: camp, meadow, roamer and debrief. These use Mesa llvmpipe, including a deliberately low-HP victory fixture; neither displayed fixture hunt time nor desktop software FPS is a human-playtest or device benchmark.
- Android APK **47,867,052B**, SHA256 **`7ab3c8bf350a6e3472f4d2b2be0e6ab40cd53bd2d88fee015407ff78ae3602fb`**. `apksigner verify --verbose --print-certs` passed v2/v3, and the certificate digest matches an independently downloaded previous `v0.35.0-loop1` APK. `aapt2 dump badging` confirms `org.aetherhunt.game`, code57/name0.35.1-loop2, minimumAPI24/target36 and arm64-v8a.
- Startup from the actual extracted Android asset directory and from the exported Web PCK each passed180 desktop headless frames with isolated temporary user data. This is package-content startup evidence, not execution of the native Android binary.
- Delivery helper corrections: legacy `aapt dump badging` failed on the same template attribute in both old and new APKs; `aapt2` succeeds. This Android export contains loose assets rather than an embedded PCK, so the startup check uses those actual assets. The existing optional themed-icon warning remains a device acceptance item; no game-source changes were needed for either helper correction.
- GitHub tag/source and uploaded APK/screenshot digests match the local artifacts. The independent unauthenticated public APK download and public checksum both match the signed local APK. The slow public transfer was resumed with validated HTTP206 ranges before a full-file SHA256 comparison; the final downloaded file is47,867,052B with the same digest above. Raw evidence is in ignored `build/releases/v0.35.1-loop2/{verification,remote-verification}.json` and accompanying logs.

The next core-mechanics priority is integrated party play and reconnect over a validated transport, preserving the now-playable solo loop. Physical Android controls/performance/heat and player feedback remain unrun here; no iPhone build is claimed without the Mac/Xcode toolchain. No changes to GX10 model serving, endpoints or infrastructure are part of this task.
