# Aetherhunt mechanics foundation

Date: 2026-12-01. Status: **Authorized for independent implementation by the owner**, revised after specialist-skill review, based on accepted ADR 0005, the GDD and the source audit. This specifies a milestone; actual implementation evidence is tracked separately.

## 1. Intent and scope

The owner wants the core game working before investing heavily in graphics, detailed levels and more objects. Build a complete, reusable Android-first co-op hunting game in greybox form: prepare a hunter, explore an open map with up to three friends, find and defeat a monster, gain materials and an essence, craft/equip an improvement, and retain progress after restart or reconnection.

The selected world structure is a party's own copy of a freely explorable map. Players outside that party are not present. One account's progression persists across party sessions. A shared social town, MMO population, trading, ranked play and commercial hosting are outside this milestone.

The desired result is ordinary content expansion through supported data definitions and asset references. It is not a guarantee that a new kind of mechanic never needs code. Graphics and animation must continue to respect attack timing, collisions and readability.

### Existing work to preserve

Keep Godot 4.7.2/GDScript, the fixed MOBA camera and touch layout, hold-to-attack, tap/drag/cancel, guard/dodge and Bulwark Slam behavior. Preserve the useful rule/presentation separation and P1 regression tests. The published `v0.1.2-p1` build is the baseline and remains immutable.

## 2. Approaches and decisions

**Chosen by the owner:** 1–4-player party instances with persistent progress and server-authoritative co-op, plus open-world exploration. A shared social town is a later stage. A many-party persistent world is materially more work and was deferred; solo-only does not satisfy the chosen scope.

**Recommended implementation:** extend the existing Godot simulation and native client, with a headless Godot authority and an account/progress service boundary. Reuse rules for solo development and online sessions. First prove contracts locally using isolated server/client processes; then test protected remote connections when a deployment environment is authorized. Do not turn local clients supplying positions into a supposedly authoritative server.

**Early risk gate:** before building the full progression loop or expanding the map, prove two separate clients controlling hunters against one server-owned Bristleback. The authority must own movement/collision, cooldowns and damage. This is a bounded integration slice using the existing kit, not a full lobby/backend rewrite. Its command, snapshot, ownership and progress-service boundaries must be defined before other systems depend on them. The current client directly supplies positions, so leaving this until the end would invite rework.

**Transport follows ADR 0001:** test WebSocket first, with TLS required outside isolated development. Run the existing latency/loss criteria before accepting it. If it fails those criteria, evaluate the protected UDP alternative instead of disguising the failure. Exact library adapters and internal class boundaries are left to implementation.

**Backend follows the master plan:** compare the bounded account/progress needs with Nakama at the online spike, rather than building unrelated backend infrastructure early. Whichever adapter is selected must pass the same transaction, persistence, identity and reconnect tests. This design does not mandate a new paid service or a production account provider.

## 3. Bounded playable content

The following are agent-proposed scope limits to demonstrate the systems, not a request for a full content roster:

- One native greybox Aetherhaven preparation hub, with functional Lodge, Forge, Shrine and Training Yard interactions. Menus and simple original shapes are sufficient; the hub is private/party-local rather than a crowded online town.
- One Emerald Forest map with at least three connected hunting areas, camp, nest, tracks, gathering points and a return route. Players can freely walk between its areas without selecting a new arena or loading a separate fight scene. Map dimensions and visual streaming/culling details are builder decisions guided by target-device performance.
- Targeted hunts plus untimed free-roam expeditions on that map. The hunt board selects a target and return condition; an expedition permits gathering/exploration without a hunt timer.
- Two contrasting weapon kits: Sword and Shield plus Aether Staff. This brings one previously later kit forward to prove melee/projectile/area reuse; no need to build all planned weapons.
- Two contrasting large monsters: Bristleback and Moss Golem, with their GDD identities and breakable parts. Ember Drake and further species are content-expansion work after this foundation.
- One craftable weapon and helm/body/boots set for each of those monsters; one upgrade step per weapon. Small common-material tables plus one bounded rare-material/pity example prove reward rules.
- First-species essence unlocks, one equipped essence slot, and Rampage/Mossguard effects with explicit trade-offs. Two slots and the wider essence roster remain later content/balance work.

