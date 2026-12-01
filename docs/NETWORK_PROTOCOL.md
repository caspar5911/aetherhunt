# Development authority protocol v1

Start the dedicated authority with `godot --headless --path game --script res://network/authority_server.gd -- 0`. It binds IPv4 loopback and prints the selected port. An optional second argument `--trace` prints each outgoing snapshot for tests. Run the two- and four-client transport proof with `python3 tools/test_network.py --godot /path/to/godot`. Results default to `build/verification/network.json`.

## Connection and ownership

Each text WebSocket message contains one JSON object. Client messages are limited to 1,024 UTF-8 bytes. The first message supplies both version strings and a development ticket.

```json
{"type":"join","version":"1","content":"bristleback-1","ticket":"loopback-test-0"}
```

The server maps tickets `loopback-test-0` through `loopback-test-4` to five distinct local test profiles. The fifth exists to test the four-member capacity. These public fixtures authenticate no real account. At most one connection can own each profile. Successful admission returns `{"type":"joined","ok":true,"actor_id":1}`. Closing a connection removes its hunter and inputs. A new connection gets a new actor and starts its sequence at one. Unjoined sockets expire after five seconds.

## Input and timing

```json
{"type":"input","command":{"seq":1,"move":[0.5,0],"guard":false,"attack_held":false,"action":"skill_1","aim":[0,1]}}
```

Every displayed field is required. Extra fields at either level are rejected. The socket selects the actor. Movement and aim are world-space X/Z vectors of length at most one (squared-length tolerance 0.000001). Both components must be finite numbers. Actions are the empty string, `attack`, `skill_1`, `skill_2`, `dodge`, or `ultimate`. Zero ultimate aim selects the assisted landing. Booleans are strict. Sequence numbers are increasing integers from 1 through 2147483647. Each actor can burst four inputs and replenishes one per authority tick. Invalid commands leave the previously accepted input intact.

The authority acknowledges accepted input on receipt with `{"type":"ack","ok":true,"seq":1,"tick":12}`. Combat rules determine whether the action can execute. Rejections carry `ok:false` and a reason string. Movement, held attack and guard last up to 15 simulation ticks (250 ms). Actions are edges consumed by the next simulation step. The authority derives displacement, facing, hit resolution and cooldowns locally. The clearing's seed and rock positions are shared with the offline greybox.

Snapshots are broadcast every third 60 Hz physics tick as `{"type":"snapshot","state":{...}}`. State contains tick, hunter array, monster, faint count and outcome. Actor entries include last accepted sequence, position, facing, health, action state and combat resources. The monster includes its state, attack, position, facing, health and per-part damage/break state. The client wrapper retains the latest state and accepted sequence and emits every decoded message. All positions and directions on the wire are arrays. JSON numbers count as integers where whole values are required.

## Simulation embedding

`AuthoritySession.new(config = {})` accepts trusted local `monster` and `kit` definition dictionaries, integer `seed`, Vector2 `monster_start`, numeric `arena_radius` and a list of circular `obstacles` with Vector2 `centre` and numeric `radius`. Defaults are Bristleback, Sword and Shield, seed 7, the origin, 24 metres and the seed-7 clearing. The session exposes `sim`, `join(profile_id)`, `submit(actor_id, command)`, `step()`, `disconnect_actor(actor_id)` and `snapshot()`. Godot reserves `Object.disconnect(signal, callable)`, so the actor-removal method has an explicit name.

Transport uses Godot's poll-driven [WebSocketPeer API](https://docs.godotengine.org/en/stable/classes/class_websocketpeer.html).
