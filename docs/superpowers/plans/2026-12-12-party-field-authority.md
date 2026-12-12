# Party Field Authority Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Put real field combat and validated multi-creature state behind the dedicated party authority.
**Architecture:** Extend the shared rules with per-hunter target selection, then use the same field simulation in AuthoritySession and bounded snapshots. Preserve boss transport behavior and trusted progression; no client grants.
**Tech Stack:** Pinned Godot4.7.2/GDScript, current development WebSocket and SQLite boundary.
**Spec:** `docs/superpowers/specs/2026-12-12-party-field-authority-design.md`

## Global Constraints

- Android first,1–4-player parties, authoritative movement/combat/rewards,32KiB server messages,32 field effects, six fixed spawns.
- No paid dependencies, public ports/hosting, main merge or unsupported latency/device claims.
- This component does not complete the larger comparative-quality goal. Ready UI, reconnect and rendered party clients remain required next work.

## Review Focus

- Removing actor1 cannot crash or redirect other players' assists; respawns retain peak party difficulty.
- Blink/leap/ordinary movement cannot finish inside another live creature or cross scenery.
- A late join cannot create an active field save whose spawn generations are already missed.
- Snapshot validation rejects duplicate/mismatched spawn and target identities, malformed clocks and oversized messages.
- A shared defeat commits once per admitted owner; dropped replies and scope closure preserve ordered retry.

### Task 1: Shared field authority and strict snapshots

**Files:** Modify `game/simulation/{hunt_sim,field_sim}.gd`, `game/network/{authority_session,protocol,authority_server}.gd`; create `game/tests/unit/test_party_field_authority.gd`.
**Interfaces:** `HuntSim.target_for(hunter:RefCounted)->RefCounted`, default boss; FieldSim nearest-live override. Authority config `{mode:"field",party_size:1..4,world_id:"emerald_forest"}`. Field snapshot adds `{mode,phase,world_id,combat_tick,creatures,targets}`; each creature `{spawn,generation,respawn_at,monster}`. All validation remains strict.

- [ ] Write and observe failing tests for field configuration, per-player assists/actor1 removal, fixed assembly/membership, strict multi-creature snapshots, all-body collision and per-owner saved defeat/respawn identity.
- [ ] Implement shared hooks, server-owned field session and snapshot schema with protocol6; use actual body/party state without client-authoritative fields.
- [ ] Run units plus existing network authority/content/open-world/progression checks; require zero failures and clean engine logs. Commit source.

### Task 2: Real-process proof and review

**Files:** Modify `tools/test_network.py`, `game/tests/network_peer.gd`, `tools/check.sh` only if needed; update current network/status/backlog/report.
**Interfaces:** `run(exe,directory,size,mode="boss")`; actual field peers walk from camp and attack until a creature falls, with matching snapshots on all clients. Default checks run both boss and field cases with2 and4 clients; focused `--field-only` is available.

- [x] Confirm independent-client field proof fails against the old authority entry (bounded negative control; current positive implementation already existed when this counterfactual ran).
- [x] Implement the actual process proof, retain legacy/fifth-client rejection and boss reconnect fixtures; label field reconnect pending rather than faking it.
- [x] Run the complete project check, request one fresh whole-branch review, reproduce/fix Important findings through RED→GREEN and the appropriate full gate.
- [ ] Push only the feature branch/draft PR, record exact evidence and remaining party-client/ready/reconnect/transport work. Do not repackage an unchanged solo APK as a new playable milestone.