Keep the proof roster to the two selected monsters; multiple simultaneously active large monsters and turf wars are not required for the first playable loop. Both species must be selectable through the same content registry, rather than each having a separate hardcoded boot scene. [ASSUMPTION] Pacing starts with one guaranteed meaningful craft and first essence from the first successful species hunt; rare material RNG cannot block that first improvement. These are playtest hypotheses, not measured retention or final economy values.

## 4. Combat and content contracts

### Weapon and ability definitions

Separate IDs, parameters, presentation references and validated effects from combat execution. Supported behavior families must cover basic chains, held attacks, aimed sectors/lines/circles, direct and projectile hits, delayed area effects, dashes/blinks, guard, shield, damage/stagger and status build-up. Staff and Sword and Shield use the same damage/cooldown/target-validation path.

Implement those behavior families only as they are exercised by the two real kits and monsters. Do not build an unrestricted ability language, plugin framework or unused effect library. Content authors use typed definitions and a small validated registry of implemented effects. Prove extensibility by adding a test-only weapon/monster variant through new definitions and asset references while leaving existing combat resolution, save parsing and UI dispatch unchanged. This proves supported content reuse; a genuinely new behavior can still need code.

Keep simulation time authoritative and independent of animation frame rate. Define wind-up, active and recovery windows; preview geometry must come from the same attack definitions as resolution. Input cancel/focus/reconnect clears pending intents without replaying them. No unlimited arbitrary scripts or client-defined effects in network messages.

Resolve equipment and essence modifiers through explicit tags, stacking order, caps and cooldown floors. Version stable content IDs. Unknown or invalid IDs/references fail validation; never silently substitute a different item or weapon into a saved loadout.

Static Godot Resource templates are shared read-only definitions; runtime HP, cooldowns, durability, item rolls and stacks belong to per-instance state. Derive modified stats from base values and modifiers identified by source item/effect ID; do not incrementally edit a shared template or reverse old multipliers on unequip. Test equip/unequip and essence changes returning to the original values without drift or free healing. Save IDs and primitive data, never Node/Resource objects, executable scripts or arbitrary resource paths supplied by clients.

### Monsters and world behavior

Replace Bristleback-name assumptions with explicit behavior capabilities where required by the two monsters. Preserve the existing Bristleback feel. Support target selection, approach, telegraph, attack, recovery, break/stagger/rage, roam, flee to a nest and rest. Break effects are data references to validated effects; body geometry and rendering remain separate.

Implement the statuses needed to prove both weapon kits and essence effects: stun, burn, chill/freeze and topple, including stronger resistance after repeated applications. Snare and flight are later unless the chosen content actually requires them. A small generic status definition/effect path must allow those later types without rewriting damage resolution.

The same world collision and movement rules must be used by authoritative gameplay and client prediction. Client-reported positions cannot be the online source of truth. A monster or player cannot walk/dash across a wall merely because no rendered collision shape was loaded.

Open-map streaming/visibility affects presentation, not authoritative existence. Test four party members spread across different connected areas: no forced teleport or undisclosed party-distance tether, unloaded scenery cannot remove collision, and a monster's HP, broken parts and nest state persist when nobody renders it. Server movement rules use the shared world data; prediction may diverge and must reconcile rather than assuming cross-device physics determinism.

### Co-op interactions

No friendly fire. The party shares three faints. Proposed clarification: becoming downed is not itself a faint; a faint is consumed when a hunter returns to camp. This makes ally revival meaningful. Downed lasts 15 seconds; an ally within interaction range can hold revive for three uninterrupted seconds, restoring 30% HP. Movement out of range, damage to the reviver or release interrupts revival. Third camp return ends the hunt. Prove solo and all-party-downed cases without deadlock.

