# ADR 0006 — Shared progression rules and bounded development storage

Accepted for mechanics-foundation development, 2026-12-02. Production identity/hosting remain unconfigured.

The playable solo milestone needs a hunt → rewards → craft/equip → next hunt loop without requiring a
Python process on Android. The dedicated Godot authority also needs transactionally committed progress.
We use one pure GDScript reducer, immutable content definitions and fresh derived combat kits, with two
separate storage adapters. Development JSON profiles never upload or merge into an online owner.

The local profile is schema 2, with a retained v1 migration, temp file/backup/rename recovery, explicit errors
and explicit backup recovery. Newer profiles refuse downgrade. These Godot writes do not fsync and do not
claim power-loss durability. No existing shipped profile is reset: this is the first persistent solo profile.

The trusted development service uses Python standard-library SQLite. Profile CAS and a globally unique
operation ledger commit together with FULL synchronous mode before success is returned. The operation
binding is owner/type/domain payload; derived profiles and expected revision are not part of retry identity.
The authority computes rewards and loadouts; Python holds primitive blobs. A service credential exists only
in headless process environment. Tickets are scoped, hashed, expiring, single-use transactional fixtures;
there is no production account provider or client grant API. All listeners bind loopback.

We considered Nakama using its [storage documentation](https://heroiclabs.com/docs/nakama/concepts/storage/)
(consulted 2026-12-02). Its permission controls, object versions and server runtime are a plausible route to
account-backed storage. It would add a server/runtime/database integration and require an adapter around
the same Godot-authoritative reducer. We have **not installed or benchmarked Nakama**, run a production trial,
or established either option’s production cost or operational capacity. This choice is a bounded first-party
development implementation, not evidence that Nakama is unsuitable. The narrow adapter contract preserves
the ability to replace SQLite with a Nakama-backed service later without rewriting gameplay formulas.

The [SQLite synchronous documentation](https://www.sqlite.org/pragma.html#pragma_synchronous) explains
FULL synchronization; durability still depends on the OS/filesystem/device honoring synchronization. Tests
kill actual store subprocesses immediately before commit and after commit before acknowledgment, then restart
and retry. They test process interruption, not physical power removal or disk hardware behavior.

Known limits: trusted IO is synchronous, bounded at 100 ms per attempted request, with shared two-second
backoff after transport failure. Loopback IO can still hitch a simulation tick; this milestone does not meet
final network/performance acceptance. Async queuing and reconnect restoration belong to the subsequent co-op
integration. Unacknowledged hunt events remain in ordered in-memory queues while the authority lives; killing
the authority before the event reaches SQLite can lose that uncommitted event. Committed retries survive
restart. The store is single-host development infrastructure, with no multi-region guarantees or public API.

Review fix: disconnect now retains failed progression writes independently of combat membership until they
commit. Restarted authorities refuse a persisted active scope rather than overwriting it. The bounded trusted
operator recovery command in the progression contract closes an interrupted scope only after the operator
confirms its authority has stopped; it preserves committed parts and existing terminal results. This explicit
development operation does not establish production ownership leases or implement combat reconnect restoration.

Content pacing is deliberately small: guaranteed first helm/weapon craft, rare pity at five victories,
one essence slot, two species’ weapons/upgrades/three armour slots, hunter rank 2 after first victory and a
three-win weapon-mastery sidegrade. Town services, account linking and the open map are separate tasks.
