# Aetherhunt game-development skills

Installed: 2026-12-01 at the owner's request. **41 focused skills**, with complete bundled references/scripts and pinned upstream revisions. These are development instructions and helpers, not runtime game dependencies or evidence that a gameplay milestone is complete.

## Availability

- Project Codex skills: `.agents/skills/<name>/SKILL.md` (committed with this branch).
- Project Claude skills: `.claude/skills` is a relative link to the same `.agents/skills` bundle.
- This Windows Codex profile: `C:/Users/casparlzk/.codex/skills/<name>/`.
- The existing WSL Claude profile: `~/.claude/skills/<name>/` (installed independently so other Claude worktrees can use them).

The current Codex session can discover the newly installed skills on its next turn. If an existing Claude process does not refresh its skill list, start a new Claude session. No agent configuration, credentials or unrelated pre-existing skills were overwritten.

## Installed inventory

| Group | Skills |
|---|---|
| Godot/GDScript (13) | `godot-gdscript`, `godot-nodes-scenes`, `godot-signals-groups`, `godot-3d-essentials`, `godot-physics`, `godot-ui-control`, `godot-animation`, `godot-shaders`, `godot-resources`, `godot-audio`, `godot-multiplayer`, `godot-export`, `godot-gdscript-headless-testing` |
| Gameplay disciplines (15) | `game-ai`, `ai-behavior-trees-utility-ai`, `input-systems`, `physics-tuning`, `camera-systems`, `game-feel`, `game-ui-ux`, `level-design`, `procedural-gen`, `save-systems`, `dialogue-systems`, `performance-optimization`, `audio-design`, `shader-programming`, `create-game-assets` |
| Genre/workflow/router (5) | `rpg`, `survival-crafting`, `prototype-fast`, `game-docs`, `router` |
| Blender/asset/world pipeline (6) | `gamedev-blender-headless`, `gamedev-procedural-modeling`, `gamedev-animation`, `gamedev-modular-kit`, `gamedev-world-from-data`, `gamedev-texture-authoring` |
| Mobile/game design (2) | `mobile-games`, `game-design` |

Unity, Unreal, C#, 2D tilemaps/platformers, VR and store-publishing skills were not installed: they do not match this project's chosen engine/platform/scope. The installer does not install Blender, an editor MCP, paid providers or a multiplayer backend merely because a skill describes them.

## How to use

Start game work by reading `.agents/skills/router/SKILL.md`, then load only the skills needed for the task. The catalogue's category paths map to the flat sibling skill folders installed here. Resolve a named skill to `.agents/skills/<name>/SKILL.md`; keep its bundled `references/` and `scripts/` relative to that folder. Do not bulk-load all 41 bodies.

Examples:
- Combat changes: `godot-gdscript`, `godot-physics`, `input-systems`, `game-feel` as needed.
- Monsters/behavior: `game-ai` and the relevant Godot rules/physics skills.
- Inventory, crafting and essences: `godot-resources`, `rpg`, `save-systems`; add `survival-crafting` only for gathering/recipes.
- Co-op: consult the Godot multiplayer API guide where applicable, plus the project's authority/session contracts. The installed multiplayer skill primarily covers high-level ENet/RPC; raw WebSocket/TLS work still needs official Godot API documentation and the project's measured transport test.
- Android: `mobile-games`, `performance-optimization`, `godot-export`, and target-device measurements.
- Original models/animation: the relevant Blender pipeline skill, then `godot-animation` / `godot-3d-essentials` for import and in-game checks.

## Project decisions take precedence

Use the owner's instructions, AGENTS.md, accepted ADRs and pinned toolchain before a generic skill example. In particular:

- Keep Godot 4.7.2/GDScript, native Android, landscape, fixed MOBA camera and auto-target. A generic mobile preference or a skill's lock-on example does not change those decisions.
- Keep party instances of freely explorable maps, authoritative co-op and persistent progression. Client-owned movement examples are not online authority. ADR 0001 starts transport evaluation with WebSocket/TLS; an ENet example is not approval to switch transport.
- Progression is gear/essences/mastery/rank, not character stat levels. A generic RPG XP example is illustrative only. A crafting skill does not authorize adding hunger, spoilage or unrelated survival mechanics.
- Preserve the existing docs/ADR/backlog layout and real test harness. `game-docs` is a guide, not permission to reorganize the repository or rewrite the GDD unasked.
- Skills do not authorize purchases, paid accounts, public ports, deployment, messaging, destructive changes or new models. Use available tools truthfully; do not invent an MCP connection a skill mentions.
- Keep real tests, actual rendered inspection and explicit physical-device evidence. Instructions installed successfully do not prove their Blender/Godot examples were all executed.

## Sources and licence records

| Source | Pinned commit | Licence | Selection |
|---|---|---|---|
| [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) | `93d39af1870675611f2542b4aa417cd42b2314a0` | Apache-2.0 | 33 skills |
| [ForgeSkills](https://github.com/sekaikx/ForgeSkills) | `cefbba0720b58b110a2e8ab36e71e46246ea1e29` | Apache-2.0 | 6 pipeline skills |
| [antigravity-awesome-skills](https://github.com/sickn33/antigravity-awesome-skills) | `e4dcf3977b6d1e18a2539f630bd82c2433d283e2` | MIT | 2 mobile/design skills |

Each skill includes `LICENSE.upstream`; the first collection also includes its `NOTICE.upstream`. Skill instructions and bundled support files were copied without rewriting. `GAMEDEV_SKILLS.lock.json` records all source revisions and SHA-256 hashes of every installed package file. Review upstream changes before updating rather than silently following `main`.

## Installation validation

- All 41 manifests have matching valid names and descriptions.
- All literal bundled Markdown reference paths checked by the installer exist.
- All four bundled Python helpers parse successfully; installing did not execute package setup code.
- Project, Windows Codex and WSL Claude copies were verified byte-for-byte by SHA-256.
- The project Claude relative link resolves to the project bundle.
- The installed Godot project checker ran against `game/`: 61 files checked, zero errors and zero warnings.
- The skill-installer catalogue recognizes all 13 selected Godot skills as installed in the active Windows Codex profile.
- Game runtime files and the published APK were not changed by this installation.

## Project skills (added 2026-12-02)
Two Aetherhunt-specific skills sit beside the 41 general ones (also installed for OpenCode in
`~/.config/opencode/skills`, with a private machine-paths section added there only):
- `aetherhunt`: the owner's current decisions (combat first, solo first, cartoon art, MOBA controls, loot on the
  ground, one-tap upgrades), the code map, the rules and what never to do. These newer decisions supersede the older
  "Project decisions" list above where they differ (e.g. co-op is parked; no essences/mastery on the home screen).
- `aetherhunt-testing`: how to verify work: `tools/check.sh`, unit and scene checks with real touch events, bots,
  rendered captures, Playwright browser screenshots (`scripts/web_shots.mjs`, tested), APK verification, CI.
