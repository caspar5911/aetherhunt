# Progression boundary v1

Development only. Production identity, transport deployment and account linking are unconfigured.
The solo APK uses `user://development-profile.json` (schema4, migrated from schemas1–3), never this service and never uploads it.
One pure `ProgressionRules` reducer runs on the solo development authority and dedicated Godot authority.
Python stores validated primitive blobs; it does not calculate rewards or combat stats.

The trusted service binds only `127.0.0.1`, one JSON request per TCP connection, max 1 MiB,
newline terminated. Every request is exactly `{token, method, args}`. `token` comes only from
`AETHERHUNT_AUTHORITY_TOKEN` in the headless authority/service environment. Missing credentials refuse startup.
The token is a trusted authority credential, never sent to game clients, stored in profiles or baked into APKs.

Methods and exact args:

- `profile`: `{owner}` -> `{ok:true, profile:null|object}`.
- `commit`: `{owner, op, type, payload, expected, profile, receipt}` -> `{ok:true, receipt:object}`.
  Authority alone derives `profile` and `receipt` with the reducer. `expected` is the previous revision.
  Store binds globally unique `op` to owner/type/canonical domain payload independently of CAS/derived output.
  Exact retries return the original receipt even after the profile has advanced. Changed owner/type/payload
  conflicts. New commits validate owner/schema/revision and use one SQLite `BEGIN IMMEDIATE` transaction
  for profile plus ledger, `journal_mode=DELETE`, `synchronous=FULL`, commit before reply. Failures never ack success.
- `redeem`: `{ticket, scope}` -> `{ok:true, owner:string}`. Ticket hashes, owner, exact scope and expiry
  are stored transactionally; redemption consumes once, including across restarts. Tickets are minted only by
  explicit local fixture tooling (`Store.issue_ticket`), not a client HTTP/grant API. Scope is the dedicated
  hunt instance ID. Clients present opaque tickets, never a claimed owner.

Failure reply: `{ok:false, reason:string}` (no traceback or credentials). Unknown fields/methods rejected.
Game WebSocket protocol is now `7`, content `combat-2+progression-4-field+gear-1` (progression-2: the begin operation carries
an optional `tier`, "" = standard; progression-3: weapon recipe levels `_3`/`_4` and reinforced armor `<slot>_2`,
paid partly in `<species>_rare`; operations unchanged, older saves stay valid). Join/input requests are unchanged;
a non-fixture server requires the above ticket redemption. Online joined replies add `progress:view,saving:boolean`.
Subsequent owner-only replies are exactly `{type:"progress",view,saving:boolean}` after a committed revision or pending-save status changes.
Views contain exactly `schema,owner,revision,inventory,items,equipped,essences,essence,mastery,book,wins,rank,last_rewards,variant,adventure`;
`ProgressionRules.valid_view` validates primitive types, ownership, content references and nonnegative counters
on the receiving client. Hunts and the private operation ledger are never sent to a game client.
Combat-only fixture joined replies omit progress. Both endpoints still reject unexpected request fields.
`--fixtures` explicitly selects ephemeral local combat fixtures, which have no persistent economy.
An identity fixture is not a production authentication system.

Reducer operations (all strings are stable IDs; ticks/roll are bounded integers):
`begin {hunt,monster,species,weapon}`, `part {hunt,monster,part}`, `gather {hunt,node}`,
`finish {hunt,result,ticks,roll}`, `carve {hunt,monster}`, `craft {recipe,source}`,
`equip {slot,item}`, `essence {id}`, `variant {id,weapon}`.
The dedicated adapter consumes real `part_broken(first_break)`/`hunt_over` events. All party owners
receive individually idempotent receipts. Gather/carve commands must be authority proximity verified;
no public progression mutation commands are added in this milestone. Local UI carve is explicitly development-owned.

Schema4 adds `adventure:{xp,jobs}`: bounded cumulative XP and per-kit preparation specializations. Trusted loads migrate older profiles without granting retrospective XP. Internal field scopes use `begin` with `tier:"field"` and no trial; their ordinary defeats use `field_kill {hunt,spawn,generation,species}`. Spawn IDs bind species, generations advance sequentially, and operation identity is exactly `owner:hunt:kill:spawn:generation`. A committed defeat gives one common material and20XP, without boss/rank/pity/essence/quest changes. Defeat receipts precede a same-tick terminal close. Field `finish` closes as failed without boss statistics; part/gather/carve are refused. Internal `specialize {weapon,id}` is preparation-only and requires level2. None of these are public client grant endpoints. Lost-field-ACK integration confirms committed20XP before the dropped reply and exact ordered retry; interrupted field scopes use the existing explicit recovery tool.

Local JSON writes use temp + backup + rename and check errors. They are restart recovery, **not fsync/power-loss
durability**. Corruption with valid backup is reported and requires explicit recovery, newer schema never falls back.
SQLite schema v1 -> v2 keeps the ledger and adds fixture tickets; it creates a SQLite backup before migration.
Unknown/newer/corrupt databases and migration failure refuse service; no silent reset or backup rollback.

Trusted calls have a 100 ms deadline and a shared two-second transport-failure backoff. Requests are synchronous
and can hitch the fixed tick. Failed writes/transport never advance the in-memory acknowledged profile; the hunt
adapter keeps the ordered domain operations for retry while the authority lives. The outage integration starts
the authority with the service absent, then starts a separate service and checks one committed operation.

## Interrupted development hunts

A hunt has exactly one immutable terminal operation. Navigation first retries existing events before deciding
whether abandonment is needed; it cannot replace a pending victory with a failure or change terminal ticks.
Boss disconnect removes the combat actor, but retains its progression adapter in the session until pending writes
commit. Fields reserve the vulnerable admitted actor/scope for30 seconds after involuntary transport loss; a fresh same-owner ticket can rebind without begin/reset. Explicit Leave or expiry removes it and closes through ordered durable retry. An unfinished removed hunt closes as failed after prior writes; a pending victory keeps its victory payload. Joins after the simulation is terminal reject before any profile begin is committed. See `docs/NETWORK_PROTOCOL.md` for readiness and reservation clocks.

If the authority process dies before it closes the hunt, the persisted `active` scope blocks admission to a
different scope. There is no automatic overwrite or claim that the previous authority is known dead. For this
bounded development milestone, the trusted operator must stop the old authority and explicitly close its
interrupted scope before starting/admitting that owner on a new authority. With the same environment-only
service credentials, run from the repository:

```
godot --headless --path game -s res://network/recover_interrupted_hunt.gd -- OWNER EXPECTED_OLD_SCOPE --confirm-authority-stopped
```

The tool refuses missing confirmation, a mismatched active scope, unknown owner/scope or unavailable service.
It uses the shared reducer and CAS transaction, closes only that active hunt as failed (canonical interruption
tick 1, no victory claim), and keeps committed parts/materials. Repeat the exact command after no acknowledgment.
An already-closed result is preserved, including a committed victory; repeated recovery grants nothing.
`--confirm-authority-stopped` is an explicit trusted operator assertion, not a production lease or proof of
process ownership. Running it against a live authority is unsupported. Client-triggered process recovery remains unimplemented; field combat reservations survive transport loss only while that authority lives. Uncommitted memory-only events can still be lost if the authority dies.
