# Protected Party Transport Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Native execution continues under the owner's existing autonomous-work instruction; no implementer subagents. One fresh whole-branch reviewer at the end.

**Goal:** Integrate identity-verified protected UDP into actual native party combat with exact input/action recovery and measured real action outcomes.
**Architecture:** A bounded per-binding ordered journal feeds the existing pure authority. A small low-level DTLS link carries strict original-text frames across independent control/input/snapshot channels. Authority/client adapters reuse shared session, validation, presentation and durable progression instead of duplicating combat.
**Tech Stack:** Godot4.7.2/GDScript, ENetConnection/DTLS, Python trusted SQLite fixtures, isolated Linux netem, pinned Android exports.
**Spec:** `docs/superpowers/specs/2026-12-13-protected-party-transport-design.md`

## Global Constraints

- Preserve full RPG/party/dungeon/device/player goal; this transport plan is one necessary component.
-1–4 players; six creatures;1024 input/32768 server JSON bytes; verified CA/hostname; no plaintext remote fallback.
- Journal32 pending/128 replies, sequence lookahead<32, one consumed input/authority tick,15-tick age limit; client retry20ms.5s liveness/30s vulnerable reservation.
- No client HP/reward/position/time authority; no main merge, paid tool, public host/port, unrelated worktree/scratch cleanup or production/model/VM/service changes. Checked releases remain authorized.

## Review Focus

- A missing/expired/rejected input followed by newer movement must not silently lose an action, deadlock a live player or fire stale skills later.
- Reused sequences with changed aim, mutated caller dictionaries, overflowing counters and cache eviction must not cause a duplicate cast or false acknowledgement.
- Disconnect/Leave/rejoin during delivery or reward backoff must retain one owner/actor/scope and detach stale peers before rebinding.
- DTLS identity and packet channels must remain enforced before parsing/dispatch; large snapshots must remain replaceable rather than reliable head-of-line traffic.
- Measurements must prove original aimed action processing and authored outcomes through the actual native client, independently of transport ACKs and fixture-only combat changes.

### Task 1: Bounded ordered input delivery

**Files:** create `game/network/input_delivery.gd`, `game/tests/unit/test_input_delivery.gd`, `game/tests/input_delivery_combat.gd`, `tools/check_input_delivery.sh`; update current backlog/status/toolchain as needed.
**Interfaces:** `InputDelivery.new(next_seq:int=1)`; `push(command:Dictionary,tick:int)->Dictionary` returns queued/replay or strict rejection, with replay reply only when previously submitted; `consume(submit:Callable,tick:int)->Dictionary` returns applied command/reply, idle or terminal error. One success per tick; `rate` retains head/age for retry. Read-only `next_seq`, `pending_count()`, `reply_count()` support adapters/tests. `retire()->void` permanently disables a stale binding and clears retained queues/replies.

- [ ] Write unit tests RED for out-of-order skill/movement, identical/conflicting replay, original reply tick, deep copies, max32 queue/lookahead, max128 replay cache, one-per-tick and repeated packet age,15-tick expiry (valid through age15, expired at16), backpressure, resumed sequence/retired binding and integer exhaustion.
- [ ] Implement journal without scene/socket/time IO or combat duplication; validation delegates to Protocol.valid_command. Duplicate retries cannot extend expiry or consume a gameplay token.
- [ ] Add/run real four-kit authority regression: reorder/duplicate aimed inputs, drive Session.submit/step and compare canonical state/events with in-order reference; require actual cast/strike/cooldown and original aim. Verify suspended/rebound identity starts at retained next sequence and old journal is unusable.
- [ ] Run all unit tests and `input_delivery_combat.gd`, existing `network_authority.gd`, `party_client_poll.gd`; fail script/engine diagnostics even on exit0. Expected:0 failures. Commit then task-done with these checks.

### Task 2: Verified datagram link

