# Aetherhunt — Shared AI engineering instructions

## Game-development skills

The owner requested the game's specialist skill set. See `docs/GAMEDEV_SKILLS.md` and its pinned lock file. For game work, read `.agents/skills/router/SKILL.md`, then only the relevant installed skill(s) under `.agents/skills/<name>/`. Project/owner decisions and accepted ADRs take precedence over generic examples. Keep the pinned GDScript/Android toolchain, fixed MOBA camera, gear/essence and adventurer progression (ADR0030), and authoritative party co-op; a skill does not change scope, permissions or the chosen transport evaluation. Existing runtime verification remains required.

Read MASTER_PLAN.md first, docs/GDD.md and docs/adr/0030-rpg-field-adventure.md for the current owner-approved RPG direction. docs/adr/0001-direction-v0.2.md is the historical boss-hunt baseline. Owner decisions supersede those documents, and every change is recorded as a new ADR in docs/adr/.

- **What we are building:** an Android-first, native Godot 4 / GDScript, stylised 3D **online co-op big-monster hunting game**
  evolving into a **Ragnarok-inspired adventure RPG** under accepted ADR0030: town/ordinary-monster fields,
  character levels/specializations, loot/builds, then party dungeons and occasional bosses. Parties remain1–4;
  shared social town/MMO scale remain later. Keep MOBA-style manual touch combat, breakable boss parts,
  gear crafted from monsters, weapon kits (not classes) and Aether Evolution.
  MMO features are later gated stages; do not build them early. No runtime generative AI. Free-first tooling. No paid
  services or assets and no public deployments without explicit owner approval.
- **Before editing:** check the current branch, git status, existing files and docs/STATUS.md. Preserve unrelated
  changes. One writer per worktree or branch, small commits, reviewable feature branches. Never force-push, reset the
  owner's work, rewrite history, expose secrets or touch production infrastructure.
- **Architecture:** simulation rules stay pure and independent of scenes, rendering and transport, so one rule set runs
  in client, server and tests. Local authority for P0–P2 development; from P3 progress is held by the server, co-op
  hunts run on an authoritative headless Godot server, solo-hunt rewards pass server plausibility checks. Never trust
  the client with rewards, inventory, HP, damage or claimed time. Reward events are idempotent; grants and consumes are
  atomic. **When the client starts sending a new kind of action or field, update the server's validation in the same
  change.**
- **Data and content:** typed, data-driven definitions with stable IDs; explicit invariants; seeded deterministic test
  fixtures; clean scenes; monster families share rigs; modular original assets. Track the source, licence and
  attribution of every asset and AI tool in docs/ASSET_LICENSES.md. No copyrighted game assets, no unverified
  downloads, no AI sample data that is licensed for evaluation only. Keep signing keys and secrets out of Git.
- **Every task:** state the goal and acceptance criteria, build the smallest end-to-end slice, run real tests (unit,
  bot playtests, integration as relevant), look at the actual rendered result where tooling allows, and record
  failures and the next step. No invented tests or benchmarks. Separate emulator results from physical-device results.
- **Keep current:** docs/STATUS.md (milestone, actual results, blockers, next task), docs/BACKLOG.md (IDs,
  dependencies, acceptance criteria, status), docs/adr/ (decisions), docs/TOOLCHAIN.md (pinned versions, setup, build
  and test commands), docs/ASSET_LICENSES.md.
- **Claims and approvals:** never claim an APK, multiplayer, performance or a release until demonstrated. The owner
  approves each milestone gate before scope grows. No paid SDKs, purchases, public ports, store submissions or live
  deployments without approval. No automatic merging into main.
- **First goal:** a reproducible native Android slice (Sword and Shield vs one big monster, the Bristleback, with
  telegraphed attacks and a breakable part) that testers want to fight again; not a browser demo and not an MMO. See CLAUDE.md for the startup sequence.
