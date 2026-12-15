# Field patrols implementation plan

Spec: `docs/adr/0032-field-patrols.md` (binding).
Goal: give field visits a visible exploration/combat objective that leads into crafting.
Branch: `codex/field-patrol`, starting at `46d97ac` in the existing isolated town worktree.
Global constraints: native pinned Godot, no client-authored rewards, atomic/idempotent saving, separate solo/online characters, no paid assets, no main merge or public hosting. Owner already authorized autonomous implementation and checked GitHub milestone prereleases.

## Task 1: Atomic patrol rewards

Interfaces: field content defines tables, completion and reward values; progression reducer consumes saved hunt nodes. Task 2 consumes the same definitions and actual receipts.
1. Add unit tests using existing Rules.apply: all six unique forest kills yield 180 XP and one part of each species; five or repeated kills do not pay; exact final-kill retry changes nothing; a fresh visit pays again; Ridge gives 270 XP and two species' parts; dungeon ordinary kills do not grant field patrol rewards. Expected: patrol reward tests fail against the baseline.
2. Implement minimal shared content helpers and atomic reward transition on a field kill. Keep schema 5 and existing kill payloads. Bump progression content compatibility version.
3. Run `godot --headless --path game -s res://tests/run_tests.gd`. Expected: all tests pass, no diagnostics. Commit implementation/tests.
Completion command: `/home/casparlzk/.local/bin/godot --headless --path game -s res://tests/run_tests.gd`.

## Task 2: Playable patrol objective and reward feedback

Interfaces: Task 1 tables/nodes -> shared patrol presentation, saved receipts -> local loot/XP feedback; authority snapshot generations/deaths -> party objective (display only).
1. Add scene tests: a real town field entry, six held-attack defeats with original HP, no per-kill modal, saved patrol parts, exact retry/save failure, return to Forge/craft/equip/reload; add party snapshot presentation checks including respawn and world change. Expected: new objective/reward checks fail before UI implementation.
2. Add a compact objective with six progress pips, reward summary and nearest unfinished encounter direction/distance, kept within safe bounds. Barrow retains its objective. Show actual ordinary XP (including Ridge's 30) and receipt materials; announce saved completion once locally. Party uses authority state and visible saving status, never local persistence.
3. Wire scene tests into tools/check.sh; run units, patrol scene, field/ridge/dungeon and party scene. Expected: all pass without script errors. Inspect actual rendered captures at standard and cutout/wide sizes. Commit implementation/tests.
Completion command: `bash tools/check_patrol.sh` (a bounded diagnostics-checking focused gate created by this task).

## Closing verification and delivery

Run the existing full `tools/check.sh --export`, preserve actual results and failures. Expected: exit 0 and signed Android APK. Add real trusted-store evidence that patrol rewards and exact retry persist once; keep the test in the full gate. Run one fresh whole-branch review under executing-plans, then one RED→GREEN fix pass for Important/Critical findings and the corrected full gate. Review focus: arbitrary order/generations, mixed fields, trusted reconnect/save ordering, small/cutout screens and misleading reward claims.

Update STATUS, BACKLOG, TOOLCHAIN and release report; publish a checked prerelease with APK/checksum, verify the downloaded asset and exact-source CI. No main merge. Physical phone touch/performance/fun remain unverified.
