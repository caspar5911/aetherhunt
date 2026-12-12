# Playable Party Session Implementation Plan

**Goal:** Connect real authoritative party field combat to a native playable session with readiness/reconnect and trusted progress.
**Architecture:** Server-owned lifecycle plus bounded protocol7; read-only client state/presentation; existing local adventure remains separate. Reuse assets and controls, not local reward execution.
**Tech Stack:** Godot4.7.2/GDScript, trusted SQLite service, measured protected transport and pinned Android export.
**Spec:** `docs/superpowers/specs/2026-12-12-playable-party-session-design.md`

## Global Constraints

- Preserve full owner goal; this slice is progress toward the complete RPG/party/dungeon/device/player outcome.
-1–4 players, six field creatures,32 effects/32KiB, server-owned inputs/combat/rewards and exact retry. No client profile overwrite.
- No paid dependencies, public hosting/ports, main merge, unrelated worktree cleanup or unsupported device/latency claims. Checked releases remain authorized.
- Explicit leave differs from transport loss.30-second lease leaves the retained actor vulnerable and retains admitted-owner reward scope.

## Review Focus

- Readiness/lease/terminal/expiry clocks and progression ordering; a rejoin must not reopen or skip an owner scope.
- Duplicate/superseded sockets cannot control the same actor or rewind ack/snapshot/progress state.
- Scene setup/teardown and reconnect never create local rewards, reset health, retain stale input or run combat twice.
- Prediction/correction and all-generation presentation stay bounded, collision-aware and consistent with server inputs.
- Real-process assertions prove loss/reservation/rejoin/removal separately, including real durable rewards; render and transport gates match their claims.

### Task 1: Authority lifecycle and protocol

**Files:** authority session/server/client/protocol; party lifecycle unit tests; relevant field fixtures; real network and trusted progression fixtures; network documentation.
**Interfaces:** `set_ready(actor_id,value)`, `suspend_actor(actor_id)`, existing explicit `disconnect_actor`, same-owner `join` rebind; protocol7 member metadata and joined next sequence/resumed state. Field peers call ready after admission and use authoritative next sequence. Existing boss reconnect remains independently tested.

- [ ] Add RED tests for readiness, vulnerable30s reservation, stale input clearing, preserved actor/sequence/HP/cooldowns, expiry/leave and strict metadata.
- [ ] Implement server/client validation and lifecycle; migrate field fixtures to explicit readiness. Require monotonic client state.
- [ ] Prove real2/4-client defeat, temporary loss/rejoin and explicit departure; prove real trusted owners keep shared rewards once across lease/retry.
- [ ] Commit and run units plus complete network/progression integration for task-done. Expected:0 failures, honest lifecycle coverage labels.

### Task 2: Native party screen and field presentation

**Files:** new party invite/session screen, snapshot read model/controller/scene, minimal town/launcher entry, input and hunter presentation hooks, scene/read-model tests.
**Interfaces:** invite→AuthorityClient; strict snapshots→read model→views/HUD; Controls→bounded intents→authority. No online view invokes local progression begin/observe/save. Joined next sequence seeds outgoing commands; waiting/lost state suppresses input.

- [ ] Add RED read-model/scene tests for phase, identity/generations, remote progress, stale-frame rejection, no local save mutation and actionable connection failures.
- [ ] Implement native party entry, ready roster and field with existing assets/controls, movement prediction/reconciliation and remote interpolation; reconnect flow uses new trusted invite.
- [ ] Exercise actual rendered two/four-client windows, standard/wide/cutout UI and teardown/relaunch. Expected: visible shared fights, no double movement/rewards, no secret logging and no script errors.
- [ ] Commit and run task scene/read-model/client tests. Expected:0 failures.

### Task 3: End-to-end acceptance and milestone delivery

**Files:** real rendered-client harness/capture, transport field acceptance fixture, project check if needed; current status/backlog/report; export version only when a playable milestone is ready.
**Interfaces:** current field protocol and actual control/ability path measured under impairment; previous protected transport prototype is only a candidate. Use the measured transport or record a concrete ruling on any failure without claiming acceptance.

- [ ] Run current payload/skill impairment gate; resolve failures with protected transport candidate as warranted. No localhost-only performance claim.
- [ ] Full project check, fresh whole-branch review, one Important-fix pass with RED→GREEN and corrected full gate. Expected:0 failures and truthful remaining limits.
- [ ] Export/check APK and publish a changed playable milestone only with adequate evidence, verify signature/certificate/checksum/public download, push feature draft PR and CI. If live hosting is required, prepare the complete reviewable host recipe/result first; explicit public-deployment approval remains required by AGENTS.md.
- [ ] Record exact evidence, deferred minors and unresolved full-goal acceptance. Keep the owner goal active until all actual requirements are verified.
