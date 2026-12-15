# Aetherhunt — Master game design and engineering plan

> **Current owner-approved direction (2026-12-12, ADR0030):** Ragnarok-inspired adventure RPG. Mossbrook connects to freely explorable ordinary-monster fields, persistent adventurer levels and kit specializations, collectible loot/equipment/builds, then party exploration/dungeons and occasional bosses. Android and1–4-player parties remain the initial target. Current implementation includes local and authoritative party fields, Thornveil Barrow, Ember Ridge, cards and online preparation; field patrols now feed early crafting. Physical-phone acceptance and public hosting remain unverified/unimplemented; see docs/STATUS.md for checked releases. `docs/superpowers/specs/2026-12-12-rpg-field-adventure-design.md` supersedes the boss-only/no-character-level portions of the v0.2 baseline below. Do not restart the old plan or claim that this pivot completes online co-op.

Status: Accepted direction **v0.2** (supersedes v0.1; ADR 0001) | Android-first | P1 implemented; see docs/STATUS.md for current verification and device gate

> **Latest delivery priority (ADR 0005):** the owner confirmed mechanics first, including authoritative 1–4-player co-op and persistent progression in party copies of freely explorable maps. Finish and validate a complete greybox loop before substantial graphics and roster expansion. The concrete foundation scope is under review in `docs/superpowers/specs/2026-12-01-mechanics-foundation-design.md`; existing phone/quality results are not waived or assumed passed.

> **Accepted direction (ADR 0001):** v0.2 makes the first shippable game an **online co-op big-monster hunting game**: hunt
> huge monsters with friends across large open maps, using MOBA-style touch controls, and wear what you hunt. MMO
> features (a shared social town, shared zones and world events, guilds, trading) become later stages unlocked by
> evidence. Rationale and alternatives: [docs/adr/0001-direction-v0.2.md](docs/adr/0001-direction-v0.2.md). Every
> number here is a hypothesis to test, not a promise.
>
> **The detailed game design** (every weapon kit, the monster roster with attacks and parts, essences, statuses, Team
> Surge, the town, progression, story and the first hour) is in [docs/GDD.md](docs/GDD.md). This plan sets direction,
> architecture and gates; the GDD sets what is fun. If they disagree, raise it with the owner.

## 1. Identity (what never changes)
**Fight huge monsters with friends, on a phone, with controls that feel as good as a MOBA.** Track a giant beast
across a living open map, read its attacks, break its horns and tail, and craft gear from what you hunt. Each monster
also gives its **Aether essence**, which changes how your skills work.

Pillars, in priority order:
1. **Big monsters are the stars:** every hunt is a fight against a large, readable, impressive creature.
2. **Combat that feels great on a touchscreen:** instant response, clear telegraphs, real dodging, aimed skills.
3. **Hunts worth repeating:** the monster, the map, the party and the build make each hunt play differently.
4. **Builds through Aether Evolution:** essences are sidegrades that change how you play, not bigger numbers.
5. **Better together, fine alone:** co-op is the heart; solo is fully playable.
6. **Fair:** no pay-to-win, no paid randomness, no auto-play, no mandatory daily chores, no runtime generative AI.

The game must be fun with one monster before it has thirty. Scale is earned stage by stage (section 12).

## 2. What kind of game this is (v0.2)
- **Genre:** online co-op **big-monster hunting** action RPG (party of 1–4) with a **shared town**, in the spirit of
  the hunting genre (large open maps, huge monsters, gear crafted from them), with **MOBA-style touch controls**
  instead of complex combos. All characters, monsters, maps, names, UI and assets are original.
- **Structure:** in town you prepare, craft, change weapons and essences, and meet people. A hunt takes your party into
  its own copy of a **large open map** (one or two per region), explored freely without loading screens, where big
  monsters roam, feed, sleep, fight each other and flee to their nests.
- **Path to MMO (gated, section 12):** stage 1 = many players visible together in the town; stage 2 = shared open maps
  with world events (e.g. many parties against a colossal world monster) and guilds; stage 3 = trading and an optional
  normalised arena. Each stage starts only when the previous one keeps players and its server capacity is measured.
