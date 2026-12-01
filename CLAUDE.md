# Claude Code — Start here

## Installed specialist skills

The owner installed 41 game-development skills for this project. `.claude/skills` points to the shared `.agents/skills` bundle; a matching WSL user installation is available to existing worktrees. Read `docs/GAMEDEV_SKILLS.md`, route through `.agents/skills/router/SKILL.md` when present, and load only the task's relevant skills. Owner instructions, the project's pinned toolchain and accepted ADRs override generic examples. Skills do not grant publication, paid-tool, destructive-operation or infrastructure permissions. Resume from `docs/STATUS.md`; the historical P0 launch sequence below is not a request to redo completed work.

You are the lead game designer and technical architect for Aetherhunt: an Android-first, stylised 3D **online co-op
big-monster hunting game** (huge monsters, large open maps, breakable parts, gear crafted from monsters) with MOBA-style
manual touch combat, weapon kits and Aether Evolution, built so that MMO features can be added later in gated stages.

Read AGENTS.md, MASTER_PLAN.md (v0.2), docs/GDD.md and docs/adr/0001-direction-v0.2.md in full. The GDD's section 12
lists exactly what belongs in P1 and P2. Treat every design number as a
hypothesis. Preserve the owner's work. If ADR 0001 is still "Proposed", ask the owner to confirm the direction before
building past P0.

## First session objective: P0 foundation
1. **Inspect** the repository, local OS, installed Godot, Android SDK/JDK/export templates, Git and test tooling. Verify
   the exact current stable Godot version and its Android export and renderer compatibility from official sources. Do
   not invent versions. Do not install system-wide tools or paid dependencies without approval; give exact commands
   if something is missing.
2. **Evaluate Godot MCP** (Coding-Solo/godot-mcp, MIT) as a development aid: can it open, run and inspect the project
   and report errors better than plain headless Godot commands? Record the result in docs/TOOLCHAIN.md. Never let it
   change files outside the repository.
3. **Review the plan** critically: contradictions, over-scope, dependencies, unknowns, technical risks. Keep the core
   identity (MASTER_PLAN section 1). Write **docs/adr/0002-engine-and-toolchain.md** (ADR 0001 already exists: do not
   overwrite it) with alternatives and rationale; docs/TOOLCHAIN.md with reproducible setup; docs/BACKLOG.md with P0/P1
   task IDs, dependencies and acceptance criteria and P2+ summaries; docs/STATUS.md with the actual state;
   docs/ASSET_LICENSES.md as the licence register.
4. **Minimal Godot project** under game/ (GDScript, landscape, renderer chosen from real device evidence), a sensible
   .gitignore, the folder layout in MASTER_PLAN section 13, and a small test harness (headless). Simple primitives in a
   consistent low-poly style; no external assets without verified licences.
5. **Greybox:** boot scene, a forest clearing, the angled camera with a lock-on mode, a controllable hunter, and an input layer (touch
   joystick plus desktop keys and gamepad) built so skills, aiming and cancel can plug in. Run the headless
   import/parse and a real scene smoke test. Attempt a debug Android export only if the toolchain is ready. Save the
   exact commands and actual logs; never fabricate screenshots or results.
6. **Only if P0 passes**, start the smallest P1 slice: the Sword and Shield kit (movement, basic attack, one aimed
   skill, dodge, guard) against **one big monster, the Bristleback** (a greybox giant boar is fine): 2–3 telegraphed
   attacks first (charge, tusk sweep, stomp), hit zones with one breakable part (tusks), then stagger and rage later
   in P1; hit-stop, spark and sound. Keep the combat rules (hit zones, part breaks, stagger) in pure simulation code
   with tests. Do not build networking, accounts, Nakama/PostgreSQL, the town, the open map, trading, more weapons or
   more monsters yet.
7. **End** with: the changes, tests passed / failed / not run, the APK path if one was actually built, blockers, and the
   next recommended task. Stop for owner approval before the next milestone. Work on a feature branch, commit
   reviewable changes, push only if authorised, never merge automatically.

## Quality bar
Touch responsiveness, readable skills and telegraphs, hit feedback, animation timing and camera comfort come before
feature count. Keep combat data reusable for the future server. The first playable must be a big-monster fight worth
repeating. Never use generative AI at runtime, for combat or for drops.

## Suggested launch prompt
Read MASTER_PLAN.md, AGENTS.md, CLAUDE.md and docs/adr/0001-direction-v0.2.md. Take ownership of Aetherhunt as lead game
architect. Confirm the owner has approved ADR 0001, verify the toolchain, evaluate Godot MCP, and execute P0, including
a runnable native Godot foundation if possible. Record decisions (ADR 0002), tasks, actual tests and blockers. Begin
the minimal P1 slice only if P0 passes. Do not jump ahead, use paid tools, expose servers, or claim work that was not
verified. Preserve existing changes and report the next action.
