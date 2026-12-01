# Aetherhunt — Master game design and engineering plan
Status: Proposed baseline **v0.2** (supersedes v0.1) | Android-first | Documentation only, no code yet

> **Owner decision needed:** v0.2 changes the *first shippable game* from an open-world MMORPG to an **online co-op
> hunting action RPG with a shared town**, and makes the MMO features later stages that unlock with evidence. The
> combat, hunting, gear and Aether Evolution identity is unchanged. Rationale and the alternatives considered are in
> [docs/adr/0001-direction-v0.2.md](docs/adr/0001-direction-v0.2.md). Every number in this plan is a hypothesis to test,
> not a promise.

## 1. Identity (what never changes)
A stylised 3D action RPG for phones where you **hunt monsters with responsive, manual, MOBA-style touch combat**,
earn gear and **absorb monster essences that change how your skills work**, and do it **with friends**.

Pillars, in priority order:
1. **Combat that feels great on a touchscreen:** instant response, readable telegraphs, real dodging, aimed skills.
2. **Hunts worth repeating:** a 3–8 minute hunt that plays differently because of the monster, the party and the build.
3. **Builds through Aether Evolution:** essences are sidegrades that change how you play, not bigger numbers.
4. **Better together:** co-op is the heart; solo is fully playable.
5. **Fair:** no pay-to-win, no paid randomness, no auto-play, no mandatory daily chores, no runtime generative AI.

The game must be fun at small scale before it is large. Scale is earned stage by stage (section 12).

## 2. What kind of game this is (v0.2)
- **Genre:** online co-op hunting action RPG (party of 1–4) with a **shared town hub**. Think "monster hunting with
  MOBA controls", not "a seamless world with hundreds of players".
- **Structure:** the town is where you prepare, craft, change weapons and essences, and meet people. Hunts happen in
  **instanced hunting grounds**: bounded, hand-authored areas per region, entered from the town or a world map.
- **Path to MMO (gated, section 12):** stage 1 = many players visible together in the town (social hub); stage 2 =
  larger shared zones with world events and guilds; stage 3 = trading and optional normalised PvP. Each stage starts
  only when the previous one has players who stay, and its server capacity has been measured.
- **Why:** an open-world MMO needs large-scale networking, servers, content volume and live operations far beyond a
  solo developer with AI agents. A co-op hunting game keeps everything that makes the idea special, can be finished,
  costs little to host, and is a proven genre on console and mobile. The MMO goal stays as later stages.

## 3. Core loops
- **Seconds:** move, aim, dodge, attack, read a telegraph, punish a recovery window, combine skills with your party.
- **Minutes (a hunt):** pick a target in town, enter the hunting ground, track and fight monsters, beat the target or
  fail, collect materials and essence.
- **Sessions:** craft or upgrade gear from materials, try a new essence or weapon, take a tougher hunt or a boss,
  invite a friend.
- **Long term:** weapon mastery, the essence collection (the monster book), new regions, harder variants of known
  monsters, cosmetics, and the social town.

First-session hypotheses to test: in control within 30 s; first monster within 60 s; first gear upgrade within 5 min;
first essence within 15 min; first boss attempt within 20 min.

## 4. Combat and controls
- **Camera:** landscape, angled 3D view above and behind the hunter, adjustable zoom within a safe range, occlusion
  handling (fade or cut away walls and trees between the camera and the hunter).
- **Touch layout:** left virtual joystick; right side: basic attack, two aimed skills, one ultimate, dodge, item
  (potion). Tap = assisted target; drag and release = aim a direction or place an area; drag onto the cancel zone =
  cancel. Optional target cycling. Real multi-touch is the priority; keyboard, mouse and gamepad exist for development
  and desktop play.
- **Feel budget:** a visible response on the next frame after input; hit-stop, screen shake (adjustable), clear hit
  sparks and a sound on every hit. Monster attacks always have a readable wind-up and a recovery window. One colour and
  shape language for telegraphs that also works for colour-blind players.