- **Why not MMO first:** a shared open world for hundreds of players needs large-scale networking, servers, content
  volume and live operations far beyond a solo developer with AI agents. Party-sized open maps give the same "big world,
  big monsters, friends" feeling, can be finished, and cost little to host.

## 3. Core loops
- **Seconds:** move, aim, dodge, attack, read a telegraph, punish a recovery window, hit a weak part, combine skills
  with the party.
- **A hunt (about 6–12 minutes):** pick a target in town → arrive at the camp → track it (footprints, sounds, Aether
  wisps that lead you) → fight → it changes area, enrages, flees to its nest when weak → finish it → collect materials
  from the body and from broken parts.
- **Sessions:** craft or upgrade gear from monster parts, try a new essence or weapon, take on a tougher or variant
  monster, invite a friend.
- **Long term:** a full armour set from each monster, weapon mastery, the monster book (every species, essence and
  part), new regions, rank-ups that unlock tougher monsters, cosmetics, and the social town.

First-session hypotheses to test: in control within 30 s; first big monster seen within 2 min; first part broken within
the first hunt; first crafted gear within 10 min; first essence within 15 min.

## 4. Combat and controls
- **Camera:** landscape, fixed-angle 3D view from above (MOBA style: it never turns), adjustable zoom. The hunted
  monster is targeted automatically; the camera frames it and pulls back for large monsters; occlusion handling fades
  walls and trees between the camera and the hunter (ADR 0003).
- **Touch layout:** left virtual joystick; right side: basic attack, two aimed skills, one ultimate, dodge, item
  (potion); buttons sized for thumbs. Hold attack to keep attacking (walks in when out of reach). Tap = assisted target; drag and release = aim a direction or place an area; drag onto the cancel
  zone = cancel. Keyboard, mouse and gamepad exist for development and desktop play; real multi-touch is the priority.
- **Fighting big monsters:** a large monster is several **hit zones** (head, horns or tusks, legs, tail, wings). Aimed
  skills and positioning decide which part you hit; each part has its own damage and break threshold. Breaking a part
  weakens an attack (e.g. broken tusks shorten the gore) and gives rarer materials. Monsters **stagger** when a part
  takes enough damage and **topple** after repeated staggers, opening a damage window for the whole party.
- **Feel budget:** a visible response on the next frame after input; hit-stop, adjustable screen shake, clear hit
  sparks and a sound on every hit, bigger feedback on part breaks. Every monster attack has a readable wind-up and a
  recovery window; one colour and shape language for telegraphs, also readable for colour-blind players.
- **Weapon kits instead of classes.** One hunter can use any weapon; the weapon *is* the kit (3 skills + ultimate),
  changed in town. Each new weapon costs one animation set and one kit instead of a whole class.
  - **Sword and Shield** (first, P1; Vanguard): Cleave, Shield Charge, guard with perfect-guard counter; ultimate
    Bulwark Slam.
  - **Aether Staff** (P4; Controller): Frost Field, Arc Bolt, Blink; ultimate Starfall.
  - **Hunter's Bow** (P4 if the Staff passes its gate; Marksman): Snare Trap, Piercing Shot, Roll Shot; ultimate Rain
    of Arrows.
  - Later: **Great Hammer** (Breaker), **Twin Blades** (Striker), **War Horn** (Support). One weapon must feel
    excellent before the next. Full kits in [docs/GDD.md](docs/GDD.md) section 3.
- **Weapon mastery:** using a weapon unlocks skill variants and cosmetic rewards, not raw stats.

## 5. Signature mechanic: Aether Evolution
Every big monster carries **Aether**. Hunting one gives its **species essence**; equipping it alters one skill or adds a
passive, **always with a trade-off**. Examples: Bristleback: your dash becomes a short charge that knocks small
monsters back, with a longer cooldown. Moss Golem: temporary armour at a movement cost. Ember Drake: the guard is
replaced by a fire cone.
- Start with **one essence slot**; open the second only after playtests show players understand one.
- **Discovery is deterministic:** the first time you defeat a species you get its essence. Rare variants use bounded
  randomness with a pity counter. Nothing random is ever sold.
