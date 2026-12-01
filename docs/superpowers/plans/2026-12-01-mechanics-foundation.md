# Mechanics Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Build a repeatable greybox hunting, crafting and progression loop on a dedicated four-player authority, with representative content and reproducible Android builds.

**Architecture:** Keep the existing pure Godot combat rules and put intent validation, movement and session ownership around them. Add a bounded content registry, a transactional trusted progression store and a thin client presentation; use the same rules for solo development and online play. Local development services bind to loopback and are explicitly fixtures, not production accounts.

**Tech Stack:** Godot 4.7.2, GDScript, WebSocket, Python standard-library tooling/SQLite for trusted development persistence if required, existing Android SDK/JDK.

**Spec:** `docs/superpowers/specs/2026-12-01-mechanics-foundation-design.md`

## Global Constraints

- Android first; native iPhone builds/testing remain pending because the owner has no Mac.
- Godot 4.7.2 GDScript, landscape, fixed MOBA camera, no runtime generative AI.
- Parties of 1–4 in private freely explorable maps; no MMO expansion.
- Server owns movement, collision, combat, outcomes, inventory and rewards. Clients send bounded intents, never damage or positions as authority.
- Simulation remains 60 Hz; initial snapshots 20 Hz; input freshness timeout is explicit and tested.
- Preserve P1 combat and tests, Claude's worktrees and published release. One writer per worktree.
- No paid dependencies, public ports, production hosting or main merge. The owner subsequently explicitly authorized GitHub milestone prereleases so they can try progress; publish checked playable APKs and continue working after each release.
- User instruction “can you do everything on your own first” delegates routine decisions and execution; do not repeat design approval questions.
- Physical phone performance and human playability remain distinct from automated software verification.

## Review Focus

- Reconnection after a committed reward but before acknowledgment must not duplicate or lose progress; test restart/retry in Task 3/5.
- Backgrounded clients with a live TCP connection must stop movement/guard/attacks; test stale input in Task 1/5.
- A finite but extreme vector or forged actor ID must not move/cast for another player; test strict command schema in Task 1.
- Content IDs removed from a save must produce an actionable refusal, not silently reset gear; test migrations and invalid IDs in Task 3.
- Players separated across map areas must not reset monster parts or bypass unloaded collision; test shared world movement in Task 4/5.

---

### Task 1: Dedicated authority and real-process transport proof

**Files:** Create `game/network/{protocol,authority_session,authority_server,authority_client}.gd`, `game/simulation/world_rules.gd`, `game/tests/network_authority.gd`, `tools/test_network.py`. Modify existing files only where needed to preserve shared rules; record contracts in `docs/NETWORK_PROTOCOL.md`.

**Interfaces:** `AuthoritySession.new()` owns `sim`, `step() -> Array`, `join(profile_id: String) -> Dictionary`, `submit(actor_id: int, command: Dictionary) -> Dictionary`, `disconnect(actor_id: int)`, `snapshot() -> Dictionary`. `Protocol.VERSION` and `CONTENT_VERSION` strings; JSON primitives on wire, vectors encoded `[x,y]`. Client emits/retains snapshots and acknowledgment sequences for later presentation. Exact optional constructor config belongs in protocol documentation.

- [ ] Write failing tests for forged ownership/fields, NaN/oversized/old sequence commands, speed/collision limits, cooldown replay, stale held input after 250 ms, disconnect reset and authoritative matching snapshots.
- [ ] Run tests and observe failure before adding implementation.
- [ ] Implement fixed-tick authority around existing SnS/Bristleback rules. Movement intents only; shared circle/boundary/obstacle sweeps. Validate complete schemas, rate and size. Snapshot at 20 Hz and acknowledge immediately. Dedicated loopback WebSocket server and separate Godot clients; no internet account claims.
- [ ] Run two then four real client processes against one Godot server, reject a fifth, compare canonical snapshot state, collect monotonic input acknowledgment latency. Harness uses timeouts, scans SCRIPT ERROR, cleans its own children, writes machine-readable results. Test reconnect and fresh input sequence; use explicit loopback fixture credentials.
- [ ] Run existing unit/P1 regressions, record precise command results and contract decisions, commit task files only.

### Task 2: Representative reusable combat content

**Files:** Create focused definitions/registry/status modules under `game/content/` and `game/simulation/`, Staff and Moss Golem definitions, `game/tests/content_contracts.gd`. Modify combat/monster modules and Task 1 adapter as needed, retaining P1 interfaces.

