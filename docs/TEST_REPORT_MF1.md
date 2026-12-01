# Mechanics combat preview verification

2026-12-01. Runtime implementation through `609779d`, following reviewed authority/content commits `c77ca0e` and `a5b7e91`. This is the first playable mechanics preview, not completion of the full foundation.

## Playable changes

The launcher selects Sword and Shield or Aether Staff, and Bristleback or Moss Golem, in any combination. Restart retains the chosen content; Loadout returns to selection. Staff has ranged bolts, Frost Field, piercing Arc Bolt, collision-aware Blink and a delayed Starfall mark/impact. Golem has readable attack geometry, breakable/regrowing plates and a visible exposed core. Touch labels/aiming follow the selected kit and Staff hides unsupported Guard. The taller Golem receives appropriate camera framing. Original P1 scene entry and default content remain available to regressions.

## Evidence

The new playable scene test first failed before selection existed, then passed after implementation. Independent task review approved the changed presentation and focused input/combat call sites without Critical/Important findings. Actual rendered captures were inspected: selection, Staff/Golem, projectile, Frost Field, Starfall mark and exposed core. A clipped Golem was corrected and a projected-head clearance regression added. Rendering was WSLg/Mesa llvmpipe, not phone performance.

Full final command:

```sh
GODOT=/home/casparlzk/.local/bin/godot BOT_SEEDS=7,11,42,99,2026 bash tools/check.sh --export
```

Exit 0. Godot 4.7.2 import; 23 units, 62 smoke and 20 P1 scene checks; content contracts, authority and playable scene checks all passed. All five careless bots lost, all five skilled bots won without faints. Two and four independent mixed-kit Godot clients matched three canonical authority snapshots; fifth-client rejection and fresh-sequence reconnect passed. Latest loopback medians were 8.27/8.43 ms; these are not impaired-network acceptance. Logs are retained under ignored `build/logs/`; checks reject SCRIPT ERROR/ERROR even with engine exit zero. A synthetic zero-exit engine runtime failure was correctly rejected by the runner (exit 1).

Both Web and Android exports succeeded. The exported Web PCK started in Godot headless for 180 frames with no engine diagnostics, checking the packed launcher/resources rather than source fallback.

APK: `build/android/aetherhunt-debug.apk`, **28,657,387 bytes**, package `org.aetherhunt.game`, version code **2**, version name **0.2.0-mf1**, arm64-v8a, minimum SDK 24, target SDK 36. The pinned Java/apksigner verified APK signatures v2 and v3 with one signer.

SHA-256: `0a64eedd5f6381812ecf0b566925b27d49d3851a75ee5e7d2b8d8e51aa7cff53`.

## Limits and follow-up

This APK is a **local solo combat preview**. Server-side party rules (revive, Surge and scaling) exist and are separately exercised, but the APK does not yet expose a complete online party client. Persistent rewards/crafting/equipment/essences, the connected forest map and full lobby/reconnect remain the next implementation tasks.

Actual isolated netem measurements rejected the initial WebSocket transport at 100 ms RTT/2% loss; see `NETWORK_SPIKE.md`. Do not describe online combat as latency-accepted. The full native phone touch, heat/performance and lifecycle gate is unrun: no adb device is attached. Native iOS build/signing/testing remains pending a Mac/Xcode toolchain. The optional themed launcher icon warning and existing SDK fallback message persist; neither blocked export/signature verification. No paid host, public game listener, production account service or main merge was created.

The owner explicitly authorized incremental GitHub prereleases. Publication and remote asset verification are recorded in STATUS after upload; previous P1 prereleases stay immutable.
