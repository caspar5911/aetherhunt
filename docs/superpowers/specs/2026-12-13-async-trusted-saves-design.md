# Asynchronous trusted saves (RPG-10)

Date: 2026-12-13. Branch: `codex/protected-party-transport`.

## Problem

The dedicated authority talks to the trusted progression service on its main thread. Each request blocks the tick
until the reply or a deadline: 100 ms for combat commits, 750 ms for join-time requests (ticket redemption, profile
load, the hunt's begin commit). While it waits, every member's combat stops.

Baseline (2026-12-13, `tools/test_party_session.py`, 2 members, WebSocket, server `SLOW_TICK` log):

| Store | Result | Late ticks (> 50 ms) | Worst |
|---|---|---|---|
| normal (3 runs: 2 shown) | pass | 2 per run (the fixture's deliberately dropped reply) | 110 ms |
| 30% of replies +150 ms (`AETHERHUNT_TEST_SLOW_STORE=0.3:150`, 3 runs) | fail (the lost-reward check drops a different save) | 3 per run | 170 ms |

A same-actor rejoin or a hunt-mode join against a slow store can block for up to 3 × 750 ms.

## Design

1. **`AsyncTrustedStore`** (`game/network/async_trusted_store.gd`, authority only). It has one worker thread that
   owns a synchronous `TrustedProgressionStore` and serves requests one at a time, in order. Its deadline is 1500 ms (a lost reply then costs 1.5 s plus the 2 s backoff),
   because a long wait no longer stalls the tick. The main thread never waits. Its `request(method, args, holder="")`:
   - returns the completed result, if one is waiting for exactly this `(holder, method, args)`, and forgets it;
   - otherwise returns `trusted_service_pending`, queuing the request unless it is already queued or running.

   A result nobody claims is dropped after 30 s. `load_owner` and `transact` keep the existing store interface, so
   `AuthoritySession` and `HuntProgression` take either store.
2. **Exact retry.** Callers already retry the identical request: the head of `HuntProgression.pending`, with the
   profile unchanged until it succeeds. So the key they build is identical, and the retry picks up the worker's
   result. Nothing is sent twice unless the service gave no reply. Commits stay idempotent by operation id, as before.
3. **Combat commits.** `HuntProgression.retry()` stops at a pending head and records it in `error`, as before. Each
   tick, `AuthoritySession.step()` retries every member, and every retired adapter, whose queue is non-empty, so a
   save lands on the first tick after its reply. The snapshot's saving flag already covers the wait.
4. **Joins.**
   - The server redeems a ticket asynchronously, with the peer as `holder`. While it is pending, it answers
     `progression_busy`; the client already retries a join on that answer. The owner is kept on the peer, so a
     single-use ticket is never redeemed twice. A different peer holding the same ticket gets nothing.
   - `AuthoritySession.join` answers `progression_busy` while the profile load or the begin commit is pending. A
     begin in flight keeps its adapter in `joining[profile_id]`, and the next join for that profile continues with
     it instead of loading again.
   - A joiner that does not return within 600 ticks has its adapter moved to `retired_progression`. The existing
     drain then closes the scope exactly as it does after a failed begin.
5. **Unchanged:**
   - the synchronous store, which tools, recovery and tests use;
   - the order of saves per member;
   - lost-ACK recovery;
   - the reasons a client sees, apart from more `progression_busy` answers.

## Tests

- **Units:**
  - `AsyncTrustedStore` over a fake synchronous store with injected delay: pending then result, the same key, a
    separate holder, expiry, and order;
  - session joins with a pending profile and a pending begin (busy, then admitted, with the store called once each);
  - an abandoned joiner retired after 600 ticks;
  - combat commits settling within a tick of their reply.
- **Real process:**
  - `test_progression.py`, `test_party_session.py`, `test_party_liveness.py` and the trusted native party runs pass
    unchanged with `AETHERHUNT_TEST_SLOW_STORE=0.3:150`;
  - the server logs no `SLOW_TICK` above 50 ms during them, apart from start-up;
  - the party barrow settles a won visit through the real store (spec 2026-12-13-party-barrow, Tests item 3).
- `tools/check.sh` runs one trusted suite with the slow store, so this stays proven.
