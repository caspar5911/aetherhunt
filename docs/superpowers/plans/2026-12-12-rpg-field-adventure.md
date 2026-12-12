# RPG Field Adventure Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Ship a native playable town → ordinary-monster field → persistent growth → specialization loop.

**Architecture:** Reuse pure HuntSim with a default single-opponent interface and a multi-opponent FieldSim. Field encounters use the same versioned transactional reducer and saved active-scope recovery as boss hunts. A focused field scene/controller reuse the existing presentation without changing the boss loop.

**Tech Stack:** Godot4.7.2 GDScript, existing Android SDK/JDK and SQLite trusted development storage.

**Spec:** `docs/superpowers/specs/2026-12-12-rpg-field-adventure-design.md`

## Global Constraints

- Godot4.7.2, native Android first, fixed MOBA camera, shared pure combat, no paid tools/services, public ports or main merge. Existing standing authorization covers checked GitHub prereleases.
- Schema4 preserves old saves; local profiles remain separate from trusted online progress.
- First slice is local field adventure, not integrated online parties/dungeons or a full MMO.
- Field variants: scale0.55, HP100, damage35%, no parts rewards/last stand; six enemies,30-second respawn.
- XP20 per field defeat/40 per boss win; level1–10 with100×current-level requirement, +3HP per gained level, no combat heal. Specializations unlock at level2 exactly as in the spec.

## Review Focus

- AoE and pierce hit each eligible enemy/part once; no cross-monster Surge duplication or shared mutable definition state.
- Defeat during save outage, respawn and retry cannot duplicate or discard XP/materials; generation identity survives ordered retries.
- An interrupted field scope must close through existing recovery without boss wins/failure/quest inflation or profile reset.
- Target switches and newly spawned bodies cannot leave camera/effects/telegraphs/collision bound to a dead creature.
- Old schema2/3 trusted/local profiles migrate; unknown/future/corrupt profiles still refuse safely; clients cannot grant field rewards.

---

### Task 1: Field content and persistent character growth

**Files:** Create `game/content/{field_content,adventure_growth}.gd`, `game/tests/unit/test_adventure_growth.gd`. Modify `game/content/{monster_tiers,content_registry,progression_content}.gd`, `game/simulation/progression_rules.gd`, `game/network/{hunt_progression,trusted_progression_store,authority_server}.gd`, `services/progression/store.py`, affected legacy-migration fixtures.

**Interfaces:** `FieldContent.SPAWNS` entries `{id,species,pos}`; `FieldContent.apply(base: Dictionary) -> Dictionary`; `Growth.level(xp: int) -> int`, `Growth.progress(xp: int) -> Dictionary` with `{level,have,need}`, `Growth.JOBS` keyed weapon with two definitions. Reducer adds `adventure={xp:0,jobs:{}}`, schema4 and strict preparation `specialize{weapon,id}`. Existing `begin(...tier=field)` admits a field scope; `field_kill{hunt,spawn,generation,species}` uses canonical op `owner:hunt:kill:spawn:generation`, sequential generations stored in hunt.nodes. `finish` closes field without boss counters; field carve/parts/gather/trial are refused.

- [x] Write units checking schema3→4 preserves inventory/revision/ledger, invalid/future profiles refuse; six legal spawn definitions;5 kills→100XP/level2; retry/rebound/skip generation refusal; no boss-counter/rare/essence grants; specialization gate/ownership/preparation/actual stats and immutable resolves.
- [x] Run `godot --headless --path game -s res://tests/run_tests.gd`; Expected: failing assertions for missing growth/field rules, no script errors.
- [x] Implement the exact definitions/reducer/adapter contracts; update trusted profile acceptance/migration and server preparation allowlist, keep reward messages unavailable to clients. FieldContent transform must scale hit geometry and disable last stand.
- [x] Run unit runner plus `python3 -m unittest discover -s services/progression -v`; Expected: zero failures. Commit the task.

### Task 2: Real multi-enemy field simulation

**Files:** Create `game/simulation/field_sim.gd`, `game/tests/unit/test_field_sim.gd`; modify `game/simulation/{hunt_sim,monster_sim}.gd` only for shared opponent/event hooks.

**Interfaces:** `FieldSim.new(kit:Dictionary, world:RefCounted, seed:int, hunter_ids:Array=[1])`; `opponents() -> Array` returns persistent creatures; `creatures` dictionary keyed spawn ID; `generations` tracks each respawn. `monster` remains the selected living target for existing controller/HUD. Field `monster_dead` events identify spawn/generation/species; stable `field_kill` events feed Task1 adapter. Ordinary deaths never set result won; shared three-faint failure still ends the visit.

- [x] Write actual combat units for two live targets damaged by melee/field/pierce/projectile, independently attacking player, target switching, no terminal victory, preserved cooldown/HP, legal30-second respawn with new generation and camp safety. Test shared cast bookkeeping against two targets and default boss behavior.
- [x] Run the unit runner; Expected: assertion that field simulation is missing, then combat-specific failures while developing.
- [x] Implement focused opponent hooks and FieldSim; maintain default single-monster behavior and deterministic event routing; avoid duplicate shields or Surge grants across targets.
- [x] Run unit runner, content contracts, network authority and open-world checks; Expected: zero failures. Commit the task.

### Task 3: Playable field, town growth and delivery

**Files:** Create `game/client/field/{field_scene,field_controller,field_status}.gd`, `field_scene.tscn`, `game/tests/{field_adventure,capture_field_adventure}.gd`; modify `game/client/{main,launcher}.gd`, `game/client/town/town.gd`, minimal monster/HUD/hunter hooks, `tools/check.sh`, export version and current docs.

**Interfaces:** Main gains protected controller/roamer factory hooks whose default behavior is unchanged. Field scene extends Main with multi-enemy views, routed effects, persistent growth status, per-defeat saved loot and failure-only debrief. Town/launcher provide Explore fields and specialization controls. Existing Home/failed-write departure and unfinished-scope recovery remain valid.

- [x] Write SceneTree regression that enters from real town UI, wins ordinary encounters through actual Controls/physics, observes no modal or scene replacement, checks multiple bodies and saved XP/loot, returns to town, specializes, reloads and enters with changed stats; blocked-write retry and duplicate exit produce one scene. Add clean-log trusted-store field integration, no fabricated native-device claims.
- [x] Run `godot --headless --fixed-fps 60 --path game -s res://tests/field_adventure.gd`; Expected: field entry/control assertions fail before implementation.
- [x] Implement field presentation, safe-area layout, target/collision refresh and town growth UI. Add the regression to normal checks, bump Android to code58/name0.36.0-rpg1. Update direction/status/backlog and acceptance evidence.
- [x] Run full `GODOT=... BOT_SEEDS=7,11,42,99,2026 FOREST_BOT_SEEDS=7,11,42,99,2026 bash tools/check.sh --export`, actual field renders and trusted integration. Expected: zero failures, no engine errors, actual artifacts. Commit task source.

## Final review and publication

Fresh independent whole-branch review against the spec and Review Focus; fix Important/Critical findings through reproducing RED→GREEN and the relevant full gate. Verify Android signatures/package/update certificate, exported-content startup, hashes and public assets. Push only `codex/rpg-field-adventure`, draft PR stacked on `codex/hunt-loop-stability`, publish checked prerelease under standing authorization. Record current co-op/dungeon/native-phone gaps explicitly; keep the next slice concrete.
