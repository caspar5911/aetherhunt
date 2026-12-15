# Status

## Current milestone — field patrols, released0.40.0-rpg5 (2026-12-15)

Resumed from Claude's clean46d97ac handoff and released0.39.1-rpg4. [Play0.40.0-rpg5](https://github.com/caspar5911/aetherhunt/releases/tag/v0.40.0-rpg5): six distinct encounters per field visit now earn guaranteed species crafting parts and60 bonusXP in Emerald Forest /90 in Ember Ridge. The forest circuit yields180XP and the materials for a first crafted piece from each species, without a boss win. HUD progress/nearest unfinished encounter guidance, saved local rewards, separate online character guidance and responsive touch-aim cancellation are integrated. Schema5 retained; content compatibility progression-7-patrols. Barrow keeps its Warden objective.

Source `7115bc973a79e44c20ffec40d50efbaf539c547f`, branch `codex/field-patrol`, Android0.40.0-rpg5/code63, 48,040,810bytes, arm64/min24/target36, v2/v3 signed with the previous certificate. APK SHA256 `c5c673b940272fce0eaf49cc03ed9b6241b7ea29d43f308a40fd8b4aa6cab50b`; uploaded asset digest and independent downloaded bytes match. Exported-pack town/forest/Ridge/Barrow each ran180frames. Exact-source full CI[49488678594](https://github.com/caspar5911/aetherhunt/actions/runs/49488678594) / job152349630389 passed.

Verification:232 units; actual Controls → six original-HP local defeats → failed final save/retry → Forge craft/equip/reload; two real native DTLS clients walking/fighting six original170HP party-scaled creatures each saved180XP/three parts, exact replay unchanged. Standard/small/cutout and real held-aim render checks pass. Fresh independent review found the Cancel overlay; one RED→GREEN fix pass hides information during aim and routes online completion to Online hunter; corrected full CI passes. Three presentation minors remain in FIELD_PATROL_REPORT.md.

Local full runs were interrupted by different pre-combat admission timeouts under severe host stalls/memory pressure. Their logs are retained; the corrected source's successful local prefix and the exact unchanged check.sh suffix (failed stage onward, all remaining stages/exports) passed. This is not an uninterrupted local-load acceptance claim. No transport/timeouts or unrelated services were changed. Full uninterrupted final-source CI passed independently. Physical-phone touch/performance and human enjoyment remain unverified (adb listed no device). No public hosting or main merge. Next: try the patrol-to-Forge loop on Android; see PLAYTEST_FIELD_PATROL.md.

Older entries below are historical: protected transport, party fields/Barrow, cards/Ridge, online preparation and the separate-character decision already shipped in0.38/0.39. Do not restart them from stale progress paragraphs. Details/evidence/rulings: FIELD_PATROL_REPORT.md.

## Protected party transport (2026-12-13, codex/protected-party-transport, in progress)

The verified0.37.0-rpg2 preview remains available; this new branch implements the already-required protected UDP evaluation using actual native party semantics. A bounded per-binding input journal is RED→GREEN on14 new unit cases: later movement cannot overtake a missing skill, retries are immutable/idempotent, queues/replies/rate/age are bounded and retired bindings cannot reach a rebound actor. Four-kit authority regression requires actual aimed casts/strikes/cooldown and exact state/events against in-order reference, including a four-tick missing packet. Native DTLS integration and current-payload/action impairment acceptance are unfinished; this is not a new APK or transport acceptance claim. Spec/plan: `superpowers/plans/2026-12-13-protected-party-transport.md`.

Task2 low-level DTLS evidence now passes: real independent peers reject wrong hostname/untrusted CA before input, reject malformed/oversized/flooding peers, preserve exact original decimal text and carry small independent traffic alongside12KB replaceable snapshots through a deterministic5% encrypted-datagram drop proxy. Packet flags confirm large snapshots remain unreliable; the fixture canary is absent from captured UDP. This is link evidence without RTT impairment, not the actual-party/action acceptance gate. Framing preserves valid UTF8 and rejects malformed scalars before native decoding; pending resolver/socket cleanup is covered. Native party/journal integration follows.

Task3 native protected party path (Claude takeover, 2026-12-13): `dtls://host:port` invitations select the native datagram client; WebSocket stays available. The client services its verified link from a small IO worker thread (retries every20ms, receipts, heartbeat, join) so a renderer hitch can no longer expire a missing input or drop liveness; only the main thread creates intents, so held input still neutralizes on the authority. Pinned4.7.2 limits found and recorded: the DTLS handshake fails from a worker thread (it runs on the main thread, the worker starts once open) and a thread cannot be joined from PREDELETE (the worker holds the client until the link closes). Evidence: a5.5s main-thread stall test (input applied18ms into the stall, member stayed connected, held guard neutral);162 units; full `tools/test_party_enet.py` (four kit defeats, native2/4 canonical state/rejoin/Leave/fifth/legacy refusal, trusted2/4 readiness/rejoin/40XP reservation/lost ACK/durable ledger, blackhole lifecycle); two rendered DTLS clients and each four-member rendered view (half3D scale, WSLg software renderer) agree on canonical state. Impaired-network action acceptance is Task4.

Task4 impaired-network action acceptance (2026-12-13): `tools/test_party_transport.py --dtls` runs four rendered-pacing DTLS clients for60s per case in a fresh isolated network namespace (UDP netem, Godot unprivileged) and checks each sent action against the authority's applied log: exact action and aim, exactly once, and an authored outcome. Final run (`build/logs/dtls-netem-final.log`, 50 actions per client): 0/0, 0/1, 0/5 and the critical 100ms RTT/2% loss case pass with zero missing, duplicated, wrong or unexplained actions and no >250ms stalls (100/2 action p95 78-105ms, receipt p95 129-136ms, versus 241-251ms on WSS). At 200ms RTT every action is still applied exactly once (p95 122-157ms), but receipt stalls above250ms (3-88 per minute) fail the stall criterion; that is the link's own round trip, recorded rather than hidden. The measurement found two real behaviours: a skill tapped during another move vanished silently (now buffered for0.8s with the aim it was pressed with; a buffered skill that cannot play, is displaced by a newer skill/ultimate or is cancelled by a dodge reports `refused:busy`/`superseded`, and the measurement requires each buffered skill to resolve later; RPG-09), and the first press inside safe camp is filtered by the authored camp rule (now labelled `camp_safe`, not counted as loss).

Transport under CPU load (2026-12-13): CI exposed live DTLS members being retired mid-hunt (`TLS handshake error -30464`). Cause: the link retired a peer after 32 packets between two polls, while a client resent every pending input every20ms, so a slow authority poll read a legitimate backlog as a flood; the member's next packets then reached the server as failed handshakes. Fix: a time-based server budget (256 packets + 400/s per2s window; the 400-packet flood probe is still retired), no client self-disconnect on the verified authority's backlog, and resends bounded to 4 per20ms round (least recently sent first). Local 4-client trusted DTLS under CPU load (24 busy loops per 24 cores = 1x, 48 = 2x): the old code failed 4/4 at 2x with transport errors. The shipped batched-resend code passed 4/4 at 1x. A later revision (budget windows opened at the previous poll, commit9bc289d) at 2x failed 3/4, every failure the journal's designed `delivery_expired` bound (inputs older than15 ticks are refused, not applied late), with no link or handshake errors. The matrix was rerun on the final code (`build/logs/dtls-netem-batch.log`): 100ms/2% passes with zero stalls (action p95 78-101ms) and every case applies every action exactly once with exact aim; 200ms cases still fail the stall criterion as before.

RPG-05 local slice, Thornveil Barrow (2026-12-13, 0.38.0-rpg3): Mossbrook's Barrow button opens at adventurer level3 (no boss win needed). The barrow has two chambers of nine tougher Barrow monsters (140HP) that stay down for the visit; clearing them wakes the Warden (Moss Golem, dungeon tier) in the Sanctum. Ordinary defeats save exactly once like field kills (20XP); the Warden win pays the standard golem rewards plus 60XP and a guaranteed rare; failure keeps saved kills. Every visit is a fresh scope, so the barrow pays again on replay. Evidence: dungeon sim/progression units (176 total), the real town-to-Warden scene test `dungeon_adventure`, rendered standard/wide/cutout captures (`tests/capture_dungeon.gd`), and the full `tools/check.sh` gate. Local solo only: the party dungeon through the authority is the next RPG-05 step.

RPG-05 party barrow (2026-12-13, after 0.38.0-rpg3): the authority hosts Thornveil Barrow with `--world=thornveil_barrow` (real DungeonSim, level-3 `level_gate` at join before a slot is taken, dungeon-tier visits saved per member). The snapshot validator knows the barrow (nine creatures, the Warden as spawn100 only after the chambers fall, no respawns, a won ending) and still refuses barrow data on the forest. Party clients build the world named by the snapshot, use Barrow tiers, and announce the Warden and the win. Evidence: session/validator/party-state units; `tools/test_party_barrow.py`, where two native DTLS clients walk the barrow through the real stick, defeat all nine, see the Warden wake after the last kill and win (creature health cut by the test authority for run time; rendered capture inspected). Since then `tools/test_party_barrow.py --trusted` proves the trusted-store settlement too (two seeded level-3 owners with real tickets: one boss win, the Warden's rare, dungeon tier and 580 XP saved each; also with a slow store). Town needs no new entry, because the existing Party button opens the party flow and the world comes from the authority's snapshot (the operator still provides the endpoint). Solo, field and barrow buttons shake red on a refused press, and since protocol 8 party buttons do too: the authority counts each member's refusals in the snapshot (`{n, action, reason}` per hunter) and the party screen shakes the button when its own count rises; the party barrow run proves it end to end (a skill tapped in the safe camp shakes Skill 1 on both native clients).

CI stabilisation (2026-12-13): four CI failures after the party barrow were traced and fixed rather than retried away. (1) Join-time trusted-store requests (ticket redemption, profile load, begin commit) now wait 750 ms instead of 100 ms, because a late ack burned a single-use invitation (`progression_unavailable`) or refused an admitted member (`progression_begin_failed`); combat-time commits keep 100 ms and their retry queue. (2) The operator recovery test reruns the identical command when the tool asks for that. (3) The CI job limit is 25 min (the gate took 13-15 min before the barrow stage). (4) The stalled-renderer test's slow mode (~165 ms instead of ~7 ms) was the forest path grid being built lazily for three creature radii on the first active tick; FieldSim now prewarms them (`test_field_navigation_prewarm`, fails without the fix), and locally the input was applied in 10-26 ms in 8/8 runs with no server frame over 40 ms. After RPG-10, a same-owner rejoin can report progress one save behind the durable store, marked `saving=true`, with the earned progress following in a `progress` message (CI run 49055555492 caught the old test's assumption; `test_party_session.py` now requires exactly that). Run 49046555920 then passed on its second attempt; its first attempt failed `field_adventure` (enemy 3 not defeated within 900 frames), which did not reproduce locally in 7 runs including 3 under 2x CPU stress and is unexplained. A locally injected slow store (10-30% of replies +150 ms) still breaks trusted lifecycle tests: backlog RPG-10.

RPG-10 asynchronous trusted saves (2026-12-13): the authority no longer waits on the trusted service on its main thread. `AsyncTrustedStore` serves requests on one worker thread in order (1.5 s deadline) and answers a caller's identical retry; a join-time request waits up to 15 ms for a healthy service, only on the call that queues it, with one 15 ms budget per engine frame (as first pushed, every poll waited; fixed after review); one redemption per connection and at most 64 queued requests; redemption is keyed per connection so a single-use ticket is redeemed once; joins answer `progression_busy` while saves are pending and continue a begin in flight; saves settle on the first tick after their reply. The authority logs `SLOW_TICK` for ticks starting >50 ms late. Measured with `tools/test_party_session.py` (2 members): before, 2 late ticks of 106-110 ms per run with a normal store, and with `AETHERHUNT_TEST_SLOW_STORE=0.3:150` (30% of replies 150 ms late, `tools/slow_store_relay.py`) 170 ms ticks and a failure; after, 0 late ticks in 2 normal and 3 slow runs, all passing; with four members and the threshold temporarily at 20 ms, 1-3 ticks of 23-25 ms per run with either store and none at 30 ms. With the slow store `test_progression`, `test_party_session`, `test_party_liveness`, the 9 native party cases and the trusted barrow pass; `tools/check.sh` runs a slow-store party session and the trusted barrow. Spec: `docs/superpowers/specs/2026-12-13-async-trusted-saves-design.md`.

RPG-11 monster cards (2026-12-13): an ordinary field or Barrow defeat of a Bristleback, Bogfrog or Sporeling drops that species' card 4% of the time. The roll is the first 32 bits of SHA-256 of the defeat's operation id (`String.hash()` gave near-consecutive values for consecutive respawns, i.e. streaks), so a retried or replayed defeat always rolls the same. Cards socket in preparation only (`socket {item, card}`: owned card, empty socket, slot fits), one per item, decrementing the count; an upgrade keeps the source item's card. Effects apply with their item: Bristleback (weapon) +8% damage, Bogfrog (armor) +18 health, Sporeling (armor) dodge recharge −0.15 s after essences, never below 0.6 s; armor cards stack. Profile schema 5 (v4 items gain an empty socket); the trusted store accepts schema 5; content version `progression-5-cards`. The Forge page lists each equipped piece's socket with Socket buttons and explains owned cards with no free slot (`build/verification/forge-cards.png` via `tests/capture_forge_cards.gd`); a saved drop shows a card banner, the rare sound and a pale-gold gem. Evidence: 209 units / 0 failed (`test_monster_cards.gd`: rate 2.5–5.5% over 8,000 rolls, no respawn streaks, exact retry, socket rules, upgrade keeps card, stacking effects, migration), `hunt_preparation` presses the real Socket button and reloads the save, `field_adventure` shows a saved drop; full `tools/check.sh` passed. Three scene fixtures that build items by hand gained `card:""`; two unit tests moved to schema 5 (the old-save test now migrates a real schema-4 save).

Cards, second pass (2026-12-13): (1) a per-visit random `salt` (begin payload, hunt record; not in the profile view) now salts the card roll, because online the hunt id is the authority's known scope and anyone knowing it could compute which defeats drop; old payloads and records read as unsalted. (2) Boss cards: a won boss hunt (any tier, the Barrow too) drops its species' card 10% of the time; new Gloomling (boots, +6% move speed), Emberwing (weapon, ultimate +20% charge) and Moss Golem (body, +36 health) cards; the hunt debrief lists a card first, in gold. (3) Online proof: `test_party_barrow.py --trusted` seeds a member wearing a socketed Bogfrog helm and sees authority max HP 186 (plain + 18), and checks all 18 saved defeats against the salted roll (Python SHA-256 pinned to the GDScript roll by fixed vectors). Units 214 / 0; full `tools/check.sh` passed; CI run for 9401be3 green.

Ember Ridge, the second field (2026-12-13): `content/ember_ridge.gd` (Ashen Camp, Cinder Slope, Gloom Thicket, Smoke Crag, Ember Roost) with six ordinary Gloomkits and Cinderwings as spawns 11–16 (unique across fields, so a saved defeat names its field; FieldSim reads its world's table). They have 160/150 HP and hit at 0.45× their boss damage, give 30 XP, and drop their species' card at 4% (one card per species). A saved ridge defeat below level 4 is refused (`level_gate`); the town's Ridge button says "reach Lv 4" until then. The field scene now builds its first view for the field's own first spawn. Look: a terrain `region_override` and world `tint` (ground, grass, foliage multiplier) make the ridge ashen with burnt-orange trees (`build/verification/ridge-camp.png`, `ridge-slope.png` via `tests/capture_ridge.gd`). The authority and the field snapshot accept `ember_ridge`. Evidence: units 218 / 0 (`test_ember_ridge.gd`: unique walkable spawns, tuning, sim table and path grids, level gate, 30 XP, salted card); `tests/ridge_adventure.gd` (locked at level 3; at level 4 the real button opens the ridge, six views of the right species, a held-attack Gloomkit defeat saved for exactly 30 XP); full `tools/check.sh` passed.

Ember Ridge online, nameplates and the card album (2026-12-13): the authority now refuses an under-level member at join for a field world's level (`Field.min_level`, like the barrow), before a slot is taken. `test_party_barrow.py --ridge` (now a `tools/check.sh` stage) runs the ridge through the authority with the real trusted store: a level-3 member gets `level_gate`, and two level-4 members' three defeats each saved exactly 30 XP (`saved_kills [3,3]`, `saved_xp [690,690]`); without the join check the same test fails (the refusal never comes). Field nameplates show only for the target and monsters within 14 m, and overlapping plates stack upward on screen with the target kept in place (`client/field/nameplate_layout.gd`, unit-tested; `build/verification/ridge-crowd.png`); monster banners sit above the plate instead of at a fixed boss height. The Forge page has a card album: every card, found ones with effect, slots and owned/socketed copies, unknown ones as ??? with where they drop (`build/verification/forge-album.png`; `hunt_preparation` checks it after the real Socket press). Begin payloads carry a random salt, so a begin retry must resend its queued payload (all retry paths do; a unit test pins the `operation_conflict` for a new salt). Content version `progression-6-ridge`. Units 224 / 0; full `tools/check.sh` passed.

RPG-04 slice, online preparation (2026-12-13; spec `superpowers/specs/2026-12-13-online-preparation-design.md`, reviewed): online rewards are now spendable. `network/prepare_server.gd` is a separate WSS endpoint (no session, no simulation) that admits a ticket for the operator's `AETHERHUNT_PREPARE_SCOPE`, refuses a profile with an active visit, and accepts only `craft`, `equip`, `socket`, `essence`, `variant` and `specialize` (`claim` is excluded on purpose: its date comes from the client). Client op ids are `[A-Za-z0-9_-]{1,40}`, saved as `owner:prepare:op`, so exact retries are idempotent. Every request loads the profile fresh and commits against that revision, reloading once when the service refuses (a stale revision is reported as a generic rejection). Replies carry only `Rules.view`. The party screen's **Online hunter** button opens the Online Forge (`client/party/online_forge.gd`): paste a preparation invitation, then upgrade weapon/armor, socket cards and see the album count, all from the trusted view (`build/verification/online-forge.png`). A race found by the new unit test is fixed: a hunt authority's begin refused because another process saved after its load used to retire the adapter, locking the owner out (`progression_pending`) for that authority's lifetime; a begin the service refused outright saved nothing, so the session now drops it and asks the client to retry with a fresh load. Evidence: units 229 / 0 (`test_prepare_rules.gd`, `test_join_race.gd` failed before the fix); `tools/test_online_prepare.py` (a `tools/check.sh` stage) with the real service: a party field visit closed by an explicit leave, then craft/equip/socket saved, an exact socket retry spending the card once, reused/wrong-scope/in-hunt/cross-authority tickets refused, `finish`/`claim`/colon ops refused as `schema`, and the real party screen → Online hunter → pasted invitation → Upgrade armor → Socket path saving a socketed helm; full `tools/check.sh` passed. Like the WSS party authority, the preparation server listens on plain loopback WebSocket behind an operator's TLS terminator; the process test also joins through `tools/fixtures/tls_bridge.py` as `wss://localhost` with the certificate verified (the client refuses unsafe TLS options). Tickets are minted by the local operator tooling (`Store.issue_ticket`), as for party invitations; there is still no public sign-in. Still open: the solo town shows the local profile; one character across solo and online needs the owner's decision.

Released [v0.39.1-rpg4](https://github.com/caspar5911/aetherhunt/releases/tag/v0.39.1-rpg4) (pre-release, 2026-12-13) from `5a56c35e4e5f5d5efb57c39d1ae03aa2f17a0fe5`: 0.39.0 plus Mossbrook's Online hunter entry. Full `tools/check.sh --export` exit 0 on that source; CI 49084835992 / job 150987772861 success (its log includes the town Online Forge path). APK 0.39.1-rpg4 / code 62, 48,032,286 B, arm64-v8a, v2/v3 signatures with the same certificate as 0.39.0. SHA-256 `e7c6c3b6e870dfa90cc4496d17dd7b08abe2d1febd367fd7255e7221b474164a`; the downloaded GitHub asset matches. From the exported pack, the town, Emerald Forest, Ember Ridge and Thornveil Barrow each ran 180 frames with no script errors. No phone run: the phone playtest is the owner's step.

Owner decision (2026-12-13): the solo adventure and the online hunter stay **separate characters**, and Mossbrook gets an **Online hunter** entry. The town's new button (under Ember Ridge) opens the same Online Forge over the town; the town pauses touch, movement, talk and every town button while it is open, and resumes after Back. The forge says that the online hunter is a separate character. `tools/test_online_prepare.py` now also drives this path: Mossbrook's button, a pasted invitation, then the forge's own Upgrade armor and Socket buttons saving a socketed helm in the trusted store, then Back, with the town resumed and its solo save byte-for-byte unchanged. Opening and closing the preparation launcher now hides and restores the Ember Ridge button too (it previously stayed in place). This closes RPG-05's remaining gap under the owner's decision.

Released [v0.39.0-rpg4](https://github.com/caspar5911/aetherhunt/releases/tag/v0.39.0-rpg4) (pre-release, 2026-12-13) from `39d0c6930ec7782b93ea753f76f4193b9173ed96`: monster cards and the card album, Ember Ridge, field nameplate declutter and online preparation (Online Forge). Full `tools/check.sh --export` exit 0 on that source; CI 49071397400 / job 150945574354 success (its log includes the Ember Ridge and online preparation stages). APK 0.39.0-rpg4 / code 61, 48,032,286 B, arm64-v8a, target 36, v2/v3 signatures with the same certificate as 0.38.0. SHA-256 `e1fb4e5eb1679a11140278e3a89bb4fe1a8f71469a7d18c01b255f430cc0d30e`; the downloaded GitHub asset matches. From the exported pack, the town, Emerald Forest, Ember Ridge and Thornveil Barrow each ran 180 frames with no script errors (`package-checks.json` asset). The earlier candidate `d0ed379` was not released: its CI run 49069714833 failed on the ridge test race fixed below. No phone run and no phone performance claim: the playtest on the owner's phone is the owner's step. Main stays unmerged.

CI fix (2026-12-13): CI run 49069714833 failed the new Ember Ridge stage although the authority refused correctly (`WIRE {"ok":false,"reason":"level_gate"}` in the log). The refused peer quits with exit 1 by design, and the harness raises on any non-zero exit, so whether the test saw the refusal depended on timing. The test now waits for that exit and requires both exit 1 and the logged `level_gate` refusal (three local passes).

Native DTLS handshake retry (2026-12-13): CI run 49057217670 failed when one of four native clients got `dtls_error` during the handshake and never joined (no input reached the authority; the four-member field case timed out). A link that fails before connecting now reopens at most twice (nothing was sent, so the ticket is unredeemed); a closed port still fails after the retries, and the wrong-hostname refusal still refuses.

## Playable party development preview (2026-12-13, codex/playable-party-session)

Protocol7 adds explicit readiness,30-second vulnerable reservations and same-actor waiting/combat rejoin without restarting progression. A full targeted gate passed127 units, existing network/progression and real2/4 trusted-owner proofs, including reward earned while disconnected, lost ACK, transient admission retry and durable closure (8/16 ledger operations). Native client work adds a town Party entry, masked invite, roster/Ready, all six creature/party views, touch combat/revive, bounded movement prediction and remote interpolation, visible trusted XP/material/save state and rejoin errors. The online view does not run combat or write local adventure saves.

Initial focused evidence:132 units/0, native scene safe-area/focus/local-save checks, four-kit local and native stationary-field defeats; actual2/4 native scene clients complete real fights, every hunter contributes, snapshots agree after rejoin, and explicit Leave removes the actor. Trusted native2/4-owner proof covers waiting/combat rejoin, lost reward ACK,40XP during reservation and8/16 durable operations. Graphical two-window full-resolution proof passes. Four-member sessions pass with each kit rendered separately at half3D resolution/full-size UI and three native headless peers; wide/cutout field and invite/error captures inspected. Four simultaneous graphical windows did not pass on this WSLg software renderer, so graphical/device performance remains unaccepted. Snapshot batching and an acknowledged Leave handshake fix graphical-run delivery issues; a reproduced failed-progress send no longer sends another snapshot on a closing socket.

Current native WSS matrix completes all six60-second delay/loss cases with every input acknowledged and zero rejections/pending after a reproduced delayed-burst disconnect was fixed. A bounded16-input burst retains one-token/tick replenishment and fixed combat;133units0. Transport remains **unaccepted**:100ms RTT/2% loss gives241–251ms p95 against150ms,43–66 acknowledgments>250ms per minute. Normal CA/hostname verification remains enabled; the wrong-hostname test refuses before admission/input. New scene regressions also fix reused-party kit controls and duplicate town navigation. See `PLAYABLE_PARTY_SESSION_REPORT.md` for exact evidence and graphical limits.

Released [v0.37.0-rpg2](https://github.com/caspar5911/aetherhunt/releases/tag/v0.37.0-rpg2) from32ac6eee0bc36c24d9ec8f8cbc57e26dcd5dc832. Independent review and its Important-fix regression, complete exact-source CI48997877550/job150707328280 (134units/90art plus gameplay/integrations), APK/Web exports, v2/v3 signatures, previous-release certificate match and independent public-download checksum all pass. APK47938928B SHA256de7098df343914428ab6409f5696fc44dfa7d7c3743d2e5a60dda86b1428d103. Actual packaged town/field/Party start180 frames each. Main stays unmerged; no public game host. New tests also reproduced/fixed ranged auto-approach stopping in camp, Crusher stopping beyond its swing geometry, half-drag/landing-preview errors, historical damage replay and projectile-finish VFX reading a lane as a circle. The latest playable release is0.37.0-rpg2, a limited development preview. Online progress is separate from the local solo profile; unified authenticated online town/preparation/account access, spending remote loot/specializing and deliberate legacy migration remain unfinished. The full owner goal remains active, including dungeons and device/player/comparison evidence.

Final source review found one Important half-open connection defect. A real trusted-process blackhole test failed before the fix and now passes: waiting heartbeat, bounded reservation, neutral held inputs, original-actor/sequence/scope rejoin, stale-socket isolation, forced closing cleanup and durable expiry without rejoin. The corrected exact-source complete CI, export/signature and public-download verification now pass. The preview release includes the fix; this does not complete RPG-04 or transport/device acceptance. See the native party report for transport and device limits.

## Party field authority (2026-12-12, codex/party-field-authority)

Active owner goal remains “continue develop the game to surpass existing similar concept game”. The prior RPG release was verified progress, not proof that this wider goal is achieved. Current next work brings the actual field behind dedicated authority: six server-owned creatures, per-player nearest targeting, all-body movement/Blink/leap contacts, bounded protocol6 snapshots with spawn/generation identity and trusted per-owner field rewards. The field waits for the configured1–4-party size before combat and rejects late admission. This assembly gate precedes ready/loadout UI and reconnect reservations.

Corrected full `tools/check.sh` passed122 units,90 art checks, scenes/UI/gameplay, clearing/forest/Alpha bots, boss+field2/4-client proofs and trusted progression/recovery. Two/four independent field clients complete a real ordinary defeat and agree on canonical state, including safe actor1 removal; authentic SQLite integration proves two separate party owners retain the same defeat without boss-counter inflation. Independent review's clustered-landing and expired-deadline findings were reproduced/fixed; inherited permissive state strings are deferred as RPG-06. See `PARTY_FIELD_AUTHORITY_REPORT.md`. The playable Android release remains0.36.0-rpg1; server foundations alone are not repackaged as a new party APK. Rendered party controls, ready UI, reconnect, current protected-transport impairment acceptance and dungeon play still remain. No native-phone/comparative-quality claim is made.

## RPG field adventure (2026-12-12, codex/rpg-field-adventure)

The owner requested Ragnarok as the reference and approved the proposal for towns, freely explored ordinary-monster fields, character growth/specializations, loot/builds and later party dungeons/bosses. ADR0030 records the change from boss-only/no-character-level play. Android and1–4-player parties remain the first target.

First slice implemented: Explore fields from Mossbrook or preparation; six live Bristleling/Brookfrog/Moss Sprout encounters share combat/HP/cooldowns in the connected forest, with30-second respawns and no per-defeat victory modal. Each acknowledged defeat keeps one common and20XP without boss-counter/rare/essence inflation. Levels1–10 and level2 kit specializations persist in schema4, migrated from old profiles. Boss wins also earn40XP; character stat changes apply in preparation, without a free combat heal. Each kit has two meaningful specialization choices.

Published [v0.36.0-rpg1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.36.0-rpg1), source `80a261aad9913e8a957af9004eadaf69819a0f1c`, [draft PR32](https://github.com/caspar5911/aetherhunt/pull/32). Independent review's terminal-faint reward and scaled-contact findings were reproduced/fixed; compatibility was also re-graded/fixed to refuse old clients before admission. Corrected full five-seed check/export passed115 units,90 art tests, all scenes/authority/store/recovery and actual lost-field-ACK integration. [CI48930305428](https://github.com/caspar5911/aetherhunt/actions/runs/48930305428) passed. Standard/wide/cutout renders inspected; APK town+field content startup checked. APK47,892,850B/code58, v2/v3 signature and previous-release certificate match verified; GitHub digests and independent public APK/checksum download match SHA256 `c56bb4f2af17d95bddfb5a23a93111c23951c2b4fdbe307da03d88fa8d5f63a9`. See `RPG_FIELD_ADVENTURE_REPORT.md`. This remains local play; integrated online party presentation/reconnect, dungeon content and physical-phone acceptance remain open.

## Codex takeover and hunt-chain stability (2026-12-11, codex/hunt-loop-stability)

The owner asked Codex to check progress and take over from Claude. The latest clean source is `fae8f2b` on `claude/hunt-loop`, released as `v0.35.0-loop1`; its draft PR30 CI passed. Codex continues from that source on a new branch in the existing town worktree. Claude's branch, main, earlier worktrees and the published APK remain preserved.

The fresh baseline full check passed: 102 unit tests, 90 Python art checks, all scene/gameplay/UI suites, clearing/forest/Alpha bots, two/four-process authority synchronization and trusted progression/restart/lost-ack checks. The current roster is four weapons and six species, with tiers, quests/trials, saved equipment/essences, the town and the roaming local hunt loop. The latest owner direction remains combat/loot/upgrades/repeat: tracks, gathering and expeditions were dropped in the later direction recorded below. Full online-party presentation/lobby/reconnect and native phone acceptance remain unfinished.

Takeover review reproduced a duplicate-navigation save lock. New tests also reproduced scenery-overlapping roamer starts and a last stand that expired after ten minutes. The corrected regressions pass: 105 unit tests and all nine pairs of successful NEXT/Replay/Home navigation, with one destination and exactly-once win/carve. Changes keep failed-write retry available, place each species outside shared scenery footprints, and keep a last stand enraged until the monster falls while ordinary rage still expires.

Published [v0.35.1-loop2](https://github.com/caspar5911/aetherhunt/releases/tag/v0.35.1-loop2) from reviewed source `42b6c08c8cffcaa5e581fd9b77f051240e35f7d1`, with [draft PR31](https://github.com/caspar5911/aetherhunt/pull/31) stacked on Claude's hunt-loop branch. Independent review found no issues; final local full check/export passed with five clearing/forest seeds, 90 art checks and all authority/store/lifecycle integration. [Clean-runner CI48766506166](https://github.com/caspar5911/aetherhunt/actions/runs/48766506166) passed. APK47867052B, v2/v3 signed, same application ID/certificate as the previous release, SHA256 `7ab3c8bf350a6e3472f4d2b2be0e6ab40cd53bd2d88fee015407ff78ae3602fb`. GitHub asset digests, the independent public APK download and published checksum all match. See `TAKEOVER_PROGRESS_2026-12-11.md` and the refreshed `CORE_MECHANICS_AUDIT.md`. Main remains unmerged; complete playable co-op and physical-phone acceptance remain open.

## Hunt loop: rare-fed upgrades, roaming forest, last stand (2026-12-11, claude/hunt-loop)
Owner asked to "make it a complete and fun game". Three changes to the kill, loot, upgrade, repeat loop:
- **Rares now matter.** Weapons go to level 4 (+30/+50/+75%; levels 3-4 cost the monster's rare) and each armor piece can be reinforced (+28 HP, one rare). The Forge and debrief say which monster to hunt and that Alpha/Elder wins and the Trial guarantee rares. Weapons glow brighter per level, and every material has a name. Content is now `progression-3`; old saves stay valid.
- **Roaming forest.** Real forest hunts have two other unlocked monsters roaming (their own sims, not solid, not targets, tagged, kept away during a fight). A fresh visit's monster grazes in the meadow near camp. After a win, NEXT settles the win and carve, then starts a new saved hunt against the nearest roamer where it stands. The chain carries over and refills.
- **Last stand.** A monster weakened below 30% in the forest rages to the end instead of fleeing to its nest to heal.

Tests: new forest_roaming; NEXT added to the write-failure navigation test; upgrade-plan units for the ladder, old saves and hints; open_world rewritten for the last stand. Forest bots on 5 seeds: careless loses all, skilled wins all. Roamers add about 50 draw calls (623 vs 577, desktop). See docs/adr/0029-hunt-loop.md. POCO playtest still pending.

## Mossbrook town hub (2026-12-10, claude/town-hub)
Owner asked for a town with NPCs. The game now boots into Mossbrook, a walkable town: the Hunt Master at the gate (Target/HUNT), the Smith (Forge), the Elder (Quests) and the Trainer (Loadout/Practice). Each one's TALK opens their page of the unchanged preparation screen over the town. Four villagers walk and chatter, and gold "!" alerts show an affordable upgrade or a claimable quest. Home and Upgrade gear return to the town, and Hunt again still restarts directly. The town is presentation only: no progression, reward or authority change. New tests: tests/town_scene.gd (real scene: walk, wall, TALK per NPC, menu blocks town input, HUNT, Home, Upgrade gear, broken save) and tests/unit/test_town_layout.gd. Existing navigation tests were updated to expect the town. Real-window captures: tests/capture_town.gd. Phase 2 (several roaming monsters in the forest) is not started. See docs/adr/0028-town-hub.md. POCO playtest still pending.

## Aether Staff full-body target (2026-12-05, codex/aether-staff-visual-target)
Original tailored clothing/crescent staff implemented. Explicitly replaces old non-Skin armour; source hands/head/rig/non-upper motion/clip timing and other kits remain protected. GLM returned no usable code, parent took over. 3133imported poses and4948garment rays pass after independent fit/capture findings were reproduced/fixed. Final re-review clear; corrected full check/export/signature passed96unit/90art plus integrations. Clean-runner CI passed; published [v0.33.0-quality21](https://github.com/caspar5911/aetherhunt/releases/tag/v0.33.0-quality21) from ce2bbc9058735e4937db7e354a8f7973b6ccde58 with [draft PR28](https://github.com/caspar5911/aetherhunt/pull/28) stacked on PR27. Signed APK and independent public-download SHA256 verified: `85e74673ed882e18adaeb24708254cbbda0853ae0db1f7701998f9f6d9305fcf`. Main remains unmerged; POCO unavailable and broader commercial/native/player goal remains open. See STAFF_VISUAL_TARGET_REPORT.md.

## Forest landmark family (2026-12-04, codex/forest-landmark-art)
Original geometry/material redesign under verification. Main shared landmarks75parts/7176tris; source simulation/content/network unchanged. Local GLM bounded bark helper corrected/tested; canopy seam counterexample fixed. Fresh review inward-normal finding reproduced/corrected; directional tests and independent normal/render recheck close it. Corrected local full check/export/signature passes96units/81art plus all integrations. Published [v0.32.0-quality20](https://github.com/caspar5911/aetherhunt/releases/tag/v0.32.0-quality20), source `562b6258cba2ba2b8957378ed4d88f30f871e592`, with [draft PR27](https://github.com/caspar5911/aetherhunt/pull/27) stacked on PR26. Corrected local full check/export, clean-runner CI47320535195/job144998580274, v2/v3 signatures, GitHub asset digest and an independent public download SHA all pass. APK47545975B SHA-256 `166d7f00b36a76d6bfde989d58cd1e431c3217ffc7346fd3c34148f2563f6c90`. Main remains unmerged; no live/model/endpoint change. Broader/native/player/commercial gates remain open. POCO unavailable; native FPS/heat/touch/player/commercial acceptance remain open. See FOREST_LANDMARK_ART_REPORT.md.

## Trusted acknowledgement verification (2026-12-04, codex/trusted-progression-settlement)
GitHub found a timing assumption in the progression fixture: terminal combat was checked before a missing storage acknowledgement recovered. Real200ms delayedACK reproduction showed SQLitewins1 with adapterpendingfinish. Test now drives actual bounded authority retries; deterministic droppedfinishACK case passes, permanently missingACK still fails. Production game/authority/store/reward rules unchanged. Independent focused review clear; patch0.31.1-quality19/code52 local full check/export/signature and clean-runner GitHub CI passed (96 units,74 art checks plus full integrations). Published [v0.31.1-quality19](https://github.com/caspar5911/aetherhunt/releases/tag/v0.31.1-quality19), source `ec58b713fd541e100bb9288833a436259dd2a537`, with [draft PR26](https://github.com/caspar5911/aetherhunt/pull/26) stacked on PR25. Clean-runner CI, local full check/export, v2/v3 signature, server digest and independently downloaded APK SHA all pass. Main remains unmerged; no live/model/endpoint change. See TRUSTED_SETTLEMENT_CHECK_REPORT.md.

## Bristleback surfaces and crest attachment (2026-12-04, codex/bristleback-painted-surfaces)
Original chestnut/fur/muzzle/ivory/bristle/hoof albedo/roughness over the original quadruped, with an explicit crest POSITION/NORMAL attachment correction. All63 root points embed in the actual torso; original input/body/tusks/eyes/skin/rig/motion remain exact. Shared missing-UV defect reproduced/fixed; previous Golem/Emberwing rebuilds remain identical. Corrected full check/export passed (96 units,74 art checks plus scenes/bots/network/progression), Android0.31.0-quality19/code51 v2/v3 signature verified. Earlier APK superseded, no release of it. Independent scoped review clear after closing a resized screenshot evidence issue; capture dimension guards/rerenders and updated exports verified. Published [v0.31.0-quality19](https://github.com/caspar5911/aetherhunt/releases/tag/v0.31.0-quality19), source `8f7974dcda9f525732eba9823afe846ab05161f5`, with [draft PR25](https://github.com/caspar5911/aetherhunt/pull/25) stacked on PR24. GitHub asset digest and an independently downloaded APK SHA-256 match the signed local build. Main remains unmerged; no live service or model serving change. PR stays draft. See BRISTLEBACK_SURFACE_REPORT.md. Native POCO/player/coarse geometry/commercial gates remain open.

## Vanguard full-body target (2026-12-04, codex/vanguard-visual-target)
Original layered ivory/jade outfit, fitted trousers/boots, tapered low sword and pointed-oval shield with mounted rear grip replace the Vanguard silhouette. Rig/head/torso/lower-body curves/contact timing and other three kit assets are preserved by scoped git-baseline checks. Fresh review reproduced/fixed the shield attachment; re-review clear. Final full check/export passed (96 units,57 Python checks plus scene/gameplay/network/progression); Android0.30.0-quality18/code50 v2/v3 signature verified. Published [v0.30.0-quality18](https://github.com/caspar5911/aetherhunt/releases/tag/v0.30.0-quality18), source `20ead35062c110898484199447a171a54e549ac6`, with [draft PR24](https://github.com/caspar5911/aetherhunt/pull/24) stacked on PR23. GitHub asset digest and an independently downloaded APK SHA-256 match the signed local APK. Main remains unmerged; no live authority or model serving change. See VANGUARD_VISUAL_TARGET_REPORT.md. POCO unavailable; native/player/full-roster/world/commercial quality gates remain open.

## Original hunter head craft (2026-12-04, codex/hunter-head-craft)
Original open faces, facial landmarks and four kit hair/head-trim silhouettes replace the source heads. One vertex-colour surface per head,744/836/834/916 triangles; existing body/rig/motion/contact and gear rules preserved through exact semantic checks with numeric UV tolerance. Actual colour rendering, posed head-to-bone attachment, geometry/skin/framing and updated portrait checks pass. Full check/export passed (96 units,48 Python plus scene/gameplay/network/progression), Android0.29.0-quality17/code49 v2/v3 signatures verified. Fresh review reproduced a detached ponytail root; corrected geometry and a counterexample-checked intersection guard close the Important finding. Corrected final full check/export and APK v2/v3 signature passed after the root fix; Published [v0.29.0-quality17](https://github.com/caspar5911/aetherhunt/releases/tag/v0.29.0-quality17), source `1ba7d80e5c0a3a72c13167e6452f3e21ec989f84`, with [draft PR23](https://github.com/caspar5911/aetherhunt/pull/23) stacked on PR22. Independently downloaded release APK SHA-256 matches the signed local APK; main stays unmerged and no live service was deployed. See HUNTER_HEAD_CRAFT_REPORT.md. Native POCO/player/commercial art/full-body/co-op UI gates remain open.

## Crafted equipment identity (2026-12-04, codex/crafted-gear-identity)
Equipped owned recipes now drive independent armour palettes, family-coloured weapons and bounded original helmet trophies across all four kits. Same-kit Forge refresh keeps the preview rig; saved hunts apply gear at startup. Protocol5 adds strict per-hunter server-owned identity; matched clients/servers required, no live deployment. Original GLB bytes/skin/animation preserved by material-index postprocess. New geometry/identity/scene checks pass; fresh review found no Critical/Important issue. Final full check/export passed (96 units,42 Python checks, all scene/gameplay/network/progression); Android 0.28.0-quality16/code48 v2/v3 signature verified. Published [v0.28.0-quality16](https://github.com/caspar5911/aetherhunt/releases/tag/v0.28.0-quality16), source cda9860, [draft PR22](https://github.com/caspar5911/aetherhunt/pull/22) stacked on PR21; downloaded APK SHA-256 matches `8bcbfe3b78a876307aa162a692e9b3e0a1b443ac84dc596859d7c512c2963570`. Main remains unmerged. See CRAFTED_GEAR_REPORT.md. Full bespoke armour art, native POCO/player acceptance and integrated co-op UI remain open.

## Hunt preparation presentation (2026-12-04, codex/hunt-preparation)
Separate Loadout/Target/Forge/Quests pages, fixed hunt summary/actions, larger card art and isolated shipped-kit showcase replace simultaneous forms and an orbiting full-world backdrop. Adaptive safe bounds extend to home/settings; settings now scroll/follow/trap focus. Actual kit/preview/profile/gate/five-layout/modal/real Forge save/recovery checks pass after reproduced fixes. Fresh review's directional focus escape is reproduced/repaired; final full check/export passed (96 units,40 Python checks plus scene/gameplay/network/progression), Published [v0.27.0-quality15](https://github.com/caspar5911/aetherhunt/releases/tag/v0.27.0-quality15), source cd40471, [draft PR21](https://github.com/caspar5911/aetherhunt/pull/21) stacked on PR20. Android 0.27.0-quality15/code47 v2/v3 signature and downloaded SHA-256 verified: `62def0bd9f950df6bd4f3f9deea5c5d732da4be5f6c37940fa50b930847ffdb0`. See HUNT_PREPARATION_REPORT.md. Native POCO/player/art acceptance remain open.


## Terrain surface craft (2026-12-03, codex/terrain-surfaces)
Original seamless moss/earth/litter and shallow authored world-normal data now shade clearing and forest at an 8-metre repeat. Existing regional/path/verge/camp/pool masks, geometry and authority remain unchanged. New periodicity/seam/normal/channel/clean-build checks and actual imported mip/size checks pass; standard/wide/far forest, clearing and warning renders inspected in Mobile/Compatibility. Fresh review found no runtime defect; repaired cross-renderer QA filename collision and verified matching Mobile comparisons. Full check/export passed (96 units,40 Python checks plus scene/gameplay/network/progression); Published [v0.26.0-quality14](https://github.com/caspar5911/aetherhunt/releases/tag/v0.26.0-quality14), source c275c4d, [draft PR20](https://github.com/caspar5911/aetherhunt/pull/20) stacked on PR19. Android 0.26.0-quality14/code46 v2/v3 signature and downloaded SHA-256 verified: `64e5a87c6fef12e9ca6b049619d3d6d025a1b30c178a7218c5603dfd7603bf92`. See TERRAIN_SURFACES_REPORT.md. Native POCO/player acceptance and the wider quality objective remain open.


## Encounter ground indicators (2026-12-03, codex/ground-indicators)
Original flat segmented gold brackets replace raised yellow torus (2048 to264 triangles). Source-shaped warning boundary/interior/progress now uses one surface and reuses local geometry across movement/heading/tick changes; cross union avoids stacked-arm alpha. Actual source occupancy/38304 transformed vertex/timing/lifecycle/material isolation/broken-radius tests and Mobile/Compatibility standard/wide renders pass. Fresh independent review found no actionable issue; final full checks/export passed (96 units,32 Python checks, all scene/gameplay/network/progression); Published [v0.25.0-quality13](https://github.com/caspar5911/aetherhunt/releases/tag/v0.25.0-quality13), sourcee4e5461, [draft PR19](https://github.com/caspar5911/aetherhunt/pull/19) stacked on PR18. Android0.25.0-quality13/code45 v2/v3 signature and downloaded SHA-256 verified: `f3c64f75fb3c161eb70664041debc6160b3f2b87c42a60727a5b7a603c1af499`. See GROUND_INDICATORS_REPORT.md. POCO unavailable; native feel/FPS/heat and broader artistry/player acceptance remain open.


## Moss Golem surface craft (2026-12-03, codex/golem-surfaces)
Original stone fractures/strata/lichen and moss maps replace flat surfaces, preserving existing crystals,1824 triangles/7 surfaces and all rig/animation/non-UV triangle data. Shared source-preserving baker reproduces Emberwing bytes/pixels; golem UV atlas48.77% occupied/zero overlap,3546 to3812 vertices. Imported2408-pose/mip/material/plate/core/regrowth and existing tier/feedback checks pass; desktop original/derived/posed/wide/core/portrait renders inspected. Fresh independent review completed; final full checks/export passed (96 units/32 Python checks plus scene/gameplay/network/progression). Published [v0.24.0-quality12](https://github.com/caspar5911/aetherhunt/releases/tag/v0.24.0-quality12), sourcebcb39b2, [draft PR18](https://github.com/caspar5911/aetherhunt/pull/18) stacked on PR17. Android0.24.0-quality12/code44 v2/v3 signature and downloaded SHA-256 verified: `fb347910d23132f07cfd745d93aa3723f2c69b6b3a9add8aec57a49149404bf1`. See MOSS_GOLEM_SURFACE_REPORT.md. POCO unavailable now; native touch/FPS/heat and real-player acceptance stay open.


## Hunt usable-screen layout (2026-12-03, codex/hunt-safe-area)
Shared mobile safe viewport for hunt HUD/touch/coach/tracker/settings with transformed touch ownership, change-reset and matching camera/head/foot regions. Fixed forest-caption overlap and reproduced/fixed modal layout settling. Scaled/origin/input/4320-tick cutout camera/modal checks and independent review pass; actual standard/wide/modal/offscreen renders and final full checks/export pass (96 units,20 Python checks plus scene/gameplay/network/progression). Published [v0.23.1-quality11](https://github.com/caspar5911/aetherhunt/releases/tag/v0.23.1-quality11), source5dd8484, [draft PR17](https://github.com/caspar5911/aetherhunt/pull/17) stacked on PR16. Android0.23.1-quality11/code43 signature verified; downloaded SHA-256 matched `e4e10c6305a3dfc163d5220a0b352768463446d5145bbbf2ac7eed2cfb281c5a`. See HUNT_SAFE_AREA_REPORT.md. Owner says POCO unavailable now; native OS/touch/FPS/heat and real-player acceptance remain open.

## Combat interface craft (2026-12-03, codex/combat-interface)
19 original kit-specific glyphs, measured readable ability labels and rebuilt encounter/hunter headers with true party-scaled HP and part damage/break/regrowth cues. Input targets/gestures preserved; returning camera guard clears the new row. All-kit/aspect/state and extended camera checks, actual normal/wide/state renders, independent review and full check/export passed (96 units,20 Python checks plus scene/gameplay/network/progression). Published [v0.23.0-quality10](https://github.com/caspar5911/aetherhunt/releases/tag/v0.23.0-quality10), sourcea0f41ed, [draft PR16](https://github.com/caspar5911/aetherhunt/pull/16) stacked on PR15. Android0.23.0-quality10/code42 v2/v3 signature verified and downloaded SHA-256 matched `311feaae96412b056bcc24883e19922f1c1902bba651e60fddf1d60f34f05544`; see COMBAT_INTERFACE_REPORT.md. Physical POCO/player acceptance and broader art remain open.

## Emberwing authored surfaces (2026-12-03, codex/emberwing-surfaces)
Original baked scales/wing/scute markings and roughness over unchanged source geometry/rig/motion. UV-only unwrap and exact attribute remap retain source animation/skin bytes;1472 imported bone samples match. Source/tier/material/mip/clean-bake checks pass after reproduced fixes. Actual standard/wide/pose/rage/break/portrait renders and Compatibility map check completed. Review findings fixed; final full checks/export passed (96 units,20 Python checks plus scene/gameplay/network/progression). Published [v0.22.0-quality9](https://github.com/caspar5911/aetherhunt/releases/tag/v0.22.0-quality9), source99503c4, [draft PR15](https://github.com/caspar5911/aetherhunt/pull/15) stacked on PR14. Android0.22.0-quality9/code41 v2/v3 signature verified; downloaded SHA-256 matched `cfc5b878c9dfd3ffda7ced04920678dfcec976a4e3084f68d8103f030b4e16f5`; see EMBERWING_SURFACE_REPORT.md. Native POCO/player evidence and further original art remain open.

## Monster material identity (2026-12-03, codex/monster-material-identity)
Four blanket-tinted monsters now retain distinct eyes, body/secondary regions, horns and props. Actual source names and all18 species/tier combinations pass material/feedback/break checks; boar/golem source surfacing preserved. Local GLM supplied a reviewed palette proposal. Standard/wide gameplay, rage/break states and portraits inspected; fresh review and final full check/export passed (96 units,12 Python checks plus scene/gameplay/network/progression). Published [v0.21.1-quality8](https://github.com/caspar5911/aetherhunt/releases/tag/v0.21.1-quality8), sourcece9cc7b, [draft PR14](https://github.com/caspar5911/aetherhunt/pull/14) stacked on PR13. Android0.21.1-quality8/code40 signature verified and downloaded SHA-256 matched `035ed94abe9f10eb824427f016de09bc98d1f320cf0df5f45d8b5f85985e7e4d`; see MONSTER_MATERIAL_REPORT.md. Native POCO/player acceptance and broader art craft remain open.

## Combat framing and attachments (2026-12-03, codex/combat-framing)
Pose-aware fixed42-degree framing now covers actual hunter/monster poses, HUD/coach head clearance and clear thumb space. Offline bind boxes avoid runtime vertex scans; source-hash and posed-vertex checks cover all6 species/4 kits. Corrected100x head-attachment compensation for Bogfrog/Gloomling, added clearing tracking arrows, and extended visual ground without changing collision/movement limits. Static and moving traces, forest-edge/zoom coverage and standard/wide renders pass. Fresh re-review approved; final full check/export passed (96 units,12 Python checks plus camera/gameplay/network/progression). Published [v0.21.0-quality7](https://github.com/caspar5911/aetherhunt/releases/tag/v0.21.0-quality7), source7a47df6, with [draft PR13](https://github.com/caspar5911/aetherhunt/pull/13) stacked on PR12. Android0.21.0-quality7/code39 v2/v3 signature verified and downloaded APK SHA-256 matched `2bc9fead1d759243d6f3165599069d346ee930ac46a3c4c3b83ff3180104db53`. See COMBAT_FRAMING_REPORT.md. Native POCO/player acceptance and further character/monster/world artistry remain part of the active goal.

## Hunter equipment craft (2026-12-03, codex/hunter-equipment-craft)
Four loadouts now have original fitted plate/garment profiles and one shared PBR atlas, replacing the old shared round accessory shells. GLM supplied reviewed cloth-weight math. Runtime material/skin/UV/winding/budget and weapon grip checks pass; full-source rebuild preserves all 11,760 sampled bone poses exactly. Front/rear/attack/run/roll/downed/gameplay captures inspected and portraits rebuilt. Fresh review found no Critical/Important issue; full check/export passed (96 GDScript units, 12 Python checks plus gameplay/network/progression), and 0.20.0-quality6/code38 APK v2/v3 signature verified. Published [v0.20.0-quality6](https://github.com/caspar5911/aetherhunt/releases/tag/v0.20.0-quality6), source 695fc3a, with [draft PR12](https://github.com/caspar5911/aetherhunt/pull/12) stacked on PR11. Downloaded APK SHA-256 matched `a5ab559af6d9097af9e9c6dde0e7926c7b416f194b6cbaf72d73fefc1a47eb7f`. See HUNTER_EQUIPMENT_REPORT.md. Remaining face/anatomy/surface artistry, fixed-camera readability and native POCO/player acceptance remain part of the active goal.

## Hunt debrief and upgrade loop (2026-12-03, codex/hunt-debrief)
Structured loot cards and actual focused/touch/mouse result actions, truthful save/collection status and Upgrade gear route implemented. Actual per-kit wins/craft/equip, failed writes/retry, early winning departure carve and stale practice rewards are scene-tested. Upgrade planner now considers all six existing species; replay preserves tier/trial. New layout/focus checks and Mobile Vulkan captures pass; full check/export passed (96 units), fresh review approved and 0.19.1-quality5/code37 APK signature verified. Published [v0.19.1-quality5](https://github.com/caspar5911/aetherhunt/releases/tag/v0.19.1-quality5), source 025f987, with [draft PR11](https://github.com/caspar5911/aetherhunt/pull/11) stacked on PR10. Downloaded APK SHA-256 matched `553166277e11f61e17c8e07ee0a76800827183d99bba644cfe38b8307e4d9537`. See HUNT_DEBRIEF_REPORT.md. Broader quality goal stays active; character/material artistry and native POCO F9 Ultra/player evidence remain.

## Hunter motion craft (2026-12-03, codex/hunter-motion-craft)
Four role weapon/motion assets, authoritative tick-aligned contact, visible hit-stop, actual guard/casts and weapon-ready locomotion implemented. Phase helper uses the requested local GLM with coordinator review/fallback. New real scene and skinned-asset checks pass, including a finishing-blow freeze reproduced and fixed from independent review. Published [v0.19.0-quality4](https://github.com/caspar5911/aetherhunt/releases/tag/v0.19.0-quality4), source 53e9b86, with [draft PR10](https://github.com/caspar5911/aetherhunt/pull/10) stacked on PR9. Full checks/export passed (92 units); signed v2/v3 APK downloaded and SHA-256 matched `3d8331742831d22a4e50cd0f2b5b656497c818166ffe3ede5dd094380dcc4e1f`. Re-review approved terminal recovery/death. See HUNTER_MOTION_CRAFT_REPORT.md. POCO F9 Ultra is the owner test phone; native FPS/heat/touch remains unmeasured. Broader quality goal remains active.

## Emerald Forest craft (2026-12-03, codex/forest-craft)
Published [v0.18.2-quality3](https://github.com/caspar5911/aetherhunt/releases/tag/v0.18.2-quality3), source ca9ca3d, with [draft PR9](https://github.com/caspar5911/aetherhunt/pull/9) stacked on PR8. Downloaded APK SHA-256 matches `754ab9eb9fca898c18cb2800f9fbeb6b299a605269d78904f29ba5ac6bcccc8e`. Implemented region/boundary ground treatment, proper fern fronds, batched licensed broadleaf trees, solid camp shelter/paving and four original clearing landmarks. Replaced broad invisible island cylinders with shared component footprints; authority and real CharacterBody physics agree. Roaming excludes blocked goals, cached obstacle-aware detours pass real movement checks for all six species, and cutaway keeps the hunter visible behind tall scenery while preserving bases. Fresh reviews found and verified fixes for collision/nav failures; actual front/rear/control and whole-map Mobile Vulkan captures inspected. Final full check/export passed with 89 unit tests, 5 geometric tests, new forest scene/navigation checks and existing gameplay/network/progression checks; all-species navigation extension also passes. Final signed Android artifact publication is recorded in FOREST_CRAFT_REPORT.md. POCO F9 Ultra testing remains pending; broader quality goal stays active. Next craft priority: hunter and weapon motion/first-hunt presentation.

## Original Bristleback craft (2026-12-03, codex/bristleback-craft)
Published [v0.18.1-quality2](https://github.com/caspar5911/aetherhunt/releases/tag/v0.18.1-quality2), source c9a73c4; [draft PR8](https://github.com/caspar5911/aetherhunt/pull/8) is stacked on PR7. Downloaded APK SHA-256 matches `8341a509a8583fe277402717524beebbbf2e8ce6d4f788ad806b01982c2c32c9`. Replaced the Dino-derived upright monster with an original quadruped boar: measured anatomy, four split hooves, curved tusks, mane, original 16-bone rig/15 clips and rebuilt portrait. Walk/run follows actual speed; phase clips match combat ticks; break state, hit-stop, death/interrupted-recovery continuity are verified. GLM supplied reviewed IK/foot targets; coordinator corrected/contact-tested it and took over a no-content review. Fresh reviewer approved after reproduced transition fixes. Final full check/export passed (89 units, 5 geometric tests and full scene/gameplay/network/progression checks); Android 0.18.1-quality2/code34 signed v2/v3. See BRISTLEBACK_CRAFT_REPORT.md, GLM_WORKER_LEDGER.md and PLAYTEST_QUALITY.md. Target POCO F9 Ultra physical acceptance remains unrun. Overall quality goal stays active: map composition, hunter/weapon motion, encounter presentation and real-player evidence remain.

## Quality milestone one (2026-12-03, codex/glm-quality-milestone)
Implemented persistent volume/shake/reduced-flash settings, smooth bounded impact shake, and player Settings in menu/hunt with safe local pause/input restoration. Preferences are separate from progression. GLM supplied two reviewed modules and an independent review; coordinator handled the timed-out audit, integration and regression fixes. See QUALITY_MILESTONE1_REPORT.md and GLM_WORKER_LEDGER.md. Published [v0.18.0-quality1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.18.0-quality1), source ae26a86, with [draft PR7](https://github.com/caspar5911/aetherhunt/pull/7) stacked on PR6. Downloaded APK SHA-256 matches `4ca2da08470751e4f45d8e8e59e154628d77c981a737191e69ee1308fbe232df`. Full check/export passed (89 units, scene, gameplay, bots, real multi-client/progression checks), APK v2/v3 signature verified, actual Mobile Vulkan settings captures inspected. Target phone is owner-reported POCO F9 Ultra; no device is attached, so native performance/heat/touch remain unverified. Overall commercial-quality goal remains active; this comfort milestone does not establish finished art or player retention. Next craft milestone: original quadruped Bristleback and combat animation/readability.

## Graphics redesign (2026-12-03, codex/forest-art-pass)
Published [v0.17.0-art1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.17.0-art1), source75db188; [draft PR6](https://github.com/caspar5911/aetherhunt/pull/6) targets claude/feel-study. Full checks/export and APK v2/v3 signature passed; uploaded APK was downloaded and SHA-256 matched `a99cb795f348116a037c445b3122f2c64dc521f00d248d829fd55822d6756a3a`. No main/gameplay-branch merge.
Owner requested the full current-slice redesign after clarifying that the initial pass was partial. See `superpowers/plans/2026-12-03-graphics-redesign.md` and `GRAPHICS_REDESIGN_REPORT.md`. Hunter costume/weapons, both monsters, both worlds, scenery, menus/HUD/controls and combat effects now use one original aether-forest direction. Model motion, break/armor-regrow and staff silhouette checks pass. Actual Compatibility and Mobile Vulkan captures inspected; independent review found no remaining Important issues after fixes. Integrated newer `claude/feel-study` baseline 87385d4 (v0.16.1-mf30), preserving six species/four weapons, Trials/quests and all progression. Integrated full check/export passes; release preview version 0.17.0-art1/code32. Physical Android validation remains pending.

## Visual improvement pass (2026-12-02, codex/forest-art-pass)
Owner requested improved characters, map, fields and monsters against Mobile Legends quality. Current pass adds continuous noise-varied moss/earth surfaces, rounded paths, instanced grass and flowers, fuller tree silhouettes, exterior rune waystones, matte/rim character materials and shield/head ornament detail. Existing animation rigs and simulation are preserved. Actual forest captures and both monster animation capture sets inspected using Compatibility/llvmpipe. First complete tools/check.sh passed; final export/check results are recorded in ART_PASS_REPORT.md. This remains prototype art, not Mobile Legends production quality; bespoke models, authored terrain transitions, animation polish and physical Android testing remain.
Updated: 2026-12-02 | Milestone: **Playable combat preview v0.2.0-mf1 released; durable progression under review/fixes; physical Android playtest pending**

## World beauty pass milestone (2026-12-02, branch `claude/feel-study`)
The greybox forest (cone trees, sphere rocks) replaced with 11 Quaternius Ultimate Nature Pack
models (CC0, pack zip SHA-256 `92daf8b5…ee09` recorded in ASSET_LICENSES): three tree variants
scaled ×1.9 to a 5–6 m forest wall, three rock variants on the existing collision spheres, a
26-bush thicket ring inside the tree line, real plants and flowers scattered among the tufts
(`clearing.gd`). The menu diorama shares the scene and inherits it. Capture inspected. 81 unit
tests; **Released
[v0.16.1-mf30](https://github.com/caspar5911/aetherhunt/releases/tag/v0.16.1-mf30)** (check.sh
--export exit 0, APK SHA-256 `2a1d3d60…c37b` verified against the downloaded asset).

## Crusher milestone (2026-12-02, branch `claude/feel-study`)
Fourth weapon kit (`content/crusher.gd`): the heavy archetype — slowest swings (0.34–0.50 s wind-ups),
biggest stagger (chain 52 / Quake Slam 90 / Meteor Drop 220), most HP (180), no guard. Meteor Drop
falls for the sim's exact delay_ticks then bursts on the damage tick. Heavy-impact VFX in
`combat_fx.gd`: `_dust` (lingering puffs) and `_meteor` (burning core + trail, burst timed to the
strike); Quake Slam, Hammer Vault and Sunder kick dust. Hammer prop built from the model's sword node
(haft + steel head, original geometry). Registry, gear recipes and launcher picker now cover 4 kits.
Bot gates: careless loses / skilled wins on the Bristleback, 4 staggers per hunt. Meteor verified by
mid-fall + impact captures (both inspected). 81 unit tests; **Released
[v0.16.0-mf29](https://github.com/caspar5911/aetherhunt/releases/tag/v0.16.0-mf29)** (check.sh
--export exit 0, APK SHA-256 `9a7ca2c7…cc2e` verified against the downloaded asset).

## Part-break drama milestone (2026-12-02, branch `claude/feel-study`)
Every species reacts to a break (`bristleback_view.gd`): the Emberwing's torn wing **sags the hover
40%** (verified by before/after captures at unprojected screen positions — the monster visibly
drops), the Sporeling's split cap darkens the body and lists it (roll 0.12), tusks/mane/horns/eyes
keep their effects; break banners name every part across species (`combat_fx.gd` names table).
77 unit tests; **Released
[v0.15.4-mf28](https://github.com/caspar5911/aetherhunt/releases/tag/v0.15.4-mf28)** (check.sh
--export exit 0, APK SHA-256 `9ecf83c3…fb28` verified against the downloaded asset).

## Victory moment milestone (2026-12-02, branch `claude/feel-study`)
The payoff beat (`ui/hunt_hud.gd` + `main.gd`): `monster_dead` fires a gold screen pulse through
`fx.flash_rect`; the end screen animates in — dim fade, title ease-out slam, stats and rewards
staged in, Hunt-again last at 0.9 s — with continuous redraw during the sequence. Captured
mid-animation on the Mobile renderer and inspected. 77 unit tests; **Released
[v0.15.3-mf27](https://github.com/caspar5911/aetherhunt/releases/tag/v0.15.3-mf27)** (check.sh
--export exit 0, APK SHA-256 `3f4ce097…0d16` verified against the downloaded asset).

## Daily quests milestone (2026-12-02, branch `claude/feel-study`)
Retention loop (`content/quests.gd` + reducer schema 3): Win 2 hunts (+3 commons), Break 2 parts
(+1 part), Win under Today's Trial (+1 rare) — paid in the earning species, once per day, ledger
replay-safe. Finish carries an optional `date` (legacy undated payloads still finish, count for no
day); v1/v2 migrations fill empty quests (v1 also erases stray `quests` — caught by the v1 migration
test). **The authority integration caught the stale server schema check**
(`services/progression/store.py` accepted only schema 2) — fixed to accept 2 and 3, exactly the
AGENTS.md same-change server-validation rule. Launcher: quest rows with progress + Claim.
77 unit tests (5 new). **Released
[v0.15.2-mf26](https://github.com/caspar5911/aetherhunt/releases/tag/v0.15.2-mf26)** (check.sh
--export exit 0, APK SHA-256 `55fd0446…1228` verified against the downloaded asset).

## First-hunt coach milestone (2026-12-02, branch `claude/feel-study`)
Onboarding (`client/ui/coach.gd`): a gold banner + progress dots walking a zero-win hunter through
move → attack → dodge → aim a skill → grab loot; each hint clears on the real action (motion polled,
strike/dodge/skill from sim events, loot from the collect signal); hidden once wins ≥ 1. Step machine
pure and unit-tested; `e.move is Dictionary` guard found by the p1 regression suite; the coach tests
now free their Controls (leak tripped `checked_godot`). 72 unit tests. **Released
[v0.15.1-mf25](https://github.com/caspar5911/aetherhunt/releases/tag/v0.15.1-mf25)** (check.sh
--export exit 0, APK SHA-256 `3c56a697…035e` verified against the downloaded asset).

## Sporeling milestone (2026-12-02, branch `claude/feel-study`)
Sixth species: the **Sporeling** (`content/sporeling.gd`: Cap Slam arc, Spore Cloud chill zone at
the farthest hunter, Gob Lob reaching 16.5 m so a kiting marksman cannot camp beyond it; breakable
cap + frills), CC0 Quaternius Mushroom King (`poly.pizza/m/grnFTziU8u`, 43 bones, dino-rig animation
names, tinted moss-green). The `rot` essence (cleave cooldown ×0.8), `RANK_GATES` sporeling=5.
Honest tuning: the careless bot won twice during tuning (tank too soft; marksman camped beyond the
lob's original 14 m) — damage/pace/lob-reach raised until the gates held on sword (seeds 7/42) and
marksman (seed 7). 69 unit tests (4 new). **Released
[v0.15.0-mf24](https://github.com/caspar5911/aetherhunt/releases/tag/v0.15.0-mf24)** (check.sh
--export exit 0, APK SHA-256 `a0aef3f4…ec04` verified against the downloaded asset).

## Today's Trial milestone (2026-12-02, branch `claude/feel-study`)
Daily comeback hook (`content/trials.gd`): three date-seeded modifiers — Swift (speed ×1.2,
+2 commons), Armored (HP ×1.15, stagger ×1.5, +1 rare), Wary (notice ×1.6, +1 part);
`for_date()` deterministic. Reducer: begin carries optional `trial` (migration fills `""`,
old payloads work, unknown refused), win pays the bonus, hunt records validated.
Launcher: gold TODAY'S TRIAL card starting the trial hunt; practice plain. Bot harness `trial=`.
Skilled bot won under armored (134.6 s) and swift (104.6 s). 65 unit tests (5 new). **Released
[v0.14.0-mf23](https://github.com/caspar5911/aetherhunt/releases/tag/v0.14.0-mf23)** (check.sh
--export exit 0, APK SHA-256 `bc0b7c12…c29a` verified against the downloaded asset).

## Menu diorama milestone (2026-12-02, branch `claude/feel-study`)
Living title screen (`launcher.gd _build_diorama`): the real clearing renders in a SubViewport
behind the menu UI, camera slowly orbiting (9 m radius, 15 m up, −62°, one lap ≈2 min) under a
0.18-alpha veil. Framing tuned by capture under Forward Mobile (started inside the treeline).
60 unit tests green; check.sh exit 0. **Released
[v0.13.3-mf22](https://github.com/caspar5911/aetherhunt/releases/tag/v0.13.3-mf22)** (check.sh
--export exit 0, APK SHA-256 `2fde705c…3ff6` verified against the downloaded asset).

## Ability VFX milestone (2026-12-02, branch `claude/feel-study`)
ML-style ability flash (`fx/ability_view.gd`): projectiles are white-hot **HDR cores**
(albedo 2.6,1.6,0.6) that the environment's glow pass blooms, with a soft outer shell node;
fields get hot rim colour; pierce flashes HDR blue-white; every effect ends in a bright
**impact pop** (alpha spike + 0.3 s fade) instead of a silent vanish. Mid-fight capture vs the
Gloomling under Forward Mobile inspected (telegraph lane + flashes read). 60 unit tests green.
**Released [v0.13.2-mf21](https://github.com/caspar5911/aetherhunt/releases/tag/v0.13.2-mf21)**
(check.sh --export exit 0, APK SHA-256 `809b3fbf…fa6c` verified against the downloaded asset).

## Ink outline milestone (2026-12-02, branch `claude/feel-study`)
Cartoon-ink outlines on every character (`bristleback_view.gd _ink_pass`, shared by `hunter.gd`):
a `next_pass` StandardMaterial3D — unshaded, `CULL_FRONT`, `grow_amount 0.06`, flat dark ink.
Renderer findings recorded: `grow` renders on **Mobile/Vulkan** (what Android ships) but draws
nothing under desktop Compatibility/llvmpipe; a custom vertex-displacement shader that works on
static meshes **blacks out the scene on skinned meshes** under Compatibility. All future captures
must use `--rendering-method mobile --rendering-driver vulkan` (lavapipe) — the same renderer
phones use. Verified: clean ink on the Alpha Bristleback's horn/claw/back and the hunter at game
distance. 60 unit tests green. **Released
[v0.13.1-mf20](https://github.com/caspar5911/aetherhunt/releases/tag/v0.13.1-mf20)** (check.sh
--export exit 0, APK SHA-256 `58c53b0c…9094` verified against the downloaded asset).

## Marksman milestone (2026-12-02, branch `claude/feel-study`)
Third weapon kit: the **Marksman** (`content/marksman.gd`) — the owner's Layla-style request, built
clean-room (original CC0 assets only; the owner asked to copy Mobile Legends' Layla and was declined).
Rifle chain at 14 m (longest reach; tuned down from 16 m after the careless bot **won** by kiting seed 7),
Implosive Round (burn field), Piercing Round, Longshot Cannon (delayed ultimate), no guard, 130 HP,
Roll dodge. Model: Quaternius Animated Woman + Sniper Rifle (CC0, licensed with checksums; the rifle asset
has an internal ×100 node — 7.24 m as loaded, scaled to ~1.1 m on Wrist.R). Geometry `gun` shares the
staff's gun-animation handling. `WEAPON_IDS`, marksman gear recipes per species, bot harness `weapon=` arg.
Balance: careless lost / skilled won on Bristleback (seeds 7/42) and Gloomling (seed 7). 60 unit tests
(6 new). **Released [v0.13.0-mf19](https://github.com/caspar5911/aetherhunt/releases/tag/v0.13.0-mf19)**
(check.sh --export exit 0, APK SHA-256 `62acbeeb…3984` verified against the downloaded asset).

## Menu scroll fix (2026-12-02, owner report from a real phone)
The owner's phone cut off the bottom of the menu (HUNT unreachable): the loadout column's minimum height
(822 px) outgrew the 720 px design viewport once 5 species were listed. Fix: the home page is wrapped in a
ScrollContainer (vertical only), tier-card blurbs shortened, cards 96→84 px. Verified at 744×340: the scroll
bar appears and the page scrolls; capture `build/verification/menu-phone.png` inspected. Shipped in
v0.13.0-mf19.

## Style pass milestone (2026-12-02, branch `claude/feel-study`)
MOBA-grade presentation, studied from official Mobile Legends screenshots (observation only; all assets
original — clean-room). Rim light (`rim 0.7, rim_tint 0.55`) on every monster material
(`bristleback_view.gd`) and hunter material (`hunter.gd`); soft glow (`glow_intensity 0.55, hdr_threshold
1.05`) in `clearing.gd add_environment`; hunt HUD bars as dark wells with bright top edge + gold frame and
a dark/gold "Hunt again" panel (`ui/hunt_hud.gd`); seeded grass patches (`clearing.gd _grass_patches`);
centre-focus vignette (`main.gd _vignette_texture`, modulate alpha 0.55). Captures inspected:
`build/verification/style-closeup.png` (rim-lit Alpha, gold bars). **Released
[v0.12.1-mf18](https://github.com/caspar5911/aetherhunt/releases/tag/v0.12.1-mf18)** (check.sh --export exit 0,
APK SHA-256 `20c11bc9…5ebf` verified against the downloaded asset).

## Emberwing milestone (2026-12-02, branch `claude/feel-study`)
Fifth species: the **Emberwing** (`content/emberwing.gd`: Wing Slap, Fire Bomb lobbed at the farthest hunter,
Dive lane that chains ×2 in rage; breakable horns + wings), CC0 Quaternius Dragon (`poly.pizza/m/3rUm1cN3yp`,
tinted ember-red, `WYVERN_ANIMS` flyer map + a 2.2 m `hover` that ends on death). Emberwing loot ids, the
`kindle` essence (per_damage ×1.25), `RANK_GATES` emberwing=4. Bots: careless lost 95.5/94.4 s, skilled won
134.7/143.5 s (seeds 7/42). 57 unit tests (4 new). **Released
[v0.12.0-mf17](https://github.com/caspar5911/aetherhunt/releases/tag/v0.12.0-mf17)** (check.sh --export exit 0,
APK SHA-256 `d7b2320f…d3b5` verified against the downloaded asset). Asset-fetching note: poly.pizza model pages
expose the direct `static.poly.pizza/<uuid>.glb` URL to curl with a browser User-Agent (the page HTML embeds it);
some pack models (Cactoro) ship with a reduced 4-bone rig — inspect before committing to one.

## Gloomling milestone (2026-12-02, branch `claude/feel-study`)
Fourth species: the **Gloomling** (`content/gloomling.gd`: Claw Rake, Cackle Slam, Shadow Lunge lane that
chains ×3 in rage; breakable horns + tail), CC0 Quaternius Blue Demon (`poly.pizza/m/S7jYW6Amye`, tinted
ice-blue with code-built horns). Gloomling loot ids, the `spite` essence (perfects charge the ultimate ×1.5),
`RANK_GATES` gloomling=3. Registry sector validation needs `radius_broken` on every sector (the Gloomling's
swipe carries it unchanged). Bots: careless lost 95.7/95.0 s, skilled won 95.9/105.7 s (seeds 7/42).
53 unit tests (4 new). **Released
[v0.11.0-mf16](https://github.com/caspar5911/aetherhunt/releases/tag/v0.11.0-mf16)** (check.sh --export exit 0,
APK SHA-256 `4bb2b22d…74af` verified against the downloaded asset).

## Elder tier milestone (2026-12-02, branch `claude/feel-study`)
Third difficulty above Alpha: Elder = 2.0× HP, 1.8× stagger, 1.5× damage, 1.2× speed, wind-ups ×0.75 with the
0.5 s floor, shorter rests, purple tint; gated at **5 wins** (`Registry.TIER_GATES`, enforced by the reducer;
Elder wins pay triple commons + 2 rares). First tuning was 2.4× HP and outlasted the skilled bot's 300 s window
— retuned to 2.0×, bots then green (skilled won 245 s, careless lost ~70 s, seeds 7/42). Launcher now shows
three tier cards with generic win-count unlocks. 49 unit tests (3 new). **Released
[v0.10.0-mf15](https://github.com/caspar5911/aetherhunt/releases/tag/v0.10.0-mf15)** (check.sh --export exit 0,
APK SHA-256 `c47d82c3…fcc9` verified against the downloaded asset).

## Ambience + music milestone (2026-12-02, branch `claude/feel-study`)
The looping bed: a 15 s forest ambience (wind, seeded bird chirps, crickets) and a 31 s slow four-chord pad
loop, both original procedural audio from `tools/make_sfx.py`, crossfaded for seamless loops (~2 MB total).
`client/fx/sound.gd` autoplays them only where a real audio device exists (headless runs cannot hear audio and
leaked playback objects at exit, so headless stays silent by design); `set_volume(0..1)` drives the Master bus
(mute at 0); the launcher's Settings panel has a Sound slider. 46 unit tests (loop configuration, bus wiring).
**Released [v0.9.1-mf14](https://github.com/caspar5911/aetherhunt/releases/tag/v0.9.1-mf14)** (check.sh
--export exit 0, APK SHA-256 `75873acc…078f` verified against the downloaded asset). Gotcha for future audio
work: in headless `-s` runs, started AudioStreamPlayer playbacks leak at exit — never autoplay in headless.

## Sound pass (2026-12-02, branch `claude/feel-study`)
All 14 SFX are **original procedural audio** generated by the checked-in `tools/make_sfx.py` (sine/noise +
envelopes, mono 22 kHz, ~160 KB; licence register lists them as original). `client/fx/sound.gd` is a pooled
bank (polyphony 3, pitch jitter, per-sound dB mix, Dummy-driver safe); wired into combat events, swings/dodges,
loot pickups (rare chime), notice roar and won/lost stings. 45 unit tests (2 new: every stream loads+plays).
**Released [v0.9.0-mf13](https://github.com/caspar5911/aetherhunt/releases/tag/v0.9.0-mf13)** (check.sh
--export exit 0, APK SHA-256 `5a7ab9fb…a35f` verified against the downloaded asset). The mix is untested by
ears: first phone feedback should tune LEVELS. Music/ambience still missing (next sound step).

## Beauty pass 2 (2026-12-02, branch `claude/feel-study`)
Forest-floor undergrowth: ferns, tufts and mushrooms on the Emerald Forest's walkable ground (three MultiMesh
draw calls, seeded, clear of camp/nest, no collision; `client/world/forest_view.gd _floor_decor()`), inspected
in the meadow and Fern Hollow captures. **Released
[v0.8.2-mf12](https://github.com/caspar5911/aetherhunt/releases/tag/v0.8.2-mf12)** (check.sh --export exit 0,
APK SHA-256 `682c465c…1b41` verified against the downloaded asset). adb lists no device: the physical playtest
is still pending owner action.

## Beauty pass 1 (2026-12-02, branch `claude/feel-study`) — owner asked to "make the game beautiful like Mobile Legends"
Owner direction: make the game beautiful, Mobile-Legends-like (clean-room: only visual-quality bar, nothing copied).
Step 1 shipped: a living meadow in the clearing — seeded grass tufts + flower dots, two MultiMesh draw calls,
clear of rocks/mud/camp (`client/world/clearing.gd _decor()`); inspected captures. **Released
[v0.8.1-mf11](https://github.com/caspar5911/aetherhunt/releases/tag/v0.8.1-mf11)** (check.sh --export exit 0,
APK SHA-256 `cb4b2234…d812` verified against the downloaded asset). Beauty backlog next: forest floor variety,
hit/victory effects, UI polish, monster idle life, then a phone test for the real quality bar.

## Bogfrog milestone (2026-12-02, branch `claude/feel-study`)
Third species: the **Bogfrog** (`content/bogfrog.gd`: Tongue Lash with breakable throat, Hop Slam, Hop Lunge
lane that chains ×3 in rage; breakable eyes), CC0 Quaternius Frog model (`poly.pizza/m/37wofOCOzG`, same rig as
the shipped models, checksum-verified against the previous asset run; model tint now replaces the texture).
Recipes, bogfrog loot ids, the `bounce` essence and `RANK_GATES` (Bogfrog after 2 wins, generic launcher
message). Bots: careless lost 98.0/96.2 s, skilled won 101.6/105.9 s (seeds 7/42). 43 unit tests (4 new).
**Released [v0.8.0-mf10](https://github.com/caspar5911/aetherhunt/releases/tag/v0.8.0-mf10)**: full
`tools/check.sh --export` exit 0, APK SHA-256 `29f9150c…4ae5` matches the downloaded asset.

## Alpha loot milestone (2026-12-02, branch `claude/feel-study`)
Won Alpha hunts now pay double commons and a guaranteed rare (`progression_rules.gd`: begin carries an optional
`tier`, old payloads and old saves default to standard, unknown tiers refused at begin; content version
`combat-2+progression-2`). Rare pickups announce with a blue RARE banner; the end screen states the bonus.
39 unit tests (4 new). **Released
[v0.7.1-mf9](https://github.com/caspar5911/aetherhunt/releases/tag/v0.7.1-mf9)**: full `tools/check.sh --export`
exit 0, APK SHA-256 `5663b837…0bc0` matches the downloaded asset.

## Alpha tier milestone (2026-12-02, branch `claude/feel-study`)
Monster tiers per the owner's "more to fight" direction: `content/monster_tiers.gd` turns any species into its
**Alpha** variant (1.6× HP/stagger, 1.25× damage, 1.1× speed, wind-ups ×0.85 with a 0.5 s readable floor,
shorter rests; deterministic pure data, species id unchanged so progression/saves/models keep working). Chosen
on the home screen (Standard/Alpha, Alpha unlocks with a win), tinted rust-red in the view. Bots: careless lost
faster (81 s), skilled still won (218 s); a seed-7 Alpha bot line is in check.sh. 35 unit tests (4 new).
**Released [v0.7.0-mf8](https://github.com/caspar5911/aetherhunt/releases/tag/v0.7.0-mf8)**: full
`tools/check.sh --export` exit 0, APK SHA-256 `57242cf8…664c` matches the downloaded asset.

## Feel pass (2026-12-02, branch `claude/feel-study` from `claude/mechanics-foundation`)
A clean-room feel study (`docs/FEEL_STUDY.md`: mobile-MOBA combat-feel targets observed from public gameplay
knowledge, a gap table against Aetherhunt's current values, no copyrighted material) drove three commits:
- **Stick**: dead zone 0.15 hard cut → 0.14 zone with a smoothstep ramp, full tilt at 0.85 of travel; the touch
  stick now goes through the same filter as the gamepad stick (touch drift no longer moves the hunter).
- **Chain buffering**: a tap during a chain wind-up queues the next swing (mashing never drops taps); buffered
  presses expire after 0.5 s (`kit.chain_buffer`).
- **Client polish**: cancel spot 0.62→0.8 attack-diameters; tap-vs-drag threshold scales with screen
  (3% of short edge, 14–40 px); skill-ready rim flash (0.4 s); part-break hit-stop 90/120→100/110 ms; ult
  120/160→110/130 ms; shake capped 0.6→0.35, decay 2.5→3.0/s; damage numbers pop on spawn; guarded hits show a
  small grey number.
Verification: `tools/check.sh` exit 0 (31 unit tests incl. 4 new RED→GREEN, smoke incl. a new touch-drift
check, scene checks, seed-7 bots clearing+forest); five-seed bots: careless lost all, skilled won all in
97–132 s, no faints; captures `build/verification/02-ultimate-aim.png` and `04-ultimate-slam-shield.png`
inspected (bigger ✕, damage-number pop, shockwave intact). No phone test happened (no device attached).

**Released [v0.6.0-mf7](https://github.com/caspar5911/aetherhunt/releases/tag/v0.6.0-mf7)** (pre-release, tag on
`ec2c7ac`): full `tools/check.sh --export` exit 0; APK 29,729,761 bytes, arm64-v8a, debug-signed (v2/v3 verified),
SHA-256 `64235974361eaaab325464143c3b7751bf79f116406bb830b055875459d156c5` — the downloaded GitHub asset matches.
Copy left at `Desktop/Aetherhunt-v0.6.0-mf7-debug.apk`. Owner rule from now on: publish a checked pre-release at
every finished milestone.


## Owner direction (2026-12-02): combat first
"This game is about killing and collecting loot and upgrading and repeating; the fun part is the combat; only take
the monsters from Monster Hunter." Consequences: carving is replaced by loot on the ground (walk over it; v0.3.1-mf4).
**Dropped from the plan:** tracks, gathering nodes and expedition mode (Task 4 slices 3–4). Next: shorten the walk
to the fight, replace flee-and-sleep downtime with more fighting, and add more to fight and collect (monster
variants and tiers, loot rarity, a quick hunt-again loop), then online co-op (Task 5).

## Handover to Claude (2026-12-02)
The owner asked Claude to take over from Codex (Codex ran low on quota mid-Task 3). Claude continues on
`claude/mechanics-foundation`, branched from Codex's last commit `38a70e1` (pushed, with `codex/mechanics-foundation`
updated to it too). Codex's uncommitted STATUS/NETWORK_SPIKE edits were carried over verbatim (`05de18c`); its local
notes (`.superpowers/sdd/…`) stay untracked by design.
- **Task 3 finished:** the open Important finding (admission checked only the `:begin` operation against the
  100-character limit, so a hunt could begin and never save its finish) is fixed with a full-scope check from the
  content registry (`42a0834`, RED→GREEN unit tests). Deferred minor fixed: an empty loadout picker silently used the
  last entry (GDScript wraps index -1) (`07dbe77`). Still deferred: client-side profile owner/revision pinning.
- **Released [v0.2.1-mf2](https://github.com/caspar5911/aetherhunt/releases/tag/v0.2.1-mf2)** (hunt rewards, Forge,
  saved gear): full `tools/check.sh --export` exit 0; 5 bot seeds (careless lost all, skilled won all, 104–135 s);
  APK SHA-256 `d2d0b3cf…a22106`, matching the uploaded asset.
- **Task 4 in progress (open map):**
  - Slice 1 `6e2622b`: a world object (`simulation/world_map.gd`; the clearing is exactly the old circle, the
    Emerald Forest is five areas joined by paths) used by the solo client, the simulation and the authority (world
    id in config); every circle assumption replaced; MultiMesh forest view; `tests/open_world.gd`.
  - Slice 2 `c54a4f6`: roaming, path routing, losing interest, fleeing to the nest and capped resting, a camp that
    is safe both ways (the forest bots found a hit-from-camp loophole), edge arrow and area name. Start hunt defaults
    to the forest. Forest bots (5 seeds): careless lost all, skilled won all in 87–147 s; clearing bot times are
    identical to before. One forest seed runs in `check.sh`.
  - **Released [v0.3.0-mf3](https://github.com/caspar5911/aetherhunt/releases/tag/v0.3.0-mf3)** (APK SHA-256
    `9ae0f18f…0185`, matching the upload).
  - After release, review-driven checks (`2be2b5e`, no game code changed, all passed first time): the Moss Golem in
    the forest (every path at its size; roams, flees, rests, wakes enraged; bot seed 7: careless lost, skilled won
    in 191.7 s) and a saved forest hunt keeping its win and materials (`tests/forest_rewards.gd`, in check.sh).
  - CI: the workflow did not run on this branch until `bf57edc` (it listed only main and Codex's branch); it does
    now, and draft PR #4 (base `p1-bristleback`) holds the branch for review.
  - **CI is flaky** in Codex's trusted-progression real-process tests (`tools/test_progression.py`): the same commit
    passes on one run and fails on another, a different check each time (admission after recovery, events committed
    before the result view, online craft, one 180 s timeout); Codex's `38a70e1` failed in CI too; locally 6/6 pass.
    Combat, forest and bot checks have not failed in CI. Next task before slice 3: find and fix that race.
  - Remaining: slice 3 tracks, gathering and an interact action through the authority (protocol bump; world id in
    snapshots; `gather:<node>` in the operation-length rule), slice 4 expedition mode.
- **Then:** Task 5 (co-op client, lobby, transport: ENet/DTLS candidate per NETWORK_SPIKE).
- Codex's worktree (`~/projects/aetherhunt-p1-completion`) still sits on `codex/mechanics-foundation` at `38a70e1`.
  If Codex is restarted on Aetherhunt, point it at `claude/mechanics-foundation` so two agents do not diverge.

## Latest owner direction: mechanics first
The owner confirmed online co-op belongs in the core foundation and accepted 1–4-player party copies of freely explorable maps, persistent progression and authoritative co-op. A shared social town remains later. See ADR 0005 and `CORE_MECHANICS_AUDIT.md`.

The owner subsequently asked “can you do everything on your own first,” authorizing independent implementation and routine builder choices. The specification is at `superpowers/specs/2026-12-01-mechanics-foundation-design.md`; execution follows `superpowers/plans/2026-12-01-mechanics-foundation.md` on `codex/mechanics-foundation`. Implementation starts with dedicated authority and real-process clients. P1 physical-device validation remains pending; implementation authorization does not claim or waive that result.

Hardware available: one Android device and one iPhone; no Mac. Four-player automation uses independent desktop/headless processes. Produce Android artifacts; native iOS build/sign/test remains pending access to Mac/Xcode. No paid hosting, public ports or main merge is part of this execution. The owner subsequently explicitly requested milestone releases to try progress; publish checked playable GitHub prereleases and continue implementation after each. Task 7 (playable combat preview/release) now follows Task 2 before progression work.

**MF-00A early authority:** complete through `c77ca0e`, independent task review approved. Dedicated loopback Godot authority runs the existing combat at 60 Hz with 20 Hz snapshots, bounded intent-only movement, shared collision, 250 ms stale-input reset and strict command/ownership/sequence validation. Review repaired dodge-edge direction loss, moving-monster landing contact and charge body/terrain handling, with reproducing regressions. Two and four independent Godot clients matched canonical snapshots; full party rejected a fifth and reconnect began a fresh sequence. Unit (23), smoke (62), P1 regression (20), authority and seed-7 bot checks passed. Preliminary desktop-loopback median acknowledgment was ~8.4 ms, max 10.0 ms; this does not establish impaired-network acceptance. Current reconnect creates a fresh actor; reserved combat/progression restoration belongs to MF-04. Protocol and reproducible commands are in `NETWORK_PROTOCOL.md`. MF-01 representative reusable combat content is next. No new physical-device test has occurred (adb lists no attached device).

**MF-01 representative combat rules:** complete through `a5b7e91`, independent task review approved. Mixed Sword and Shield/Aether Staff parties use a validated content registry against Bristleback or Moss Golem. Implemented projectile/field/piercing/delayed effects, Blink in the authority adapter, status resistance, Golem plate/core/regrowth, interrupted held revival, camp-return faints, party scaling and Team/Solo Surge. Definitions-only variants and instance separation are tested. Review fixed assisted online Starfall, locked telegraph snapshots, far-target range, malformed inbound messages and incomplete content validation. Content/authority, 23 units, 62 smoke, 20 P1 checks, seed-7 bots and two/four mixed-client processes pass. Task 7 now makes these rules accessible in a local Android combat preview; it does not deliver the full online client or progression.

**Network measurement:** the reviewed `c77ca0e` WebSocket baseline was tested with four real clients and actual isolated Linux netem. At 100 ms RTT/2% loss, p95 input acknowledgment was 242–267 ms and exceeded the 150 ms target; observed long stalls also exceeded the budget, and a legitimate delayed burst hit rate rejection. WebSocket is unaccepted for final co-op. Task 5 must evaluate the planned UDP fallback and repeat final-protocol testing. See `NETWORK_SPIKE.md`; loopback snapshot correctness is separate evidence.

**Playable MF-01R preview:** [v0.2.0-mf1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.2.0-mf1) is published, tag target `5e05364`. `609779d` adds selectable weapon/species combinations, Staff touch aiming/Blink/effects, Golem plates/core/telegraphs and repeat/return-to-loadout. Independent review approved with no Critical/Important findings. Final full five-seed check and exports passed; APK version 0.2.0-mf1/code2 is 28,657,387 bytes, signed v2/v3, SHA256 `0a64eedd5f6381812ecf0b566925b27d49d3851a75ee5e7d2b8d8e51aa7cff53`, matching the uploaded GitHub asset digest. Exported PCK starts cleanly. Actual captures inspected and Golem framing corrected. See `TEST_REPORT_MF1.md`. Durable progression continues next; the download is a local solo combat preview, not full online/open-world/progression completion.

**MF-02 durable progression:** implemented in `9ca9851`, currently in the independent-review fix loop. Actual Controls-driven hunt -> rewards/carve -> Forge/equip/essence -> changed combat -> process relaunch passed, plus authenticated separate SQLite-service integration, six store/crash/retry tests and the existing checks. Versioned local profiles remain separate from trusted online profiles; no automatic import. Independent review identified pending-victory/navigation conflicts and orphaned active hunts on disconnect/restart; these are being repaired before any progression APK release. `v0.2.1-mf2` is not published yet.

**UDP candidate evidence:** test-only commit `7301d9a` preserves an isolated ENet/DTLS experiment. The full six-case matrix completed with all 2,400 intents acknowledged per case and no rejected inputs. At 100 ms RTT/2% loss p95 was 108.5–133.4 ms with zero long stalls; wrong expected hostname failed TLS before any input. See `ENET_SPIKE.md`. This is old-baseline transport evidence plus a current-protocol smoke, not the integrated four-player client/reconnect milestone. GitHub CI for the published MF1 tag source completed successfully.

## Game-development skills installed
At the owner's request, installed 41 selected Godot/gameplay/mobile/Blender skills in the project and active Windows Codex/WSL Claude profiles. Source versions, licences, per-file hashes and routing guidance are recorded in `GAMEDEV_SKILLS.md` / `GAMEDEV_SKILLS.lock.json`. All package copies and references were checked; four Python helpers parsed. The installed Godot checker inspected 61 game files with zero errors/warnings. No runtime game files or release binaries changed. Skills are available to the next Codex turn; an existing Claude session may need to refresh/restart its skill discovery. Installation does not imply approval of the draft mechanics specification.

## Current branch and handoff
- Active mechanics work: `codex/mechanics-foundation`, worktree `/home/casparlzk/projects/aetherhunt-p1-completion`; based on preserved P1 completion branch.
- Based on `p1-bristleback` at `aebec8b`; copied its 15 in-progress files into this isolated worktree before editing. Claude's worktree was left untouched. `main` is not automatically updated.
- Scope: independently implement the bounded mechanics foundation under the owner's later authorization, publish checked playable milestones and continue. Phone acceptance remains unverified; production hosting, paid infrastructure and main merges remain outside scope.

## What exists
- Native Godot 4.7.2 project; greybox forest, hunter, Bristleback; touch/keyboard/gamepad input; fixed camera and auto-target.
- Combat rules independent of presentation: three-hit chain, Cleave, Shield Charge, guard/perfect guard, two-charge dodge/perfect dodge, breakable parts, stagger, rage, knockouts and hunt restart.
- Bulwark Slam: earned Aether gauge, ready glow, assisted tap or distance-sensitive aimed leap, landing preview, damage/stagger/interrupt, shockwave and five-second area shield for living hunters. No self-charge from ultimate hits or breaks.
- Lifecycle and landing fixes: OS-canceled touches, focus/pause resets, both levels of buffered input, joystick reuse, prior dodge steering and post-leap slide. Leap vaults the monster, respects solid scenery and avoids occupied destinations (ADR 0004).
- Local browser build and signed arm64 Android debug APK; check script and CI run units, smoke, focused regressions and a bot seed.

## Fresh verification in this completion session
- Full `BOT_SEEDS=7,11,42,99,2026 tools/check.sh --export`: **exit 0**.
- **23 unit tests, 0 failures; 62 smoke checks, 0 failures; 20 focused scene regression checks, 0 failures**.
- Five seeds (7, 11, 42, 99, 2026): careless bot lost all five; skilled bot won all five in 109.8-152.0 simulated seconds, without faints. Seed 42 took one charge hit; the others took no hits. These are scripted balance checks, not human playtests.
- Android APK built: `build/android/aetherhunt-debug.apk`, 28,598,064 bytes. Signature v2/v3 verified; target SDK 36, minimum SDK 24, arm64-v8a.
- Four actual rendered captures in `build/verification/`: ultimate ready, aim, leap and slam/shield. Compatibility renderer under WSLg/Mesa llvmpipe; not Android GPU or performance evidence.
- An independent static review found three additional lifecycle/collision gaps; each was reproduced with a failing scene regression and fixed. See `docs/TEST_REPORT_P1.md` for commands, failures repaired, APK checksum and limits.

## Still pending
- P0-09/P0-10/P1-10: actual APK installation, touch feel, readability, Mobile vs Compatibility comparison, FPS/frame times and a 20-minute heat session on real Android hardware. Use `docs/PLAYTEST_P1.md`; 3-5 testers should want another hunt before P2.
- Art remains greybox with procedural poses. MotionBricks evaluation and finished animation are not completed or claimed; no external models, paid tools or sample motions were added.
- Android packaging tools report an optional themed launcher-icon resource warning; build and signature verification pass. Check launcher appearance on the target phone before release work.

## Next action
Review the concrete mechanics-foundation specification and settle its proposed details, then execute it in tested slices. The current released APK remains available for the owner's P1 phone test. Final mechanics acceptance still needs device evidence; multiplayer and production deployment are not implemented.

## Published playtest release
At the owner's subsequent request, published [v0.1.2-p1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.1.2-p1) on 2026-12-01 as a GitHub prerelease. The tag points to verified source `18ff951ad7046f3f72dfb46438b661e6952794c5`; assets are `Aetherhunt-P1-debug.apk` and `SHA256SUMS.txt`. GitHub's uploaded-asset SHA-256 matches the locally verified APK in TEST_REPORT_P1.md. The completion branch was pushed; `main` and Claude's worktree were not merged or modified. The physical-device gate remains pending.
