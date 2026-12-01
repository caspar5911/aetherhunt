# Aetherhunt

Mobile-first **online co-op big-monster hunting game**: track huge monsters across large open maps with up to three
friends, fight them with responsive MOBA-style touch controls, break their parts, craft gear from what you hunt, and
absorb their essences to change how your skills work (Aether Evolution). MMO features (a social town, shared maps with
world events, guilds) are later stages unlocked by evidence.

**Status:** P1 combat prototype: Sword and Shield versus the Bristleback, built in native Godot. Bulwark Slam and mobile input regressions are implemented on `codex/p1-completion`. Physical Android playtesting remains the milestone gate. This branch includes the earlier `p0-foundation` and `p1-bristleback` work; `main` is not automatically updated.

## Start here
- [Master game design and technical plan](MASTER_PLAN.md)
- [Game design document: weapons, monsters, essences, hunts, town, first hour](docs/GDD.md)
- [Why v0.2 changed direction: ADR 0001](docs/adr/0001-direction-v0.2.md)
- [Claude Code startup and implementation instructions](CLAUDE.md)
- [Shared AI agent engineering rules](AGENTS.md)

Android first; pinned Godot 4.7.2-stable with GDScript. Free-first tools, original assets, no
runtime generative AI. First milestone: a native Android slice (Sword and Shield against one big monster, the
Bristleback) that testers want to fight again; then the hunt loop on an open map, an online co-op spike, and a co-op
alpha.

The name is provisional pending trademark and store checks. This public repository must not contain credentials,
signing keys or private infrastructure details. No project licence is selected yet; open-source tools do not make the
game open source.

## Run, test and build
From this worktree, with the pinned Godot on PATH:
```bash
godot --path game
tools/check.sh
BOT_SEEDS=7,11,42,99,2026 tools/check.sh --export
```
Set `GODOT=/absolute/path/to/godot` if it is not on PATH. Setup is in [docs/TOOLCHAIN.md](docs/TOOLCHAIN.md).

The Android debug APK is `build/android/aetherhunt-debug.apk`; the browser visual-check build is `build/web/index.html`. Outputs are local and ignored by Git. These are development builds, not a store release.

## Controls
- Touch: left joystick; hold ATTACK to approach and swing; tap skills for assisted aim, drag to aim, release over Cancel to abort. Guard is held; Dodge has two charges.
- Bulwark Slam: earn Aether through hits, perfect defenses and part breaks; the ULT ring fills and glows when ready. Tap for an assisted landing or drag to select distance and direction. Slam adds stagger damage, interrupts a wind-up and grants a five-second shield to living hunters in its circle.
- Keyboard: WASD/arrows move, J attack (hold supported), K Cleave, L Shield Charge, I ultimate, Space dodge, Shift guard. R/Enter restarts from the result screen.

Read [the current status](docs/STATUS.md), [verification report](docs/TEST_REPORT_P1.md) and [phone playtest](docs/PLAYTEST_P1.md) before starting the next milestone.
