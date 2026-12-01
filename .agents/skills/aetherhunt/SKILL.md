---
name: aetherhunt
description: >
  Everything an agent needs to work on Aetherhunt, the owner's Godot 4.7 Android cartoon monster-hunting game: what
  the game is (kill, loot, upgrade, repeat; combat first; solo first), the owner's decisions, the code map (simulation
  vs client vs content vs network), the rules (deterministic simulation, tests, check.sh, releases, licences) and what
  never to do. Use before ANY change in this repository; pair with aetherhunt-testing to verify work.
---

# Aetherhunt: project guide

## 1. What the game is (owner decisions, newest first; these beat older docs)
- **Core loop: kill → collect loot → upgrade → repeat. The fun is the combat.** Take only the *big monsters* idea
  from Monster Hunter. No carving, tracks, gathering nodes, expeditions or long walks before a fight.
- **Solo first.** Online co-op exists as tested server rules but is parked until the solo game looks and plays well.
- **Controls feel like Mobile Legends** (ADR 0003): auto-target (no lock-on button), FIXED camera angle (never turns),
  hold ATTACK to keep attacking (walks in when out of reach), skills: tap = cast at the target, press-drag = aim
  with a blue ground shape (the real hitbox), release over ✕ = cancel (no cooldown spent), big thumb-sized buttons.
- **Art: cute cartoon style** (owner's choice). CC0 Quaternius models: Dino = Bristleback, Orc with spiked club =
  Moss Golem, Hooded Adventurer = hunter. More cartoon monsters with the same rig and animation names (Idle, Walk,
  Run, Punch, Weapon, Jump, Jump_Land, HitReact, Duck, Death) are a good source for new monsters.
- **Loot drops on the ground**; walking over it collects everything (it also flies to you after a moment).
- **Upgrades are one tap**: Weapon (damage) and Armor (HP) tracks on the home screen, built on the existing crafting
  rules (client/ui/upgrade_plan.gd). Developer controls live behind Settings.
- **Never reverse engineer or copy another game** (Mobile Legends or any other): no code, models, sounds, names or
  UI art. Study games only by playing/observing ("clean room"), then build original work.

## 2. Code map (game/)
- `simulation/` **the rules**, pure GDScript on a fixed 60 Hz tick with seeded RNG, no nodes: `hunt_sim.gd` (one
  hunt), `monster_sim.gd` (monster brain: states idle/approach/windup/active/recover/staggered/exhausted/dead, plus
  roam/flee/resting in open worlds), `hunter_combat.gd` (hunter moves, dodge, guard, ULT), `geometry.gd` (ground
  shapes), `world_map.gd` + `world_clearing.gd` + `world_forest.gd` (walls, sweep, routing), `progression_rules.gd`
  (save rules: begin/part/finish/carve/craft/equip...). The future server runs this exact code: keep it deterministic.
- `content/` **data**: weapons (`sword_and_shield.gd`, `aether_staff.gd`), monsters (`bristleback.gd`,
  `moss_golem.gd`), `content_registry.gd`, `progression_content.gd` (recipes), worlds (`worlds.gd`,
  `emerald_forest.gd`). Tune numbers here, not in code.
- `client/` **presentation only** (never decides outcomes): `main.gd` (a hunt scene), `launcher.gd` (home screen),
  `hunt/hunt_controller.gd` (feeds input into the simulation each physics tick), `hunter/hunter.gd`,
  `monster/bristleback_view.gd` (all monster visuals; MODELS table maps species to .glb models and animations),
  `fx/` (combat_fx, loot_drops, aim_indicator), `ui/` (touch_controls, hunt_hud, monster_pointer, theme_kit,
  upgrade_plan), `input/controls.gd` (autoload `Controls`: every input goes through it), `world/` (views).
- `network/` authority session, protocol, progression stores (local JSON file and trusted service). Parked for now.
- `tests/` unit tests (`tests/unit/test_*.gd`, run by `run_tests.gd`), scene checks (smoke, p1_regressions,
  open_world, playable_content, progression_*), bots (`bot_hunt.gd`), render captures (`capture_*.gd`).
- `assets/models/` CC0 .glb models. Every external asset must be listed in `docs/ASSET_LICENSES.md`.
- Docs: `docs/STATUS.md` (current state; update it), `docs/BACKLOG.md`, `docs/GDD.md`, `docs/adr/`.

## 3. Rules
1. **Outcomes belong to the simulation.** Damage, hits, cooldowns, loot and saves are decided in `simulation/`;
   `client/` only shows them. New mechanics need a unit test in `tests/unit/`.
2. **The clearing world is the combat test bed**: smoke, P1 regressions and balance bots run there and must keep
   their meaning. Forest-only behaviour checks `world.open`.
3. **Balance gate**: the careless bot (holds ATTACK, never dodges) must LOSE; the skilled bot (reads telegraphs) must
   WIN, in the clearing and in the forest (within 6 minutes). Retune data in `content/`, never weaken the bot.
4. **Before saying "done"**: run `tools/check.sh` (exit 0) and look at rendered captures for any visual change.
   Report exactly what passed; never claim a phone test that did not happen.
5. **Git**: work on a feature branch (current line: `claude/mechanics-foundation`), small reviewable commits, never
   merge to main and never force-push. Draft PRs only.
6. **Releases** (owner wants a test build at each milestone): bump `version/code` and `version/name` in
   `game/export_presets.cfg`, run `tools/check.sh --export`, verify the APK signature and SHA-256, publish a GitHub
   **pre-release** with the APK, `SHA256SUMS.txt` and plain-English notes (install steps, what's new, controls),
   then check the downloaded asset's SHA-256 matches.
7. **The repository is public**: no private network names, IPs, tunnels, emails, keys or passwords anywhere.
8. **Assets**: only CC0 or CC-BY (credited) or original; record source URL, licence, date and SHA-256 in
   `docs/ASSET_LICENSES.md`. Models load through MODELS in `client/monster/bristleback_view.gd` (monsters) and
   `MODEL_PATH` in `client/hunter/hunter.gd` (hunter). Fit models to the simulation's hit zones; never change hit
   zones to fit art without re-running the bots.
9. **Phones first**: landscape, thumb-sized buttons, MultiMesh for many repeated objects, no per-tree shadows, keep
   the APK small, never block the main thread.

## 4. Where to look for help
Generic know-how lives in the other installed skills: start with `router`, then e.g. `godot-gdscript`,
`godot-3d-essentials`, `godot-animation`, `game-feel`, `game-ai`, `game-ui-ux`, `godot-ui-control`, `input-systems`,
`mobile-games`, `performance-optimization`, `godot-export`, `godot-gdscript-headless-testing`. Project decisions here
win over any generic skill example.
