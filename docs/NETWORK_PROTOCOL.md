# Development authority protocol v7

Current content compatibility: `combat-2+progression-4-field+gear-1`. It incorporates the progression content version so incompatible profile/view schemas are refused before actor or active-scope admission. Protocol7 adds field readiness and same-actor reconnect leases; matched builds are required. No client XP/defeat/preparation mutation packet is accepted.

## Party-field component

The loopback development server accepts `--field --party-size=1..4`. Combat waits for that many admitted profiles and `{type:"ready",ready:true}` from every connected member, then locks new membership. Readiness is a strict boolean; true is idempotent, including the final start acknowledgment. Unready can change only before combat. The native Party screen uses this lifecycle and existing touch controls. Boss reconnect remains a separate fixture.

A field snapshot contains base fields plus exactly `mode:"field",phase,world_id:"emerald_forest",combat_tick,creatures,targets,party_size,members`. Phase is waiting/active/ended; tick is the authority clock, combat_tick stays0 while waiting. Each member has `id,connected,ready,reserved_until`, matching hunter IDs exactly. Connected members have deadline-1; disconnected reservations have a future authority-tick deadline at most1800 ticks away. Waiting disconnects clear readiness. Six creature records contain `spawn,generation,respawn_at,monster`; respawn_at is a combat-clock deadline at least combat_tick while dead, or-1 while alive. Species match the fixed spawn catalogue. `targets` maps actor ID strings to nearest living spawn IDs, or0. Duplicate/spoofed identities, invalid clocks, excess effects or snapshots over32KiB are refused. Movement/Blink/leap landing resolve against all living bodies and scenery on the server. Each admitted owner observes canonical defeats through its separate trusted progression adapter.

`python3 tools/test_network.py --godot /path/to/godot --field-only` runs two and four real clients that ready, defeat a creature and agree on three canonical snapshots. It drops a socket, rebinds the same actor, compares fresh canonical snapshots, then verifies explicit Leave removes it. Old-client/fifth-client rejection and boss fixtures remain covered. `tools/test_party_session.py` adds trusted2/4-owner waiting/combat reconnect, reward earned during reservation, lost-ACK retry and durable closure. Localhost acknowledgments do not establish impaired-network acceptance.

Start the combat-only fixture authority with `godot --headless --path game --script res://network/authority_server.gd -- 0 --fixtures`. It binds IPv4 loopback and prints the selected port. `--trace` prints each outgoing snapshot for tests. Without `--fixtures`, startup requires the trusted progression service environment and a hunt scope described in [the progression contract](../services/progression/CONTRACT.md). Run the two- and four-client transport proof with `python3 tools/test_network.py --godot /path/to/godot`. Results default to `build/verification/network.json`.

## Connection and ownership

Each text WebSocket message contains one JSON object. Client messages are limited to 1,024 UTF-8 bytes. The first message supplies both version strings and a development ticket.

```json
{"type":"join","version":"7","content":"combat-2+progression-4-field+gear-1","weapon_id":"sword_and_shield","ticket":"loopback-test-0"}
```

Only with explicit `--fixtures`, tickets `loopback-test-0` through `loopback-test-4` map to five ephemeral profiles; `loopback-test-0-reconnect` is a separate one-use fixture. These authenticate no real account and have no persistent economy. Otherwise the authority redeems hashed, single-use, scope-bound expiring tickets through its authenticated trusted service. Clients cannot claim owners; duplicate live ownership fails. Admission returns `{"type":"joined","ok":true,"actor_id":1,"next_seq":1,"resumed":false}`. Trusted admission also includes `progress:view,saving:boolean`; changes emit `{type:"progress",view,saving:boolean}` only to that owner. Both are strictly validated. Unjoined sockets expire after five seconds.

Field transport loss neutralizes held/queued input and transport motion while retaining its vulnerable actor and admitted reward scope for1800 authority ticks (30 seconds), including while waiting. Waiting loss clears readiness. A fresh trusted ticket for that owner rebinds the actor with `resumed:true` and `next_seq:last_accepted+1`; pending rewards retry before its view is presented. HP, kit, cooldowns, position, peak scaling and kill generations stay intact. Shared defeats still accrue during a running lease. Explicit `{type:"leave"}` returns `{type:"left",ok:true}`, removes immediately and closes the scope through durable retry; expiry also closes it. Running fields refuse missed-owner admission. Waiting expiry/leave frees a slot; a departed owner needs a new party scope instead of reopening its recorded scope. Process restart still requires operator recovery.

Known pre-request service backoff returns `progression_busy`; clients retry admission every250ms with the same unconsumed ticket within the fixed admission deadline. Unavailable/uncertain service returns `progression_unavailable`, not invalid_ticket. A no-ACK redeem may have consumed a ticket, so arbitrary failures cannot be assumed safely replayable. Stale/duplicate snapshots, backwards acknowledgments and older trusted progress revisions cannot rewind the client.

Leave retries are idempotent on the same connection. Its actor is removed immediately; the server allows30 seconds for final acknowledgement delivery, and the native screen retries every500ms for up to10 seconds. The client initiates socket closure after consuming `left`; server-initiated close can discard unread frames in the engine. A timeout reports connection loss rather than claiming confirmation.

## Input and timing