- **Weapon kits instead of classes.** One character can use any weapon; the weapon *is* the kit (3 skills + ultimate),
  changed in town. No mandatory alts, one character's progress always matters, and each new weapon costs one
  animation set and one kit instead of a whole class.
  - **Sword and Shield** (first, P1): cleave, shield dash, guard / ultimate.
  - **Staff** (P4): bolt, frost area, burst.
  - **Bow** (P4, only if the Staff passes its gate): shot, trap, volley.
  - Later candidates: twin blades, mace (support), summoner horn. One weapon must feel excellent before the next.
- **Weapon mastery:** using a weapon unlocks its skill variants and cosmetic rewards, not raw stats.

## 5. Signature mechanic: Aether Evolution
Monsters drop **species-specific essence**. An equipped essence alters one skill or adds a passive, **always with a
trade-off**. Examples: Wolf: the dash becomes a short shadow dash with a longer cooldown. Golem: temporary armour at a
movement cost. Ember Drake: the guard is replaced by a fire cone.
- Start with **one essence slot**; open the second only after playtests show players understand one.
- **Discovery is deterministic:** the first time you beat a species (after its intro encounter) you get its essence.
  Rare variants use bounded randomness with a pity counter. Nothing random is ever sold.
- **No runaway stacking:** essences carry explicit tags; stacking rules and cooldown floors are enforced in data and
  covered by tests. Combinations are sidegrades, never mandatory upgrades.
- The **monster book** records species, essences found and mastery: a collection goal that also teaches the bestiary.
- Prototype set: Wolf, Golem, Ember Drake.

## 6. Monsters and hunts
- **Monster families share a skeleton.** Each family has one rig and one core animation set (idle, walk, run,
  wind-ups, 2–3 attacks, hit reaction, stagger, death). Species are variants of a family: mesh, materials, scale,
  moves and behaviour. This is what makes a large bestiary affordable for a small team.
  - Quadruped: wolf, boar, wingless drake.
  - Small biped: goblin, imp, bandit.
  - Heavy biped: golem, ogre.
  - Flyer (later): bat, wyvern.
- **Behaviour:** data-driven state machines (patrol, notice, approach, telegraph, attack, recover, flee, enrage) with
  readable timing. Difficulty comes from timing, positioning and combinations, not raw stat inflation.
- **Hunts:** a target monster plus wildlife and small packs in a bounded area; 3–8 minutes; scales with party size
  (health and extra monsters, not damage spikes). Failing is cheap: you keep most materials and lose time.
- **Bosses:** phases with warning, attack, vulnerability and adds. First boss: **Goblin King** (small biped family).

## 7. World and content
- **Aetherhaven** (safe town hub). Regions, each a set of hunting grounds: Emerald Forest (1–10), Forgotten Ruins
  (11–20), Frostpeak (21–30), Dragonlands (31–40), Shadowlands (41–50), Celestial Realm (51–60), the Void (endgame).
- Hand-authored modular landmarks and curated encounters. Procedural decoration only if reproducible and performant.
- **First content:** one forest clearing (P1); then the town plus a forest hunting ground, three families (wolf,
  goblin, golem), the Goblin King, one quest chain, 10–15 items, level cap 5, 1–3 essences (P2).
- Later, behind gates: a world map with more grounds, dynamic events, gathering, hidden caves, four-player dungeons,
  world bosses, guilds. Safe PvE never risks equipped gear.

## 8. Progression and economy
- **Levels:** XP from hunts and quests; next-level XP = round(100 × level^1.5) as a starting hypothesis; a low level
  cap per region; avoid endless vertical inflation.
