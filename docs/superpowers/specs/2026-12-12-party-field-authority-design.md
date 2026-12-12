# Party field authority

Part of the active owner goal: continue development until Aetherhunt surpasses similar-concept games. The previous goal turn made verified progress by shipping the local RPG field; it did not establish comparative superiority or complete party play. Keep that full goal active.

The approved direction includes Android-first1–4-player party exploration with server-owned combat/rewards. Extend the existing authority to the actual six-creature FieldSim, preserving the verified solo and boss loops. This is the first part of the party bridge, not an alternative success criterion for the larger goal.

## First component

Trusted server configuration chooses `mode=field`, `party_size=1..4`, and Emerald Forest. Fields wait without advancing combat until the configured number of players is admitted, then lock new membership. This assembly gate is a development component; explicit ready/loadout UI and reconnect reservation follow next. Existing boss behavior stays available. No public field-reward, damage, position or XP command is added.

Every hunter assists toward its own nearest living creature, rather than sharing player1's target. Empty populations and removal of actor1 are safe; future field respawns retain peak party scaling. Movement, Blink and leap landing use all live creature bodies and shared scenery. Each admitted owner receives a canonical saved field scope and shared party defeat receipts; field close/recovery retains the established guarantees.

Protocol6 identifies the expanded schema. Field snapshots strictly include six stable spawn/generation/respawn records with validated monster states, world, phase, combat tick and per-hunter target IDs. Keep the existing32KiB bound and a field cap of32 effects. Unknown/duplicate/spoofed spawn IDs, mismatched species, malformed clocks/targets and unbounded arrays refuse validation. Old clients are refused before admission. Default boss snapshots retain their existing structure within matched builds.

Two/four independent clients must agree on canonical field snapshots after an actual ordinary defeat; pure authority tests must additionally prove trusted per-owner receipts, collision/forged-input rejection, late-join refusal before opening a profile, actor1 removal and stable respawn scaling. No latency acceptance is inferred from localhost. The measured WebSocket failure and isolated ENet/DTLS prototype remain unchanged evidence; current protected-transport integration/impairment, ready UI, reconnect and rendered party clients still have to be delivered.
