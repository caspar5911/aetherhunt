# Aetherhunt

Mobile-first **online co-op big-monster hunting game**: track huge monsters across large open maps with up to three
friends, fight them with responsive MOBA-style touch controls, break their parts, craft gear from what you hunt, and
absorb their essences to change how your skills work (Aether Evolution). MMO features (a social town, shared maps with
world events, guilds) are later stages unlocked by evidence.

**Status:** plan v0.2 approved by the owner; building P0 (see docs/STATUS.md once it exists).

## Start here
- [Master game design and technical plan](MASTER_PLAN.md)
- [Game design document: weapons, monsters, essences, hunts, town, first hour](docs/GDD.md)
- [Why v0.2 changed direction: ADR 0001](docs/adr/0001-direction-v0.2.md)
- [Claude Code startup and implementation instructions](CLAUDE.md)
- [Shared AI agent engineering rules](AGENTS.md)

Android first; Godot 4 stable with GDScript (exact version verified at P0). Free-first tools, original assets, no
runtime generative AI. First milestone: a native Android slice (Sword and Shield against one big monster, the
Bristleback) that testers want to fight again; then the hunt loop on an open map, an online co-op spike, and a co-op
alpha.

The name is provisional pending trademark and store checks. This public repository must not contain credentials,
signing keys or private infrastructure details. No project licence is selected yet; open-source tools do not make the
game open source.