- **Gear from materials (craft, don't gamble):** monsters drop materials; gear is crafted and upgraded from them.
  Random drops add rare materials and variants, but a player can always work towards a specific piece. Slots: weapon,
  armour and boots first; helmet, gloves, necklace and two rings later. Rarities: start with three (common, uncommon,
  rare) with distinct looks; epic, legendary and mythical later.
- Drop-rate example (hypothesis, tune by simulation and playtests): after an eligible kill, 70% nothing extra, 22%
  common, 7% uncommon, 1% rare; the quest guarantees the first upgrade; bosses guarantee meaningful progress.
- **Items:** templates are immutable and versioned; each item instance has an owner, rolled attributes, a source and
  a time.
- **No trading at launch.** Items and materials are bound to the account. This removes duping, real-money trading and
  bot incentives, and means cheating mostly harms only the cheater. Trading is a late, gated stage (section 12).
- **Gold** is earned in play; it is spent on crafting, upgrades and cosmetic services. No destructive upgrade
  randomness.
- **Monetisation (decided at P5 with evidence):** cosmetics only (outfits, weapon skins, town decorations, emotes),
  optionally a cosmetic season pass or a premium price. Never equipment power, essences or loot odds. Servers cost
  money, so monetisation must at least cover hosting. No revenue forecast before retention data.

## 9. Online model and authority
- **Development (P0–P2):** everything local, through a local-authority adapter; local saves exist for development only.
- **From P3:** progress (profile, items, materials, essences, mastery) is **held by the server**; the phone shows it.
- **Co-op hunts:** a **headless Godot server** runs each hunt authoritatively (movement validation, combat, damage,
  deaths, drops). Clients predict their own movement and skills and the server corrects them; other players and
  monsters are interpolated. Provisional 20 Hz simulation; benchmark before locking it.
- **Solo hunts:** may run with local authority on the phone; the server grants only rewards that pass plausibility
  checks (hunt duration, monster set, bounded drop tables, rate limits, one reward per hunt ID). With no trading this
  is acceptable for the alpha; move solo hunts onto the server if abuse or harm to co-op appears.
- **Never trust the client** with rewards, inventory, HP, damage or claimed time. Reward events are idempotent (unique
  IDs); grants and consumes are atomic.
- **Transport, chosen by test, not assumption:** the P3 spike starts with **WebSocket over TLS (wss)**: encrypted by
  default, works through mobile networks and proxies, simple to host. Exit criteria (measured): at 100 ms round trip
  with 2% packet loss, an aimed skill resolves on the server within 150 ms at p95, with no stall over 250 ms more than
  once a minute; also run 0 and 200 ms with 1% and 5% loss. If it fails, try **UDP** (ENet with DTLS, or WebRTC data
  channels) on the same tests. No transport is assumed encrypted until verified.
- **Accounts, friends, parties, storage:** default candidate **Nakama** (open source) with **PostgreSQL**, checked in a
  one-day trial at P3 against a small first-party service; choose on effort, security and hosting cost. One authority
  per piece of state: hunt simulation in Godot servers, account state in the backend, never both.
- **Session tickets:** the backend issues short-lived, single-use, scoped tickets; hunt servers verify them over an
  authenticated channel. Long-lived credentials never travel over gameplay traffic.

## 10. Art, animation and audio (built for a small team)
- **Art direction:** low-poly stylised, toon or soft-flat shading, a limited palette per region, strong silhouettes,
  big readable shapes. Chosen because it is affordable to make, reads on small screens and runs well on mid-range
  phones. Original work only: no copied characters, maps, names, UI or assets.
- **Telegraph language:** one consistent colour and shape system for danger (wind-up, area, imminent hit), checked for
  colour blindness.
- **Pipeline:** Blender (models, rigs, animation) → glTF 2.0 → Godot; Krita and Material Maker for textures; rig
  families (section 6) and a modular kit per region.
- **Animation:** hand-keyed key poses for the player's weapons, where feel matters most, plus AI-assisted motion where
  it passes evaluation (section 11). A hand stylisation pass: bigger anticipation, snappier contact frames.
- **Audio:** Audacity for sound effects; every hit, dodge and telegraph has a sound. Original music per region and boss;
  AI-generated music is allowed if licence and originality checks pass (section 11). Keep downloads small: a few
  short, compressed loops.

## 11. AI-assisted toolchain (development only, never at runtime)
| Tool | Use | Licence (as verified on 2026-12-01) | When |
|---|---|---|---|
| Godot MCP (Coding-Solo/godot-mcp) | Lets the coding agent open, run and inspect the Godot project and read its errors, tightening the build-test-fix loop | MIT | Evaluate at P0; keep it only if it beats plain headless Godot commands |
| MotionBricks (NVlabs/motionbricks) | Generates humanoid motion to retarget onto our rigs, as a starting point for animation | Code Apache 2.0; **models under the NVIDIA Open Model Agreement: read it before any use**; the bundled sample motions are evaluation-only and **must never ship** | Evaluate at P1 on one player attack and one creature run; needs an NVIDIA GPU with TensorRT (tested by its authors on x86-64) |
| ACE-Step 1.5 (ACE-Music/ACE-Step-1.5) | Original music loops for the town, regions and bosses | MIT (code and model weights) | P2 onwards; check each track for similarity to existing music; disclose AI use where a store requires it (e.g. Steam) |
| Coding agents (Claude, Codex) | Design, code, review, tests, content tooling | n/a | Throughout, under AGENTS.md |

Rules: record every tool, model and generated asset in `docs/ASSET_LICENSES.md` (source, licence, date, purpose).
A person reviews and edits generated output before it ships. No paid tools without owner approval. Unreal-based tools
are out of scope (engine decision in the ADR).

## 12. Roadmap and gates
Each phase ends with a demo and a written result in `docs/STATUS.md`; the owner approves before the next phase starts.
No dates are promised: a solo developer with agents needs many months for an alpha.

- **P0 Foundation.** Verify the toolchain (exact Godot stable version, renderer and Android export on the owner's
  phones, JDK and SDK, test framework, Godot MCP); a minimal Godot project; a boot scene, greybox clearing, camera,
  controllable hunter, and an input layer with touch joystick and desktop controls; headless import and smoke test;
  a debug APK if the toolchain allows. **Gate:** a clean checkout builds and runs from documented commands; no
  dependency ambiguity.
- **P1 Combat slice.** Sword and Shield: movement, basic attack, one aimed skill, dodge; one wolf with a telegraphed
  attack; kill, drop, respawn; hit feedback (hit-stop, spark, sound). Evaluate MotionBricks. Bot tests for input and
  combat timing. **Gate:** 3–5 testers on a physical Android phone say the 5-minute hunt is fun and want another go;
  no stuck inputs, crashes or collision problems.
- **P2 Solo hunt loop.** The town, three families (wolf, goblin, golem), the Goblin King, one quest chain, crafting and
  equipping (10–15 items), level cap 5, the first essence, the monster book, local development save. **Gate:** a
  15–20 minute loop people repeat; deterministic tests for XP, drops, crafting and essence rules; no duplicate rewards.
- **P3 Online spike.** A headless hunt server; 2–4 clients in one co-op hunt; the transport test against the section 9
  criteria; accounts and server-held progress; reconnect; idempotent rewards across disconnects and retries; forged
  requests rejected. **Gate:** every client agrees on the outcome; measured latency and loss meet the criteria; no
  lost or duplicated items after a server restart.
- **P4 Co-op alpha.** The Staff (then the Bow if the Staff passes), the whole Emerald Forest (about 6 species across 3
  families, 2 bosses), parties, friends and invites, simple matchmaking, minimal opt-in telemetry, crash reports,
  automated builds, hosting on a small server (paid: owner approval). **Gate:** stable 4-player hunts; a 20-player
  concurrent load test with measured CPU, memory and bandwidth; backup and restore tested; no known critical exploit.
- **P5 Closed alpha.** Invite-only: onboarding, balance, heat, accessibility, moderation tools, the monetisation
  decision. **Gate:** testers keep coming back (retention targets are set before the alpha starts).
- **P6 MMO stage 1: social town.** Many players (a measured target, around 20–50 per town instance) see each other,
  emote, chat (moderated) and form parties. **Gate:** alpha retention holds and the town load test passes.
- **P7 MMO stage 2 and beyond:** larger shared zones and world events, guilds; then trading (only after transactional
  integrity, fraud and bot defences are proven); optional normalised arena PvP. Battle royale and ranked 5v5 are not
  planned; revisit only with strong evidence.

## 13. Technical architecture
- **Engine:** Godot 4 stable with GDScript (exact version verified and pinned at P0). Renderer chosen at P0 from real
  tests on the owner's phones and a mid-range target (Mobile vs Compatibility).
- **Platforms:** Android first; desktop for development; iOS later (needs a Mac and a paid Apple developer account:
  owner approval).
- **Code structure:** simulation rules (combat, cooldowns, damage, drops, essences, XP, crafting) are pure, data-driven
  and independent of scenes, rendering and transport, so the same rules run in the client, the server and the tests.
  Typed definitions (Resources) with stable IDs for weapons, skills, essences, monsters, items, quests and regions.
- **Determinism where it pays:** seeded randomness for drops and encounter variety, so tests and server checks can
  reproduce results. Physics is not assumed to be deterministic across devices.
- **Repository layout (proposed):**
  ```
  game/              Godot project (project.godot, scenes, scripts, assets)
  game/simulation/   pure rules + unit tests
  game/client/       input, camera, HUD, animation, effects, audio
  game/server/       headless hunt authority, transport adapters
  game/content/      validated data (weapons, essences, monsters, items, quests)
  backend/           account/progress service or Nakama runtime, migrations
  infra/             local compose, example env, deployment docs (no secrets)
  tests/             integration, bot and load tests, fixtures
  tools/             asset import/validation and build scripts
  docs/              ADRs, status, backlog, toolchain, asset licences, test reports
  .github/workflows/ headless checks and builds
  ```
- Git LFS only when needed. Never commit caches, keystores, secrets, private infrastructure details or huge binaries.

## 14. Quality, testing and performance
- **Budgets (provisional):** mid-range Android, landscape, 30 FPS sustained (p95 frame time ≤ 33.3 ms), a 60 FPS option
  on capable phones, a 20-minute heat session, peak memory under 1 GB, APK under 200 MB. Server: tick p95 under 50 ms at
  target load. Revise with profiler data; record device, build, renderer and results.
- **Automated:** headless import/parse; unit tests for damage, cooldowns, XP, drops, crafting and essence stacking;
  input-state tests (cancel, pause, multi-touch); inventory invariants; malicious and duplicate requests; 2–4 client
  integration; restart and backup restore.
- **Bot playtests:** scripted hunters play real hunts through the same input layer, to catch regressions, stuck states
  and balance outliers at scale before people play. Throttled-CPU runs catch performance regressions.
- **Manual:** touch feel, camera comfort and occlusion, HUD safe areas, low FPS, network transitions, accessibility,
  first-session understanding. Emulator results are never reported as device results.
- **Never** mark unrun tests as passed or publish invented benchmarks.

## 15. Hosting and operations
- Development services run locally only (loopback or LAN); nothing is exposed publicly without owner approval.
- Alpha hosting on a small rented server or a machine the owner controls; **never depend on someone else's personal
  computer** for availability. Paid hosting needs owner approval.
- Before any public test: backups with tested restores, rate limits, abuse reporting and moderation, uptime monitoring
  that alerts the owner, crash reporting, versioned migrations, and a way to roll back a bad release.

## 16. Lessons carried over from the owner's previous game
- Deterministic rules plus server-side replay or plausibility checks make rewards trustworthy. **Whenever the client
  starts sending a new kind of action or field, update the server's checker in the same change.**
- Bot playtests and end-to-end sweeps find real bugs that unit tests miss; keep them in the repo and run them per change.
- When two devices hold different progress, **ask the player which to keep**; never overwrite silently.
- Measure performance on a throttled CPU before and after visual changes.
- Visual clarity beats decoration: one obvious focus at a time, feedback readable at a glance.
- Hosting that relies on one person's machine will go down; plan monitoring and a backup route.

## 17. Top risks
| Risk | Mitigation |
|---|---|
| Scope creeps back towards a full MMO | Stage gates (section 12); MMO features only with evidence |
| Combat does not feel good on touch | P1 is only about feel; physical-device testing; the feel budget |
| Animation and content volume | Rig families, modular kits, weapon kits, AI-assisted motion (if it passes evaluation), species variants |
| Networked combat feels laggy | Prediction, server reconciliation, transport chosen by measured exit criteria |
| Mid-range phone performance and heat | Low-poly art, renderer chosen by device tests, profiling every phase |
| Server and hosting cost | Small parties, instanced hunts, no trading; monetisation decided at P5 |
| Cheating and economy abuse | Server-held progress, no trading at launch, idempotent rewards, plausibility checks |
| Licence or originality problems | Licence register, human review of all generated assets, trademark check of the name |

## 18. Agent workflow and approvals
Claude leads design and architecture; Codex is an independent implementation and review partner; local agents take
bounded content and test tasks. One writer per file or branch. Work is logged in `docs/STATUS.md`, decisions in
`docs/adr/`, tasks in `docs/BACKLOG.md`. Changing the architecture, adding paid services, exposing ports, publishing
builds or buying assets needs owner approval. The owner is the product decision maker and verifies real mobile
playability.