Support the GDD's Team Surge: two different hunters' ultimates landing within three seconds produce +30% damage for participating casts and one guaranteed stagger. Each cast can participate once; no extra ultimate charge or reward event is generated by replaying a Surge. Resolve the first cast's bonus as an explicitly attributed supplemental hit when the second qualifies; do not rewind health, revive a dead monster or double-count part rewards. Solo Surge uses a lower data-defined bonus only against an already stunned/toppled monster. Exact tuning is provisional.

Party-size scaling follows the GDD's initial hypothesis (+70% health per extra hunter, corresponding stagger scaling; damage does not scale). Proposed fixed membership rule: only lobby members can start a hunt; temporary disconnected slots remain reserved. New players join the next hunt so enemy health cannot be manipulated by mid-fight joins/leaves.

## 5. Persistent hunt loop

### Rewards, materials and progression

Every hunt/monster instance and reward grant has an authority-created stable event ID. The authority owns monster outcomes, part breaks, eligibility, reward RNG, pity and all resulting item/material balances. A client requests an allowed interaction; it never submits a material amount, damage, unlocked essence or a successful hunt.

Give guaranteed ordinary rewards and the defined part material once per broken part. Rare material rolls use seeded fixtures in tests and a saved pity counter. First verified species completion unlocks its essence deterministically. Carving is an interaction with an already defeated monster, grants at most once per eligible hunter/monster, and is recoverable after a lost acknowledgment. Disconnecting at the result screen must not erase earned rewards.

On hunt failure, retain materials already gathered/earned from verified part breaks but award no kill completion reward. Unfinished hunts on an authority crash do not invent a victory. No equipped-gear loss or destructive upgrade RNG.

Hunter rank, weapon mastery and monster-book records must advance from verified events. Keep a minimal rank gate and one mastery/variant unlock; progression is not character stat-level inflation. The Training Yard must let a player practice without granting hunt rewards or farming mastery.

### Inventory, crafting, equipment and essences

Treat grant/consume/craft/equip operations as transactions. A request has an operation ID and owner identity. A successful craft consumes its recipe exactly once and creates exactly one item; repeated delivery returns the previous result. Insufficient materials or invalid loadouts change nothing. Equipment respects slots and ownership; crafting and essence changes are permitted at preparation points, not as an unvalidated combat buff.

Bind every retry ID to owner, operation type and payload; reuse with different parameters is a conflict, not a second transaction. Progression tests must exercise the actual hunt-to-inventory-to-craft-to-combat path, including the resulting gear/essence effect, rather than testing isolated counters or only displaying a reward screen.

Use immutable/versioned item templates and uniquely identified owned item instances. Save balances, equipment, essence unlock/equip state, rank/mastery/book progress, pity and processed operation/reward IDs together. Migration and restore tests must prevent silent reset of an unknown or corrupt save. Small inventories and simple UI are sufficient; trading is absent.

### Persistence ownership

During isolated solo development, a versioned local profile may be used and is clearly development-owned. For online co-op, profile state lives in the trusted service/store and the client receives a view; reconnecting or changing devices cannot overwrite it with an old local file. If offline/online import is added, it requires an explicit owner/player choice and validation; it is not automatic in this milestone.

Use durable commits before acknowledging progression changes, atomic replacement/transactions, explicit schema versions and tested backups. Test interruption at the grant/consume/write/ack boundaries, including retry after authority restart. Proposed restart policy: an authority restart safely aborts its active hunts and preserves already committed progression/rewards, without granting an unverified completion. Reconnecting to a still-running hunt restores its current authoritative state. Resuming an exact active hunt after a full authority restart is deferred; a profile save is not evidence of that capability.

