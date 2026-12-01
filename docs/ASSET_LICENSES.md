# Asset and tool licence register
Every asset in the game and every tool or model used to make one is listed here: source, licence, date, purpose.
Nothing ships without an entry. Evaluation-only material (e.g. sample motions bundled with AI tools) never ships.

## Game assets
| Asset | Source | Licence | Added | Notes |
|---|---|---|---|---|
| Greybox world, hunter and Bristleback stand-in (meshes built in code) | original, this repo | project | 2026-12-01 | Godot primitive meshes; no external files |
| `game/icon.svg` (placeholder app icon) | original, this repo | project | 2026-12-01 | to be replaced by final key art |
| Default UI font | Godot engine built-in fallback font | MIT (Godot) | 2026-12-01 | replace with a chosen font later; check its licence |

## Tools and runtimes
| Tool | Version | Licence | Use |
|---|---|---|---|
| Godot Engine | 4.7.2-stable | MIT | engine, editor, export templates |
| Eclipse Temurin OpenJDK | 17.0.21.1+2 | GPLv2 with Classpath Exception | Android build tooling only (not shipped) |
| Android SDK (platform-tools, build-tools 35.0.1, platform 35, cmdline-tools) | see TOOLCHAIN.md | Android SDK License (accepted at install) | build and sign APKs (not shipped) |
| Godot MCP (Coding-Solo/godot-mcp) | evaluated, not installed | MIT | not adopted at P0 (ADR 0002) |
| awesome-gamedev-agent-skills (33 selected) | `93d39af1870675611f2542b4aa417cd42b2314a0` | Apache-2.0; bundled licence/notice retained | development instructions/helpers only; see GAMEDEV_SKILLS.md |
| ForgeSkills (6 selected) | `cefbba0720b58b110a2e8ab36e71e46246ea1e29` | Apache-2.0; bundled licence retained | Blender/asset pipeline instructions only |
| antigravity-awesome-skills (2 selected) | `e4dcf3977b6d1e18a2539f630bd82c2433d283e2` | MIT; bundled licence retained | mobile and game-design instructions only |

## AI tools (development only, never at runtime)
| Tool | Status | Licence (as verified) | Rule |
|---|---|---|---|
| MotionBricks (NVlabs) | to evaluate at P1 | code Apache 2.0; models under the NVIDIA Open Model Agreement (read before use); sample motions evaluation-only | samples never ship; every generated clip logged here |
| ACE-Step 1.5 (ACE-Music) | from P2 | MIT (code and model) | check every track for similarity; disclose AI use where stores require |
