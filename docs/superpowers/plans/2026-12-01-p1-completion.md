# P1 combat completion implementation plan

> Execute with superpowers:executing-plans. The owner requested completion of pending work; continue the established P1 design without a new approval round.

**Goal:** Finish and verify Bulwark Slam and leave reproducible native Android and browser builds ready for the owner's physical-device playtest.

**Architecture:** Preserve the in-progress implementation from Claude's `p1-bristleback` worktree in a separate `codex/p1-completion` branch. Combat remains pure fixed-tick rules; presentation and touch input consume those rules. Follow the existing GDD and P1 backlog, retaining greybox art.

**Tech stack:** Godot 4.7.2-stable, GDScript, existing user-local Android/JDK toolchain.

**Spec:** `docs/GDD.md` sections 2 and 3.1; `docs/BACKLOG.md` P1-09 and P1-10; `AGENTS.md`.

## Global constraints
- Android first; no runtime generative AI, paid services, public deployment or automatic merging.
- One writer per worktree; never edit Claude's source worktree.
- P2 progression and multiplayer remain gated by the physical-phone playtest.
- Never describe automated input or software-renderer results as physical-device results.

## Review focus
- Ultimate shielding must cover eligible hunters in its landing circle and expire after the GDD's five seconds.
- A canceled or interrupted touch gesture must never cast or consume ultimate charge later.
- An ultimate must not refill its own gauge through damage or part breaks.
- The hunter must land at its advertised destination without residual dash motion or a stale dodge.
- Build outputs must correspond to the final source and failures must retain useful diagnostics.

## Task 1: Complete combat rules and lifecycle regression coverage
Files: `game/simulation/hunter_combat.gd`, `game/simulation/hunt_sim.gd`, `game/content/sword_and_shield.gd`, `game/tests/unit/test_combat.gd`.
- [ ] Run the inherited check suite and record its actual results.
- [ ] Add failing behavior tests for five-second area shielding, overflow/expiry, and ultimate self-charge where the inherited implementation misses the contract.
- [ ] Make the minimum rules changes; run all unit tests and the existing smoke/bot checks.

## Task 2: Finish touch/presentation integration
Files: `game/client/input/controls.gd`, `game/client/ui/touch_controls.gd`, `game/client/hunt/hunt_controller.gd`, `game/client/hunter/hunter.gd`, `game/tests/smoke.gd`, new focused scene regression tests if needed.
- [ ] Reproduce focus-loss/late-release and landing behavior with the real scene and real touch events; pin failures before changing behavior.
- [ ] Clear canceled gesture ownership and queued intents together, and stop completed leap movement if reproduced.
- [ ] Verify aim/cancel, gauge, shield, landing, scene restart and subsequent input work end to end.
- [ ] Inspect an actual rendered frame using available local rendering tools.

## Task 3: Build and hand off
Files: `tools/check.sh`, `.github/workflows/checks.yml`, `README.md`, `docs/STATUS.md`, `docs/BACKLOG.md`, `docs/TOOLCHAIN.md`, `docs/TEST_REPORT_P1.md`.
- [ ] Run the full suite, the five-seed bot playtests and native Android/browser exports.
- [ ] Verify APK signature and record SHA-256, size and build identity.
- [ ] Record actual checks, pending device gate and install/playtest instructions; repair stale documentation.
- [ ] Review the final diff, commit on the isolated branch and leave it available for review without merging or publishing.