- **No runaway stacking:** essences carry explicit tags; stacking rules and cooldown floors are enforced in data and
  covered by tests. Combinations are sidegrades, never mandatory upgrades.
- The **monster book** records species, parts broken, essences found and mastery.
- Prototype set: **Bristleback, Moss Golem, Ember Drake**.

## 6. Monsters and hunts
- **Large monsters are the core.** Each is 2–6 times the hunter's height, with 4–8 telegraphed attacks, breakable parts,
  a rage state, staggers and topples, a territory, a nest and habits (roam, feed, rest, sleep, fight rivals).
- **Monster families share a skeleton.** One rig and core animation set per family; species and variants change the
  mesh, materials, scale, element, moves and behaviour. This is what makes a growing roster affordable.
  - **Heavy beast** (large quadruped): **Bristleback** (giant boar, first monster) → Ironhide (armoured variant).
  - **Drake** (flightless winged lizard): **Ember Drake** (fire) → Rime Drake (frost).
  - **Colossus** (heavy biped): **Moss Golem** → Ruin Golem.
  - Later: Wyvern (flying), Serpent (long body), apex monsters per region.
- **Wildlife:** small creatures (forest wolves, goblin scavengers, critters) on one or two small rigs make maps feel
  alive, give minor materials and can join a fight, but are never the main event.
- **Behaviour:** data-driven state machines (roam, notice, approach, telegraph, attack, recover, enrage, flee, sleep,
  turf war) with readable timing. Difficulty comes from timing, positioning and attack combinations, not stat inflation.
- **Hunts scale with party size** through health and stagger thresholds, not damage spikes. Failing is cheap: you keep
  part of what you collected and lose time.
- **Variants and ranks:** tougher versions (stronger, new moves, element) of known species extend content cheaply.

## 7. World and content
- **Aetherhaven** (safe town hub). Regions, each with one or two large open hunting maps and their own monsters, ordered
  by hunter rank: Emerald Forest, Forgotten Ruins, Frostpeak, Dragonlands, Shadowlands, Celestial Realm, the Void
  (endgame).
- Maps are hand-authored with modular landmarks: several connected areas (clearings, rivers, caves, cliffs, nests),
  a camp, gathering spots and shortcuts. Procedural decoration only if reproducible and performant.
- **First content:** one arena-sized forest clearing (P1); then the town, the Emerald Forest open map, three big monsters
  (Bristleback, Moss Golem, Ember Drake as the apex), forest wildlife, one quest chain, gear sets, 1–3 essences (P2).
- Later, behind gates: more maps and regions, dynamic events, gathering, hidden caves, world monsters for many parties,
  guilds. Safe PvE never risks equipped gear.

## 8. Progression and economy
- **Power comes from gear, not levels.** No character stat levels: you get stronger by crafting better gear from the
  monsters you hunt, choosing essences, and mastering weapons. **Hunter rank** (earned by completing hunts) unlocks
  tougher monsters and regions. This avoids stat inflation and keeps every hunt meaningful.
- **Wear what you hunt:** each big monster has a weapon and an armour set made from its materials (hide, scales,
  tusks, horns, cores). Armour slots at launch: helm, body, boots, with a 3-piece set bonus that is a sidegrade. Part
  breaks give rarer materials.
- **Rewards:** carving the defeated monster, broken parts, hunt rewards and gathering. Random rare materials exist,
  but a player can always work towards a specific piece. Rarities: start with three (common, uncommon, rare) with
  distinct looks; more later.
- Reward example (hypothesis, tune by simulation and playtests): every hunt gives guaranteed hide-tier materials; each
  broken part guarantees that part's material; a rare material (e.g. a drake core) has about a 10–15% chance per hunt
  with a pity counter. Do not treat these as final.
