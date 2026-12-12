# Development authority protocol v6

Current content compatibility: `combat-2+progression-4-field+gear-1`. It incorporates the progression content version so incompatible profile/view schemas are refused before actor or active-scope admission. Protocol6 adds the party-field snapshot below; matched client/server builds are required. No client XP/defeat/preparation mutation packet is accepted.

## Party-field component

The loopback development server accepts `--field --party-size=1..4`. Field combat waits for that many admitted profiles, then locks new membership. This is a development assembly gate, not the final ready/loadout lobby. Reconnect reservation and rendered party clients remain pending. The boss fixtures below retain their existing behavior.

A field snapshot contains the existing base fields plus exactly `mode:"field",phase,world_id:"emerald_forest",combat_tick,creatures,targets`. Phase is waiting/active/ended; tick is the authority clock, combat_tick is the shared simulation clock which stays0 while waiting. Six creature records contain `spawn,generation,respawn_at,monster`; respawn_at is a combat-clock deadline, or-1 while alive. Species must match the fixed spawn catalogue. `targets` maps each actor ID string to its own nearest living spawn ID, or0 if none live. Unknown/duplicate/spoofed identities, invalid clocks, excess effects or a serialized message over32KiB are refused. Inputs remain bounded intents; movement/Blink/leap landing resolve against all living bodies and scenery on the server. Each admitted owner observes the same canonical defeat through its separate trusted progression adapter.

`python3 tools/test_network.py --godot /path/to/godot --field-only` runs two and four real clients that walk out of camp and attack until a creature is defeated, then compares three canonical snapshots on every peer. Actor1 removal and old-client/fifth-client rejection are covered. Default network checks run both boss and field cases. Field reconnect is explicitly reported false/pending; localhost acknowledgments do not establish impaired-network acceptance.

Start the combat-only fixture authority with `godot --headless --path game --script res://network/authority_server.gd -- 0 --fixtures`. It binds IPv4 loopback and prints the selected port. `--trace` prints each outgoing snapshot for tests. Without `--fixtures`, startup requires the trusted progression service environment and a hunt scope described in [the progression contract](../services/progression/CONTRACT.md). Run the two- and four-client transport proof with `python3 tools/test_network.py --godot /path/to/godot`. Results default to `build/verification/network.json`.

## Connection and ownership

Each text WebSocket message contains one JSON object. Client messages are limited to 1,024 UTF-8 bytes. The first message supplies both version strings and a development ticket.

```json
{"type":"join","version":"6","content":"combat-2+progression-4-field+gear-1","weapon_id":"sword_and_shield","ticket":"loopback-test-0"}
```

Only with explicit `--fixtures`, the server maps tickets `loopback-test-0` through `loopback-test-4` to five distinct ephemeral test profiles. Each successful admission consumes its ticket; `loopback-test-0-reconnect` is a separate reconnect fixture. The fifth profile tests four-member capacity. These public fixtures authenticate no real account and have no persistent economy. Otherwise the authority redeems hashed, single-use, scope-bound expiring tickets through the authenticated loopback trusted service. A client cannot claim an owner. At most one connection can own each profile. Successful fixture admission returns `{"type":"joined","ok":true,"actor_id":1}`. Online admission additionally includes `progress:view`; later committed changes emit `{type:"progress",view}` only to that owner. Both are strictly validated by the client. The view schema is in the progression contract. Closing a connection removes its hunter and inputs. A new connection gets a new actor and starts its sequence at one; reserved hunt restoration is a later task. Unjoined sockets expire after five seconds.

## Input and timing

```json
{"type":"input","command":{"seq":1,"move":[0.5,0],"guard":false,"attack_held":false,"revive":false,"action":"skill_1","aim":[0,1]}}
```

The client wrapper supplies every displayed field. Direct command producers may omit the boolean held `revive` field, which defaults to false. Extra fields at either level are rejected. The socket selects the actor. Movement and aim are world-space X/Z vectors of length at most one (squared-length tolerance 0.000001). Both components must be finite numbers. Actions are the empty string, `attack`, `skill_1`, `skill_2`, `dodge`, or `ultimate`. Zero ultimate aim selects the assisted landing. Booleans are strict. Sequence numbers are increasing integers from 1 through 2147483647. Each actor can burst four inputs and replenishes one per authority tick. Invalid commands leave the previously accepted input intact.

