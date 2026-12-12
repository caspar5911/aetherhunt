# Playable party session

Owner authorization: mechanics first,1–4-player online parties, Ragnarok-inspired field/progression/dungeon direction and autonomous checked milestone releases. This is RPG-04 work toward the full active quality goal; completion of this slice does not prove comparative superiority or finish dungeons/device/player acceptance.

## Player outcome

A player opens a Party screen, chooses a kit and joins with a short-lived invite. The screen clearly shows connection state and the admitted party. Every member explicitly readies before the server begins the field. In the field, the player moves/aims/attacks using the existing MOBA controls, sees all party hunters and six live creatures, and sees trusted XP/material progress. On a temporary loss, inputs neutralize and the player can rejoin the same actor using a fresh trusted invite, preserving HP/cooldowns and saved progress. Leaving intentionally closes the scope and returns to town. Local adventure saves are never mutated by the online view.

## Authority and lifecycle

- Field combat starts only at the configured party size with every connected member ready. Readiness is a bounded boolean intent, idempotent and accepted only before start; clients cannot set phase or authority state. Before start, a departure can free its slot. Running fields keep membership locked.
- Explicit leave immediately removes the actor and closes its saved scope through existing durable retry. Involuntary transport loss retains the same actor/progression adapter for30 seconds (1800 authority ticks), clears all held/queued input and marks it disconnected. The actor remains vulnerable; admitted team rewards continue during this short lease. No free heal/invulnerability/reward duplication is introduced.
- A fresh, scoped, single-use trusted ticket for the same owner can rebind an unexpired disconnected actor. Duplicate live connections fail. Rebind does not call profile begin/load/reset, preserves sequence, and returns the next input sequence. Expiry closes scope; a late admission cannot open a field whose generations it missed. A process restart still needs existing trusted operator recovery; memory reservations are not persisted sessions.
- Lease clocks use authority ticks, distinct from combat ticks. Expiry/terminal/store-outage ordering remains deterministic and grants already observed before scope closure. Socket closure is not the same operation as explicit leave.

## Wire and presentation

- Matched protocol version7 adds ready/leave intents, member readiness/connection/deadline metadata and joined sequence/resume metadata. Strict server/client validation changes together. Boss behavior remains compatible within the matched version unless deliberately tested otherwise.
- Accepted snapshots/acks/progress cannot roll back within a connection; reopening invalidates the old connection state and seeds commands from the joined sequence. Reordered/stale frames cannot rewind presentation or repeat a command.
- Native presentation reuses original forest/hunter/creature/HUD/touch/camera assets with a read-only snapshot model. It never steps authoritative combat, opens a local hunt scope, grants reward or imports a remote profile over a local save. Local movement may predict bounded intent and reconcile by ack; remote hunters/creatures interpolate. All respawn generations replace the right presentation identity. Readiness, timeouts, terminal state and reconnect errors are visible.
- Invite entry does not persist or log tickets. Remote connections require protected transport; loopback development may use plain ws. No production host, public port or paid service is part of this authorization. A player-facing online milestone requires the actual transport acceptance gate or an explicit truthful development-preview limit, never a claim inferred from localhost.

## Evidence

Pure/session regressions cover ready gating, neutralized loss, authenticated same-actor rebind, duplicate connection, expiry/leave, preserved HP/cooldowns/sequence/peak difficulty and malformed metadata. Real2/4-process fixtures cover readiness, a defeat, connection loss/rejoin and explicit removal separately. Actual trusted SQLite owners prove rewards during a lease and retries settle once without a generation gap. Rendered party clients show real shared states and usable standard/wide/cutout layouts; offline/error states stay actionable. Check current impaired transport with field payloads; do not reuse older ENet/DTLS results as current acceptance. Complete project gate, fresh whole-branch review, signed Android export and independent release-download verification apply before publishing a playable milestone. Native phones, iPhone signing (no Mac), dungeons and comparative player evidence remain separate unfinished requirements.