- **Items:** templates are immutable and versioned; each item instance has an owner, rolled attributes, a source and a
  time.
- **No trading at launch.** Items and materials are bound to the account. No duping, real-money trading or bot
  incentives, and cheating mostly harms only the cheater. Trading is a late, gated stage (section 12).
- **Gold** is earned in play and spent on crafting, upgrades and cosmetic services. No destructive upgrade randomness.
- **Monetisation (decided at P5 with evidence):** cosmetics only (outfits, armour and weapon skins, town decorations,
  emotes), optionally a cosmetic season pass or a premium price. Never equipment power, essences or reward odds.
  Servers cost money, so monetisation must at least cover hosting. No revenue forecast before retention data.

## 9. Online model and authority
- **Development (P0–P2):** everything local, through a local-authority adapter; local saves exist for development only.
- **From P3:** progress (hunter rank, gear, materials, essences, mastery, monster book) is **held by the server**.
- **Co-op hunts:** a **headless Godot server** runs each hunt authoritatively (the monster's AI, hit zones, part
  breaks, damage, deaths, rewards). Clients predict their own movement and skills and the server corrects them;
  monsters and other hunters are interpolated. A hunt has few entities (one or two big monsters, some wildlife, up to
  four hunters), which keeps bandwidth and server cost low. Provisional 20 Hz simulation; benchmark before locking it.
- **Solo hunts:** may run with local authority on the phone; the server grants only rewards that pass plausibility
  checks (hunt duration, monster, broken parts within what that monster has, bounded reward tables, rate limits, one
  reward per hunt ID). With no trading this is acceptable for the alpha; move solo hunts to the server if abuse appears.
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
- **Art direction:** low-poly stylised, toon or soft-flat shading, a limited palette per region, strong silhouettes.
  Big monsters get the most detail and personality; maps use modular kits and fog for depth. Chosen because it is
  affordable to make, reads on small screens and runs well on mid-range phones. Original work only.
- **Telegraph language:** one consistent colour and shape system for danger (wind-up, area, imminent hit, rage),
  checked for colour blindness; big attacks are also readable from the monster's body (rear back, glow, roar).
- **Pipeline:** Blender (models, rigs, animation) → glTF 2.0 → Godot; Krita and Material Maker for textures; one rig per
  monster family, a modular kit per region, and LOD versions for open maps.
- **Animation:** hand-keyed key poses for player weapons and for big monsters (non-human creatures need hand animation;
  their weight and wind-ups *are* the gameplay). AI-assisted motion only for humanoids where it passes evaluation
  (section 11). A hand stylisation pass: bigger anticipation, snappier contact frames.
- **Audio:** every hit, dodge, part break and telegraph has a sound; each big monster has a voice (roar, pain, rage).
  Original music per region and per big-monster fight; AI-generated music allowed if licence and originality checks pass
  (section 11). Keep downloads small: a few short, compressed loops.

## 11. AI-assisted toolchain (development only, never at runtime)
| Tool | Use | Licence (as verified on 2026-12-01) | When |
|---|---|---|---|
| Godot MCP (Coding-Solo/godot-mcp) | Lets the coding agent open, run and inspect the Godot project and read its errors, tightening the build-test-fix loop | MIT | Evaluate at P0; keep it only if it beats plain headless Godot commands |
| MotionBricks (NVlabs/motionbricks) | Generates humanoid motion to retarget onto the hunter rig and humanoid NPCs (not big monsters), as a starting point for animation | Code Apache 2.0; **models under the NVIDIA Open Model Agreement: read it before any use**; the bundled sample motions are evaluation-only and **must never ship** | Evaluate at P1 on one hunter attack and one locomotion clip; needs an NVIDIA GPU with TensorRT (tested by its authors on x86-64) |
| ACE-Step 1.5 (ACE-Music/ACE-Step-1.5) | Original music loops for the town, regions and big-monster fights | MIT (code and model weights) | P2 onwards; check each track for similarity to existing music; disclose AI use where a store requires it (e.g. Steam) |
| Coding agents (Claude, Codex) | Design, code, review, tests, content tooling | n/a | Throughout, under AGENTS.md |