The authority acknowledges accepted input on receipt with `{"type":"ack","ok":true,"seq":1,"tick":12}`. Combat rules determine whether the action can execute. Rejections carry `ok:false` and a reason string. Movement, held attack and guard last up to 15 simulation ticks (250 ms). Actions are edges consumed by the next simulation step. The authority derives displacement, facing, hit resolution and cooldowns locally. The clearing's seed and rock positions are shared with the offline greybox.

Snapshots are broadcast every third 60 Hz physics tick as `{"type":"snapshot","state":{...}}`. State contains tick, hunter array, monster, faint count and outcome. Actor entries include last accepted sequence, position, facing, health, action state and combat resources. The monster includes its state, attack, position, facing, health and per-part damage/break state. The client wrapper retains the latest state and accepted sequence and emits every decoded message. All positions and directions on the wire are arrays. JSON numbers count as integers where whole values are required.

## Simulation embedding

`AuthoritySession.new(config = {})` accepts trusted local `monster` and `kit` definition dictionaries, integer `seed`, Vector2 `monster_start`, numeric `arena_radius` and a list of circular `obstacles` with Vector2 `centre` and numeric `radius`. Defaults are Bristleback, Sword and Shield, seed 7, the origin, 24 metres and the seed-7 clearing. The session exposes `sim`, `join(profile_id, weapon_id = "")`, `submit(actor_id, command)`, `step()`, `disconnect_actor(actor_id)` and `snapshot()`. Godot reserves `Object.disconnect(signal, callable)`, so the actor-removal method has an explicit name.

Transport uses Godot's poll-driven [WebSocketPeer API](https://docs.godotengine.org/en/stable/classes/class_websocketpeer.html).

## Representative combat

The server accepts stable weapon IDs on join. Clients select a weapon with the third argument of `AuthorityClient.open`. The dedicated process accepts `--species=moss_golem` or `--species=bristleback`. Trusted embedding may set `weapon_id` and `species_id` instead of supplying definition dictionaries. Unknown definitions make the session unconfigured. A trusted `roster` array fixes party scaling at creation and restricts admission to its profiles. With no supplied roster the development session scales to its largest connected party. Leaving never lowers HP or stagger thresholds.

A held revive requires 180 consecutive ticks in 1.6 m. Releasing, leaving range or taking damage resets progress. Snapshots expose weapon ID, maximum HP, downed deadline and revive start tick, monster status meters, trigger counts, status deadlines and plate regrowth deadline. Effect entries carry the owner, move, cast ID, shape radius, position, next tick and expiry. Cast IDs pair actor ID and per-actor sequence. The preview can derive move labels and aim geometry from the registry and render the shared monster attack shapes, including a four-arm cross.

Staff projectiles travel 14 m at 16 m/s with limited homing. Frost Field pulses for three seconds, Arc Bolt strikes each overlapping part, Blink sweeps 3.5 m and Starfall resolves its fixed mark after 90 ticks. Moss Golem regrowth attempts begin after ten seconds and have an interruptible two-second windup. Each plate pays its first-break reward once per hunt. Burn lasts six seconds, ticks for 12 HP per second and increases direct damage on its marked part by 15%. Each status starts at 100 buildup and subsequent thresholds grow by 40%. Solo ultimate bonus is 15% against an already stunned or toppled target. These are provisional tuning values. Shared camp returns consume one of three party faints. The local event stream emits one attributed supplemental damage entry per participating Surge cast.

Protocol v3 snapshots include `monster.telegraph`. During windup it holds the current authoritative circle, sector, lane or cross. A boulder circle keeps its original target centre, and an enraged cross carries four lane shapes. Outside windup it is empty. Shape vectors use the normal X/Z array representation. A zero-aim Starfall uses the same assisted ground mark as a tap in the local hunt.

The client checks server message envelopes and nested snapshot fields before updating observable state or emitting a message. Server text packets have a 32 KiB bound, with at most four hunters, 128 live effects and four arms in a cross. Unknown or malformed packets are dropped. Sequence and tick acknowledgments are bounded whole numbers.