Distinguish a local crash-safe JSON save from the online store's durability/transaction guarantee. A successful file close or temporary-file rename alone is not proof of power-loss durability. Keep opaque IDs and large seeds as strings to avoid JSON numeric precision loss. Test corrupt-primary backup recovery, refusal of newer schemas, migrations of real version fixtures and write/commit failures without acknowledging a grant that was not stored.

## 6. Multiplayer foundation

### Identity, lobby and session lifecycle

The backend assigns profile identities and issues short-lived, single-use, scoped session tickets. A hunt server verifies them over a protected trusted channel. Clients cannot choose another hunter's profile ID or reuse a consumed ticket. Local integration fixtures may issue test tickets in an isolated environment; they must not ship as an internet-ready account system.

A party supports 1–4 authenticated members, ready state, chosen loadout and a party leader. Reject the fifth member and duplicate simultaneous ownership of one profile. A disconnected member has a proposed 60-second reservation/reconnect window; neutralize movement, attack and guard on disconnect. Restore authoritative state after reconnection without replaying old inputs or granting rewards twice. If the leader leaves the lobby, transfer leadership deterministically to the earliest remaining member. The host is a dedicated authority, not a player's process whose departure destroys everyone's progress.

Outside isolated development use protected transport, certificate validation and a configured identity provider. No public port, paid host or production deployment is authorized merely by approving this mechanics design. Deployment environment/account setup is a separate concrete action when needed; the code and local integration can be built without making that external change.

### Authority and client behavior

Run a fixed-tick server simulation. Begin from the existing 60 Hz rules and measure an independent 20 Hz snapshot cadence; do not silently change all combat timing to 20 Hz. Server owns movement/collision, casts/cooldowns/aim limits, monster decisions, HP, part breaks, downed/revive, rewards and inventories.

Client predicts its own movement and shows immediate input/aim feedback, reconciles against sequence-numbered authoritative snapshots and interpolates remote actors. Validate action type, finite bounded vector values, sequence, actor ownership, payload size/rate, target legality, world boundary and allowed timing. Delayed/duplicate/stale actions cannot produce additional casts or damage. Every new input field is implemented and validated on both ends in the same change.

Changing network state or leaving/rejoining clears held buttons and unfinished aims. Match protocol/content versions explicitly; incompatible clients receive a useful error rather than corrupt state. Solo development and online adapters consume the same commands/events without two independent combat implementations.

An Android client moving to the background must stop sending held intents and suspend local rendering/audio as appropriate; it must not pause the shared authoritative hunt for everyone. Use an explicit input freshness timeout even if a transport has not declared the peer disconnected. Set and log its provisional value before testing, then verify that a dropped release or suspended app cannot leave movement, auto-attacks or guard held indefinitely. On resume, obtain the current authoritative state and clear old inputs before accepting new actions. An intentional solo-development pause is a separate policy.

### Measured acceptance

Run separate real processes: dedicated authority plus two clients, then four. Verify identical monster HP, part breaks, player state, victory/failure and durable rewards. Exercise reconnect during a cast, during downed/revive, after death before reward ack and after progression commit before ack. Test forged ownership, impossible movement, invalid content IDs and replayed commands.

Clarify the master plan's transport criterion as **input acceptance latency**: at 100 ms RTT and 2% loss, the client receives the server's accepted/rejected action acknowledgment within 150 ms at p95, with no transport stall over 250 ms more than once a minute. Measure with the requesting client's monotonic clock; acknowledge promptly rather than waiting for a full snapshot. This budget excludes the ability's intentional wind-up, leap, projectile travel and delayed impact. The existing Cleave wind-up is already 220 ms, so interpreting 150 ms as time to damage would contradict the combat design. Separately verify impacts occur on the correct authoritative tick and do not shorten wind-ups to pass a latency test. Also record 0/200 ms RTT and 1%/5% loss. Distinguish actual network impairment from application-delayed messages; report exactly which mechanism was used. Failed criteria mean the transport is not accepted yet, even if happy-path co-op works.