**Files:** create `game/network/datagram_frame.gd`, `game/network/dtls_link.gd`, corresponding unit/real-process fixtures, `tools/test_dtls_link.py`; add focused checker if useful.
**Interfaces:** Frame encode/decode retains original JSON after `AHU1`, checks1024/32768 limits before parse. Link `listen(port,certificate,key)`, `open(host,port,tls_options=null)`, bounded `poll()` event batches, `send(peer,message,channel)`, `close(peer)` and native ready-state reporting. Channels control0/reliable, input1/unsequenced, snapshot2/unreliable-fragment. APIs/signatures resolved from pinned engine and recorded in source tests.

- [ ] Write RED framing/size/unsupported version/validated UTF8 JSON tests (original text, real localized text, malformed/overlong/surrogate/out-of-range bytes, valid escaped pairs) and real two-peer identity/channel tests; a large snapshot must not block small input/control delivery under loss.
- [ ] Implement only bounded verified low-level link with no unsafe/plaintext path. Loopback server by default, temporary fixture CA/key outside Git, production key paths from operator environment only. No public listener deployed.
- [ ] Prove normal verified connection, wrong hostname/untrusted CA/unsafe options refused before input, original-text round trip, closing/cleanup and per-poll/packet bounds. Expected: real two-peer and complete units GREEN. Commit/task-done.

### Task 3: Native protected party path

**Files:** `game/network/authority_server.gd`, new `authority_enet_server.gd`/`authority_enet_client.gd`, `authority_client.gd` transport state accessors; party invite/screen and native/trusted/lifecycle fixtures.
**Interfaces:** Existing shared dispatch/session/progression retain behavior; minimal overridable listen/port hooks avoid duplicated admission logic. UDP binding owns Task1 journal and Task2 peer. Client returns existing validated message API/signals, buffers/retries exact inputs every20ms, processes matching old ACKs internally without rewinding UI state and fails closed on unrecoverable delivery. `dtls://host:port` invite selects this path; WebSocket remains usable. Shared `get_ready_state()`/`close()` replace UI dependence on `client.ws`.

- [ ] RED actual native invite/selection/readiness/controls/local-save isolation and trusted2/4-process fights/owner rewards/rejoin/Leave on protected path, plus stale socket, waiting heartbeat, lost ACK/reward backoff and full blackhole expiry.
- [ ] Implement adapters, strict URI/frame/control validation, original snapshot observation, per-tick journal processing with replies after Session.step, bounded retries/window and sequence-safe error handling. Clear journal before suspension; no client-supplied actor/time/reward authority.
- [ ] Prove all four native kits, canonical agreement, trusted durable outcomes and lifecycle on UDP and preserve existing WSS gates. Capture two graphical clients and each four-member view with honest rendering metadata. Expected:0 failures, no missing action or duplicate effect. Commit/task-done.

### Task 4: Actual action acceptance and verified delivery

**Files:** protected native action/netem fixtures and check integration; docs report/status/backlog/ADR/toolchain; export version for changed playable milestone.
**Interfaces:** Action latency is tied to actual server simulation processing plus cast/strike outcomes/aim, with admission ACK tracked separately. Standard matrix uses original payloads and actual native controls; only isolated netns is impaired.

- [ ] RED→GREEN actual action-loss/reordering/replay/wrong-aim/no-duplicate fixture. Measure all four kits,60s critical100ms/2%,0/200ms plus1/5% loss. Enforce≤150ms p95 server action processing,≤1 transport stall>250ms/min; retain authored windup/cooldown semantics and all observed failures.
- [ ] Run complete project gate and identity/lifecycle/progression regressions. Finish one fresh whole-branch review, regrade all findings/declined-to-judge items, one Important-fix pass with reproducing RED→GREEN and corrected full gate. No second review.
- [ ] Export Android/Web only from exact checked source; verify prior certificate/v2/v3/metadata/package startup, exact-source clean CI, then publish the authorized development milestone and independently verify public APK/checksum/assets. Keep draft PR stacked, no main merge or public service.
- [ ] Record task-done only after public verification; source review may precede delivery completion as in the prior plan. Full RPG-04/owner goal remains active until all actual requirements are met.
