# Progression boundary v1

Development only. Production identity, transport deployment and account linking are unconfigured.
The solo APK uses `user://development-profile.json` (schema 2), never this service and never uploads it.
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
Game WebSocket protocol is now `4`, content `combat-2+progression-1`. Join/input requests are unchanged;
a non-fixture server requires the above ticket redemption. Online joined replies add `progress:view`.
Subsequent owner-only replies are exactly `{type:"progress",view}` after a committed revision changes.
Views contain exactly `schema,owner,revision,inventory,items,equipped,essences,essence,mastery,book,wins,rank,last_rewards,variant`;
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

Local JSON writes use temp + backup + rename and check errors. They are restart recovery, **not fsync/power-loss
durability**. Corruption with valid backup is reported and requires explicit recovery, newer schema never falls back.
SQLite schema v1 -> v2 keeps the ledger and adds fixture tickets; it creates a SQLite backup before migration.
Unknown/newer/corrupt databases and migration failure refuse service; no silent reset or backup rollback.

Trusted calls have a 100 ms deadline and a shared two-second transport-failure backoff. Requests are synchronous
and can hitch the fixed tick. Failed writes/transport never advance the in-memory acknowledged profile; the hunt
adapter keeps the ordered domain operations for retry while the authority lives. The outage integration starts
the authority with the service absent, then starts a separate service and checks one committed operation.