## 7. Delivery order and completion evidence

This milestone spans several independently reviewable slices; it must not become one unreviewable rewrite:

1. **Early authority proof:** existing Sword and Shield/Bristleback, dedicated authority plus two separate clients; intent-based movement/collision, damage/cooldown validation, command/snapshot contracts, background-input reset and a preliminary transport measurement. No production account deployment is required for isolated fixtures.
2. **Reusable gameplay contracts:** typed/validated content, the smallest ability/effect/status rules needed by Staff/Golem, generic monster capabilities where required; P1 behavior retained and client/server contracts kept aligned.
3. **One persistent hunt loop:** authority-owned reward ledger, item instances, craft/equip/essence effects and real save/reload/retry checks, connected to a playable hunt and simple preparation UI. Demonstrate one full improvement loop before expanding content or building every hub service.
4. **Open-map loop:** connected forest areas, tracking/roam/nest, targeted hunts/expeditions and functional preparation interactions. Prove separated party exploration and an end-to-end resume loop.
5. **Complete party play and content proof:** lobby, verified identity/service boundary, four-client sync/prediction, revive/Surge, online progress and reconnect; all measured transport and retry/ownership tests. Prove the second weapon/monster and a definitions-only test variant through the same pipeline.
6. **Native verification:** reproducible Android debug builds, actual rendered inspection, cross-system regressions and phone controls/performance/playtest. Run targeted phone checks after meaningful input changes rather than postponing all human feedback until the last step. Leave unfinished gates explicitly open.

For each slice record goal, acceptance, changed contracts, actual checks, failures and next step in backlog/status. Keep one writer per worktree. Use a branch off `fc81c98`; do not edit Claude's in-progress branch or rewrite the published release.

The mechanics foundation is complete only when a real player can repeat the full loop, the representative content proves reuse, four real clients demonstrate authoritative co-op, durability/retry tests pass, the network criteria have measured results and phone controls/performance have been tested. Automated evidence can establish software readiness; human device approval remains distinct.

## 8. Delegated implementation choices and exclusions

Builder choices: focused file/module boundaries, the exact map dimensions and landmarks, save/database implementation behind the transaction contract, packet encoding and bounded rates, provisional numeric balance and placeholder UI layout. Record decisions where they affect compatibility or authority. Use existing free tools; add dependencies only when they materially help and their licences/setup are recorded.

Not included: many-party worlds, crowded social town, large roster, trading, monetization, finished character art/rigs/audio, every planned status and weapon, public hosting, store submissions or promised MMO capacity. Engine upgrades and new commercial tools are separate decisions.

The owner subsequently instructed “can you do everything on your own first,” delegating routine implementation choices and execution. Proceed with the bounded scope above, record decisions and verify them; further design confirmation is not required. This does not authorize paid services, public hosting, production deployment or a main-branch merge.

The owner has one Android device and one iPhone, with no Mac. Build and automate on desktop/headless Godot, including four independent client processes; produce a native Android build. Physical Android feedback can use the available phone and sequential human testers. Native iOS builds/signing and iPhone validation remain pending a Mac/Xcode toolchain; neither four physical phones nor native iOS are prerequisites for implementing the core mechanics. Do not claim mobile performance from software-rendered desktop runs.

## Review record

An independent builder completeness check returned **“nothing important left.”** That checked unanswered planning questions, not whether the delivery order was optimal. A later specialist-skill review repaired authority sequencing, generic-system scope, expansion proof, save durability, mobile pause and latency definitions. The revised order starts with two-client authority and a single persistent loop. The owner's subsequent autonomous-execution instruction authorizes implementation with recorded builder choices. Design descriptions remain requirements, not claims of existing functionality; actual evidence belongs in status and the implementation ledger.
