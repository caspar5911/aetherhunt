# Aetherhunt

Mobile-first **online co-op hunting action RPG**: hunt monsters with responsive, MOBA-style touch combat, craft gear
from what you hunt, and absorb monster essences that change how your skills work (Aether Evolution). Parties of 1–4 set
out from a shared town; MMO features (a social town, shared zones and events, guilds) are later stages unlocked by
evidence.

**Status:** plan v0.2 (proposed, awaiting owner approval). No game code or APK exists yet.

## Start here
- [Master game design and technical plan](MASTER_PLAN.md)
- [Why v0.2 changed direction: ADR 0001](docs/adr/0001-direction-v0.2.md)
- [Claude Code startup and implementation instructions](CLAUDE.md)
- [Shared AI agent engineering rules](AGENTS.md)

Android first; Godot 4 stable with GDScript (exact version verified at P0). Free-first tools, original assets, no
runtime generative AI. First milestone: a native Android combat slice (Sword and Shield against one wolf) that is fun
for 5 minutes; then the solo hunt loop, an online co-op spike, and a co-op alpha.

The name is provisional pending trademark and store checks. This public repository must not contain credentials,
signing keys or private infrastructure details. No project licence is selected yet; open-source tools do not make the
game open source.
