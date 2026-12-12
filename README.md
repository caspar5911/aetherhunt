# Aetherhunt

Android-first **Ragnarok-inspired adventure RPG** in native Godot: a town hub, freely explored fields, ordinary monsters, character growth, kit specializations, crafted gear and Aether Evolution. Combat uses manual MOBA-style touch controls. The online target is1–4-player party copies of maps, followed by party dungeons and occasional breakable-part bosses. Shared social towns and MMO scale remain later stages.

**Status:** local town/field/progression play is available in [v0.36.0-rpg1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.36.0-rpg1). The `codex/playable-party-session` branch adds a native authoritative party field client, readiness, reconnect and trusted progress; it is under final development verification. Current impaired WSS latency fails the acceptance budget. Public sign-in/party hosting, unified online town/preparation, dungeons and physical-phone/player acceptance remain unfinished. See [current status](docs/STATUS.md) and the [party session report](docs/PLAYABLE_PARTY_SESSION_REPORT.md). Main is not automatically merged.

## Start here
- [Master game design and technical plan](MASTER_PLAN.md)
- [Game design document: weapons, monsters, essences, hunts, town, first hour](docs/GDD.md)
- [Current RPG direction: ADR 0030](docs/adr/0030-rpg-field-adventure.md)
- [Claude Code startup and implementation instructions](CLAUDE.md)
- [Shared AI agent engineering rules](AGENTS.md)

Pinned Godot4.7.2-stable with GDScript. Free-first tools, original assets and no runtime generative AI. The first boss slice has grown into four weapon kits, six monster families and the town/field adventure. Checked milestone releases show progress; a release does not establish final mechanics, device performance or comparative quality.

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
- Keyboard: WASD/arrows move, J attack (hold supported), K/L kit skills, I ultimate, Space dodge, Shift guard. Hold R near a downed party member to revive. R/Enter restarts from a local hunt result.

Read [the current status](docs/STATUS.md), [RPG field report](docs/RPG_FIELD_ADVENTURE_REPORT.md), [party session report](docs/PLAYABLE_PARTY_SESSION_REPORT.md) and [phone playtest](docs/PLAYTEST_P1.md) before starting the next milestone.