Rules: record every tool, model and generated asset in `docs/ASSET_LICENSES.md` (source, licence, date, purpose).
A person reviews and edits generated output before it ships. No paid tools without owner approval. Unreal-based tools
are out of scope (engine decision in the ADR).

## 12. Roadmap and gates
Each phase ends with a demo and a written result in `docs/STATUS.md`; the owner approves before the next phase starts.
No dates are promised: a solo developer with agents needs many months for an alpha.

- **P0 Foundation.** Verify the toolchain (exact Godot stable version, renderer and Android export on the owner's
  phones, JDK and SDK, test framework, Godot MCP); a minimal Godot project; a boot scene, greybox clearing, camera with
  lock-on, a controllable hunter, and an input layer with touch joystick and desktop controls; headless import and smoke
  test; a debug APK if the toolchain allows. **Gate:** a clean checkout builds and runs from documented commands; no
  dependency ambiguity.
- **P1 Big-monster slice.** Sword and Shield (movement, basic attack, one aimed skill, dodge, guard) against **one big
  monster, the Bristleback**, in a forest clearing: 3–4 telegraphed attacks (charge, tusk sweep, stomp), hit zones with
  one breakable part (tusks), stagger, rage, defeat and reward; hit-stop, sparks and sounds. Evaluate MotionBricks.
  Bot tests for input and combat timing. **Gate:** 3–5 testers on a physical Android phone say the fight is fun and
  want to fight it again; no stuck inputs, crashes, camera problems or collision problems.
- **P2 The hunt loop.** The town; the Emerald Forest open map (several areas, a camp, a nest); tracking; three big
  monsters (Bristleback, Moss Golem, Ember Drake as the apex) that roam, flee, rest and clash; forest wildlife; one quest
  chain; crafting a weapon and an armour set per monster; the first essence; the monster book; hunter rank; local
  development save. **Gate:** a 15–20 minute session people repeat; deterministic tests for rewards, crafting and
  essence rules; no duplicate rewards; 30 FPS on the target phone on the open map.
- **P3 Online spike.** A headless hunt server; 2–4 clients hunting one big monster together; the transport test against
  the section 9 criteria; accounts and server-held progress; reconnect; idempotent rewards across disconnects and
  retries; forged requests rejected. **Gate:** every client sees the same monster state, part breaks and outcome;
  measured latency and loss meet the criteria; no lost or duplicated items after a server restart.
- **P4 Co-op alpha.** The Staff (then the Bow if the Staff passes); the Emerald Forest complete (about 5–6 big
  monsters including variants, across 3 families); parties, friends and invites; simple matchmaking; minimal opt-in
  telemetry; crash reports; automated builds; hosting on a small server (paid: owner approval). **Gate:** stable
  4-player hunts; a 20-player concurrent load test with measured CPU, memory and bandwidth; backup and restore tested;
  no known critical exploit.
- **P5 Closed alpha.** Invite-only: onboarding, balance, heat, accessibility, moderation tools, the monetisation
  decision. **Gate:** testers keep coming back (retention targets are set before the alpha starts).
- **P6 MMO stage 1: social town.** Many players (a measured target, around 20–50 per town instance) see each other,
  emote, chat (moderated) and form hunting parties. **Gate:** alpha retention holds and the town load test passes.
- **P7 MMO stage 2 and beyond:** shared open maps with world events (colossal world monsters fought by many parties),
  guilds; then trading (only after transactional integrity, fraud and bot defences are proven); an optional normalised
  arena. Battle royale and ranked 5v5 are not planned; revisit only with strong evidence.

## 13. Technical architecture
- **Engine:** Godot 4 stable with GDScript (exact version verified and pinned at P0). Renderer chosen at P0 from real
  tests on the owner's phones and a mid-range target (Mobile vs Compatibility).