**Interfaces:** `ContentRegistry.weapon(id: String) -> Dictionary`, `monster(id: String) -> Dictionary`, `validate() -> Array`; unknown IDs rejected. Authority config selects stable weapon/species IDs. Status rules use tick-based runtime state; definitions never hold mutable cooldown/HP data.

- [ ] Write failing tests for two distinct kits/species, independent instance state, registry validation, definitions-only variant, burn/chill-freeze/stun/topple resistance and attack timing.
- [ ] Run RED, then implement only supported effect families exercised by SnS and Staff (projectile, field, blink, delayed Starfall) and both monsters (Golem plates/core regrowth). Add downed/revive (15 s/3 s/30% HP), camp-return faints and Team Surge (+30% two distinct ultimate impacts within 3 s, cast-once bookkeeping); party HP/stagger scaling +70% per extra member, no damage ramp. Commands and snapshots evolve together.
- [ ] Prove definitions-only variant without dispatcher/save/UI edits. Run content, authority, P1 and bot regressions; document provisional tuning and commit.

### Task 7: Playable combat preview and first mechanics release

This task executes immediately after Task 2, before Task 3, to honor the owner's request to try incremental milestones. Existing task IDs remain stable for reports and review history.

**Files:** Modify `game/client/main.gd`, hunter/controller/aim/monster views and UI where required; add focused selection/effect views and `game/tests/playable_content.gd`; update export version and release evidence.

**Interfaces:** Client selects validated registry weapon/species IDs and uses Task 2 combat rules. Existing P1 scene/testing interfaces remain usable. Kit ability names/geometry and monster parts come from definitions, not a new per-species dispatcher. This is a local playable combat preview; lobby/progression and full online presentation remain Tasks 3–5.

- [ ] Write failing scene tests selecting Staff/Golem and SnS/Bristleback, new-hunt restart, correct kit labels/aim geometry, focus-reset/cancel and visible projectile/field/Starfall timing. Observe RED.
- [ ] Add a small touch-friendly preparation/selection screen and readable representative greybox views/effects, using existing touch controls and fixed camera. Make both kits/species accessible in the exported app. Preserve P1 regression entry points. Run GREEN plus content/authority/P1 tests and actual rendered captures.
- [ ] Export signed Android debug APK with a new version code/name, verify signature/hash, and document exact tested behavior and pending phone/network gates.
- [ ] Complete independent task review/fixes, push only the reviewable feature branch and publish GitHub prerelease `v0.2.0-mf1` with APK/checksum and concise release notes. The owner explicitly authorized milestone releases. Verify remote assets/digests. Continue Task 3 after publication without waiting for feedback.

### Task 3: Durable progression and improvement loop

**Files:** Create `services/progression/` trusted service/store/tests, Godot adapter under `game/network/`, and `game/tests/progression_loop.gd`; versioned content recipes/equipment/essences under `game/content/`. Add ADR for bounded first-party development service vs Nakama candidate.

**Interfaces:** Trusted service accepts only authority-verified events; clients cannot grant. Profile views contain stable IDs/primitives. Mutations bind owner/type/payload to operation ID and return original result on exact retry, conflict otherwise. Adapter API is documented with actual request/reply schemas before presentation integration.

**Playable milestone delivery:** extend the existing launcher/preparation flow with a minimal Forge, equipment and essence selection, display actual earned rewards and persist the isolated solo-development profile. Use the same pure progression reducer for local development and the trusted Godot authority, with separate storage adapters; never automatically upload the local profile into online progress. A first full hunt-to-craft/equip-to-relaunch loop must be accessible in the app, not only a headless test. Once reviewed and verified, release as the next checked Android prerelease and continue.

- [ ] Write failing transaction tests for first-species essence, guaranteed common/part rewards, rare pity, once-only carve, gather, training exclusion, failure rewards, craft/upgrade/equip ownership, mastery/rank/book and retry conflict.
- [ ] Observe RED, implement durable transaction commit before ack, unique owned items, schema versions/migration, backups/recovery and refusal of unknown/newer/corrupt saves. SQLite transactions with FULL synchronous mode are preferred for the trusted store; do not describe local JSON rename as power-loss durability. Test actual interruption and restart/retry.
- [ ] Recompute equipment/essence stats from immutable sources; one slot Rampage/Mossguard with trade-offs, no drift/free healing. Craft/equip only preparation. Guarantee first meaningful craft without rare drops. Two species each have weapon, upgrade and helm/body/boots.
- [ ] Connect real authority hunt events to store and feed equipped stats into actual combat; test hunt -> inventory -> craft/equip -> changed combat -> restart/retry, not just isolated counters. Add scoped single-use short-lived fixture tickets verified over loopback trusted boundary, reject identity impersonation and replay; production identity remains unconfigured.
- [ ] Run store and Godot integration tests; record backend trade-offs, guarantees and limitations; commit.