Protocol7 presentation metadata: each hunter also carries a strict `motion` record with combat deadline, chain step/facing, dash distance/time, Resolve, shield/invulnerability/dodge clocks, and authority dodge/impulse vectors. Creature records include boolean `aware` and `rage`. Field state names, move identity and HP/death consistency are validated before the native read model uses them. Trusted joined/progress messages include boolean `saving` alongside their view; pending-status changes are broadcast even when the confirmed revision has not advanced. A pending flag never grants XP or writes a client profile.

```json
{"type":"input","command":{"seq":1,"move":[0.5,0],"guard":false,"attack_held":false,"revive":false,"action":"skill_1","aim":[0,1]}}
```

The client wrapper supplies every displayed field. Direct command producers may omit the boolean held `revive` field, which defaults to false. Extra fields at either level are rejected. The socket selects the actor. Movement and aim are world-space X/Z vectors of length at most one (squared-length tolerance 0.000001). Both components must be finite numbers. Actions are the empty string, `attack`, `skill_1`, `skill_2`, `dodge`, or `ultimate`. Zero ultimate aim selects the assisted landing. Booleans are strict. Sequence numbers are increasing integers from 1 through 2147483647. Each actor can burst four inputs and replenishes one per authority tick. Invalid commands leave the previously accepted input intact.

The authority acknowledges accepted input on receipt with `{"type":"ack","ok":true,"seq":1,"tick":12}`. Combat rules determine whether the action can execute. Rejections carry `ok:false` and a reason string. Movement, held attack and guard last up to 15 simulation ticks (250 ms). Actions are edges consumed by the next simulation step. The authority derives displacement, facing, hit resolution and cooldowns locally. The clearing's seed and rock positions are shared with the offline greybox.

Snapshots are broadcast every third 60 Hz physics tick as `{"type":"snapshot","state":{...}}`. State contains tick, hunter array, monster, faint count and outcome. Actor entries include last accepted sequence, position, facing, health, action state and combat resources. The monster includes its state, attack, position, facing, health and per-part damage/break state. The client wrapper validates each incoming snapshot and presents only the newest accepted one per poll; acknowledgments and progress retain their individual validation. Terminal messages suppress pending presentation. All positions and directions on the wire are arrays. JSON numbers count as integers where whole values are required.

## Simulation embedding

`AuthoritySession.new(config = {})` accepts trusted local `monster` and `kit` definition dictionaries, integer `seed`, Vector2 `monster_start`, numeric `arena_radius` and a list of circular `obstacles` with Vector2 `centre` and numeric `radius`. Defaults are Bristleback, Sword and Shield, seed 7, the origin, 24 metres and the seed-7 clearing. The session exposes `sim`, `join(profile_id, weapon_id = "")`, `submit(actor_id, command)`, `step()`, `disconnect_actor(actor_id)` and `snapshot()`. Godot reserves `Object.disconnect(signal, callable)`, so the actor-removal method has an explicit name.

Transport uses Godot's poll-driven [WebSocketPeer API](https://docs.godotengine.org/en/stable/classes/class_websocketpeer.html).

## Representative combat

The server accepts stable weapon IDs on join. Clients select a weapon with the third argument of `AuthorityClient.open`. The dedicated process accepts `--species=moss_golem` or `--species=bristleback`. Trusted embedding may set `weapon_id` and `species_id` instead of supplying definition dictionaries. Unknown definitions make the session unconfigured. A trusted `roster` array fixes party scaling at creation and restricts admission to its profiles. With no supplied roster the development session scales to its largest connected party. Leaving never lowers HP or stagger thresholds.

A held revive requires 180 consecutive ticks in 1.6 m. Releasing, leaving range or taking damage resets progress. Snapshots expose weapon ID, maximum HP, downed deadline and revive start tick, monster status meters, trigger counts, status deadlines and plate regrowth deadline. Effect entries carry the owner, move, cast ID, shape radius, position, next tick and expiry. Cast IDs pair actor ID and per-actor sequence. The preview can derive move labels and aim geometry from the registry and render the shared monster attack shapes, including a four-arm cross.

Staff projectiles travel 14 m at 16 m/s with limited homing. Frost Field pulses for three seconds, Arc Bolt strikes each overlapping part, Blink sweeps 3.5 m and Starfall resolves its fixed mark after 90 ticks. Moss Golem regrowth attempts begin after ten seconds and have an interruptible two-second windup. Each plate pays its first-break reward once per hunt. Burn lasts six seconds, ticks for 12 HP per second and increases direct damage on its marked part by 15%. Each status starts at 100 buildup and subsequent thresholds grow by 40%. Solo ultimate bonus is 15% against an already stunned or toppled target. These are provisional tuning values. Shared camp returns consume one of three party faints. The local event stream emits one attributed supplemental damage entry per participating Surge cast.

Protocol v3 snapshots include `monster.telegraph`. During windup it holds the current authoritative circle, sector, lane or cross. A boulder circle keeps its original target centre, and an enraged cross carries four lane shapes. Outside windup it is empty. Shape vectors use the normal X/Z array representation. A zero-aim Starfall uses the same assisted ground mark as a tap in the local hunt.

The client checks server message envelopes and nested snapshot fields before updating observable state or emitting a message. Server text packets have a 32 KiB bound, with at most four hunters, 128 live effects and four arms in a cross. Unknown or malformed packets are dropped. Sequence and tick acknowledgments are bounded whole numbers.