- **Platforms:** Android first; desktop for development; iOS later (needs a Mac and a paid Apple developer account:
  owner approval).
- **Code structure:** simulation rules (combat, hit zones, part breaks, staggers, cooldowns, damage, rewards, crafting,
  essences, rank) are pure, data-driven and independent of scenes, rendering and transport, so the same rules run in
  the client, the server and the tests. Typed definitions (Resources) with stable IDs for weapons, skills, essences,
  monsters and their parts, items, quests, maps and regions.
- **Open maps on phones:** areas streamed or culled within a map, LOD for terrain, foliage and monsters, fog to limit
  draw distance, a budget for active monsters and wildlife per map. Measured at P2.
- **Determinism where it pays:** seeded randomness for rewards and monster decisions, so tests and server checks can
  reproduce results. Physics is not assumed to be deterministic across devices.
- **Repository layout (proposed):**
  ```
  game/              Godot project (project.godot, scenes, scripts, assets)
  game/simulation/   pure rules + unit tests
  game/client/       input, camera, HUD, animation, effects, audio
  game/server/       headless hunt authority, transport adapters
  game/content/      validated data (weapons, essences, monsters, parts, items, quests, maps)
  backend/           account/progress service or Nakama runtime, migrations
  infra/             local compose, example env, deployment docs (no secrets)
  tests/             integration, bot and load tests, fixtures
  tools/             asset import/validation and build scripts
  docs/              ADRs, status, backlog, toolchain, asset licences, test reports
  .github/workflows/ headless checks and builds
  ```
- Git LFS only when needed. Never commit caches, keystores, secrets, private infrastructure details or huge binaries.

## 14. Quality, testing and performance
- **Budgets (provisional):** mid-range Android, landscape, 30 FPS sustained on the open map during a big-monster fight
  (p95 frame time ≤ 33.3 ms), a 60 FPS option on capable phones, a 20-minute heat session, peak memory under 1 GB, APK
  under 200 MB (more content as optional downloads later). Server: tick p95 under 50 ms at target load. Revise with
  profiler data; record device, build, renderer and results.
- **Automated:** headless import/parse; unit tests for damage, hit zones, part breaks, staggers, cooldowns, rewards,
  crafting and essence stacking; input-state tests (cancel, pause, multi-touch, lock-on); inventory invariants; malicious
  and duplicate requests; 2–4 client integration; restart and backup restore.
- **Bot playtests:** scripted hunters fight real hunts through the same input layer, to catch regressions, stuck states,
  unfair attacks and balance outliers before people play. Throttled-CPU runs catch performance regressions.
- **Manual:** touch feel, camera comfort with big monsters and lock-on, occlusion, HUD safe areas, low FPS, network
  transitions, accessibility, first-session understanding. Emulator results are never reported as device results.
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
| Fighting a big monster is not fun on touch | P1 is only about one big-monster fight; physical-device testing; feel budget; fixed MOBA camera with auto-target |
| Big monsters are expensive to make | Rig families, species variants and ranks, a small roster done well (quality over count) |
| Open maps too heavy for mid-range phones | Low-poly art, LOD, fog, culling, entity budgets, renderer chosen by device tests, profiling at P2 |
| Networked combat feels laggy | Prediction, server reconciliation, few entities per hunt, transport chosen by measured exit criteria |
| Server and hosting cost | Party-sized instances, no trading; monetisation decided at P5 |
| Cheating and economy abuse | Server-held progress, no trading at launch, idempotent rewards, plausibility checks |
| Licence or originality problems | Original monsters and names, licence register, human review of generated assets, trademark check of the name |

## 18. Agent workflow and approvals
Claude leads design and architecture; Codex is an independent implementation and review partner; local agents take
bounded content and test tasks. One writer per file or branch. Work is logged in `docs/STATUS.md`, decisions in
`docs/adr/`, tasks in `docs/BACKLOG.md`. Changing the architecture, adding paid services, exposing ports, publishing
builds or buying assets needs owner approval. The owner is the product decision maker and verifies real mobile
playability.