### Task 4: Connected open-map hunt loop

**Files:** Extend shared `world_rules.gd`; create map definition and presentation under `game/content/` and `game/client/world/`; add `game/tests/open_world.gd`. Add hunt-mode/session interactions to authority.

**Interfaces:** Shared world definition contains connected areas, camp, nest, gathering/track nodes and collision. Authority exposes validated start-targeted/start-expedition, interact/return/preparation commands; snapshot includes world/mode/monster state and interaction availability.

- [ ] Write failing tests for three connected areas with traversable routes, separated players, persistent offscreen monster HP/parts, world collision sweep, tracking, gather once, camp restrictions and failure/return.
- [ ] Run RED then create a modest greybox forest with at least three areas, tracks/gathering, nest and camp, target selection and untimed expedition. Monster roams when unengaged and flees/rests at nest when weak; state survives client visibility changes. No forced party tether.
- [ ] Run open-world/authority/content/progression integration and inspect rendered scene where possible, record evidence; commit.

### Task 5: Playable preparation, co-op client and lifecycle

**Files:** Modify `game/client/main.gd`, hunter/controller/input/UI as needed; create focused client session/preparation views, network client scene and tests under `game/tests/`; extend `tools/test_network.py`.

**Interfaces:** Presentation consumes authority snapshots/events/profile views, sends only validated commands. Solo-development adapter consumes the same authority API. Online connect screen accepts configured endpoint/ticket; no credentials baked into Android exports. Own movement predicted with shared world rules and replay/reconcile; remote/monster interpolation uses snapshot ticks.

- [ ] Write failing integration tests for lobby ready/loadout/leader transfer, fifth/duplicate identity rejection, fixed hunt membership, reconnect reservation 60 s, stale input/focus reset and snapshot/profile restoration.
- [ ] Run RED then connect existing touch combat, HUD and aim feedback to authority; render all party members; add simple preparation screens for hunt/expedition/training, forge, equip and essence. Keep offline local development clearly labeled. Pause only local rendering/audio online, never shared world. Initial/start screen provides a repeatable full loop.
- [ ] Test four independent clients with different kits/areas, cast/downed/revive disconnect, postcommit lost ack, server restart abort, consistent outcomes/progress. Measure 0/100/200 ms RTT with 1/2/5% loss using actual network impairment if permitted and available; label application-delay experiments separately. At 100 ms/2% require p95 ack <=150 ms, >250 ms stalls <=1/minute. Preserve intentional wind-up timing. If criterion fails, record transport unaccepted and address or evaluate fallback; do not claim pass from localhost.
- [ ] Capture and inspect actual preparation/world/combat/results frames, run full integration, commit.

### Task 6: Regression, Android artifact and independent review

**Files:** Update `tools/check.sh`, CI, `docs/{STATUS,BACKLOG,TOOLCHAIN,CORE_MECHANICS_AUDIT}.md`, plan checkboxes and relevant ADRs. Artifact remains under ignored `build/`.

- [ ] Run pinned engine import, units, smoke, focused/content/world/progression rules, multi-seed bots, store crash/retry and four-client process tests. Scan all Godot logs for SCRIPT ERROR/ERROR and fail meaningful failures.
- [ ] Export Android debug APK, verify signature and SHA256, record reproducible commands and metadata. Inspect rendered output. Run available attached-device checks without pretending physical testing occurred if no device is attached.
- [ ] Dispatch one fresh-context whole-branch reviewer with plan/spec/diff/evidence; fix important findings with reproducing RED->GREEN tests and rerun affected integration.
- [ ] Record exactly what passes and which hardware/network/production gates remain. Keep the feature branch reviewable; do not merge into main. Publish subsequent checked playable milestone prereleases under the owner's standing authorization and report links/results without asking routine implementation questions.
