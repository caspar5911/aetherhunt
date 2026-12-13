# ADR0031 — Integrate protected UDP with real party semantics

Engineering decision under existing owner-approved mechanics/online-co-op direction,2026-12-13. MASTER_PLAN already requires trying protected UDP when the measured native WSS path misses its100ms/2% loss target. Source32ac6ee confirmed p95241–268ms with all4929 inputs acknowledged; an earlier ENet/DTLS prototype did not exercise current native parties or action outcomes.

Use verified low-level ENet/DTLS with independent control, input and replaceable-snapshot channels. Preserve every current command's sequence, original aim and action with a bounded ordered input journal and20ms application retries; do not let newer movement supersede a lost skill or replay an already consumed input. Reuse authoritative combat/identity/progression and preserve the existing WebSocket development path. Native `dtls://` invitations explicitly select protected UDP; there is no insecure fallback.

Acceptance is actual native combat/action outcomes under the original impairment budget, plus identity, bounded loss/rejoin, durable rewards and checked Android delivery. Exact scope and limits are in `../superpowers/specs/2026-12-13-protected-party-transport-design.md`. No public host, paid dependency, main merge or phone/comparative acceptance follows from this implementation decision. Full RPG and device/player goals remain required.

## Outcome (2026-12-13, Claude takeover; released in 0.38.0-rpg3)

Accepted for the development preview. Real native DTLS clients met the original budget: at 100 ms RTT / 2% loss, four clients over 60 s each applied every action exactly once with its original aim, action p95 78–101 ms with no stall over 250 ms (WSS: 241–268 ms). At 200 ms RTT every action is still exact and exactly once, but receipt stalls exceed the criterion; that is the link's own round trip and is recorded, not claimed.

Decisions made while integrating:
- The client services its verified link from an IO worker thread so a renderer stall cannot expire inputs or liveness. The DTLS handshake stays on the main thread (it fails from a worker in pinned 4.7.2), and the worker holds the client until the link closes.
- The server's per-peer packet budget is time-based (256 packets plus 400/s, windows opened at the previous poll), not per poll. The per-poll limit retired live members whenever the authority's poll was delayed (found in CI as `TLS handshake error -30464`). Client resends are bounded to 4 per 20 ms round, least recently sent first. The 400-packet flood probe is still retired.
- Acceptance counts authored outcomes, not just receipts. The measurement exposed silent skill drops (now buffered with aim, or refused with a reason) and silent camp filtering (now refused with `camp`).

Still out of scope: public hosting, accounts, the party dungeon, phone and comparative acceptance, and refusal feedback for party clients (they derive events from snapshots).

