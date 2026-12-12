# Party field authority — 2026-12-12

The dedicated authority now runs the ordinary-monster field used by the RPG adventure. This is a server component of RPG-04; it does not supply a playable online party screen or complete the owner's wider quality goal.

## Result

- Private authority configuration selects field mode and1–4 expected members. Combat waits for assembly; admission locks before a late owner can open a saved field scope. This is an assembly gate, not the planned ready/loadout lobby.
- Six server-owned creatures retain stable spawn/generation identities and peak party difficulty across deaths, respawns and departures. Each hunter assists attacks against its own nearby living creature; actor1 removal does not break the field.
- Movement, Blink and leap landing consider every live creature. Joint body-union depenetration handles creatures converging in flight, with scenery-swept corrections and legal grounded fallback.
- Matched protocol6 builds exchange bounded field snapshots: six creatures, per-actor targets, assembly/combat clocks, at most32 effects and32KiB. Inputs still contain intent only; clients cannot submit position, HP, XP or rewards.
- Existing trusted progression observes each real shared defeat for each admitted owner. The actual SQLite proof covers two separate owners,20XP each, no boss wins, late-owner refusal and closed scopes after departure. Four independent network clients also agree after an actual defeat; that probe alone does not prove four durable owner profiles.

## Verification and review

Implementation commits: `0f9896a` (authority/schema), `f300245` (process/progression proof), `2e16eea` (review fixes). Base: `cdd7e6c` on `codex/rpg-field-adventure`.

The old authority entry was used as a negative control: it fails the new field agreement/defeat predicate. Current2/4-client proofs walk from camp and attack through actual client inputs, require matching canonical snapshots over three ticks after a defeat, reject mismatched/fifth clients, and remove actor1 safely. Boss process fixtures retain reconnect coverage; field reconnect is explicitly false/pending. Localhost acknowledgments are not transport impairment acceptance.

The first complete project check passed121 unit tests,90 art tests, all scenes/gameplay/UI suites, clearing/forest/Alpha bot checks, saved rewards, boss+field2/4-client proofs, six SQLite service tests and progression retry/restart/recovery integration.

A fresh whole-branch review found two Important defects. Both were reproduced by RED tests: a real four-member Bulwark Slam landed inside two converging live creatures; a malformed field snapshot accepted an expired respawn deadline. The single correction pass clears the body union without crossing scenery and requires `respawn_at >= combat_tick` for dead creatures. Equality remains valid until the next simulation step. Corrected complete `tools/check.sh` on source `2e16eea` passed122 unit tests,90 art tests, all scenes/gameplay/UI suites, clearing/forest/Alpha bots, saved rewards, boss+field2/4-client proofs and trusted progression/service-restart/recovery integration. No Android export was needed for this server component.

Deferred minor: the inherited monster validator accepts arbitrary bounded state strings. Field enum hardening remains RPG-06, outside the Important-fix pass; this does not add a client-authored authority-state path.

## Remaining acceptance

Rendered party controls, readiness/loadout, prediction/interpolation, reconnect reservation and current protected-transport impairment acceptance remain RPG-04 work. A bounded dungeon/objective/boss/town loop follows in RPG-05. No production service, public port or main merge was made. The playable Android release remains [v0.36.0-rpg1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.36.0-rpg1); an unchanged solo APK is not presented as a party milestone.

Review declined to judge those subsequent components, physical-device behavior and comparative superiority. Coordinator rulings: keep each open. Cost: no new playable co-op release, no native frame-time/heat/touch claim, and no claim that this game already surpasses its peers. The owner goal remains active and needs a complete playable loop plus device/player/comparison evidence, as recorded in `QUALITY_TARGET.md`.
