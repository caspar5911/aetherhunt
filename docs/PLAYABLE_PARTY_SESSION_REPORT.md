# Native party session — development milestone

Source branch: `codex/playable-party-session`, based on party authority source953abea. This work advances RPG-04; final online mechanics and the owner's broader quality goal remain open. Release/export/review evidence is added only after the corresponding checks finish.

The native app now has a town Party entry, masked short-lived invitation, kit choice, explicit Ready roster and a real authoritative field view. It presents every admitted hunter, six creatures, their telegraphs/resources, shared combat and trusted owner-only experience/material/save status. Existing touch/keyboard/gamepad controls send intents; the presentation model never steps combat or writes the solo profile. Movement prediction and remote interpolation remain bounded by shared world/body collision.

Transport loss reserves a vulnerable actor/scope for30 seconds. A fresh same-owner invitation resumes its sequence, HP, cooldowns, kit and pending progression without another begin. Waiting loss clears readiness. Explicit Leave removes immediately and settles through durable retry; its final acknowledgement is consumed before client closure, with bounded idempotent retries. Reproduced failed-progress-send diagnostics also prevent a subsequent snapshot send on a closing socket.

Four-kit control tests exposed existing solo issues: ranged auto-approach stopped inside safe camp and Crusher stopped outside its shortest swing. Automatic stopping now uses the actual hit geometry and leaves camp. Damage, hit shapes and timings are unchanged. A ranged third-link dust event no longer reads a projectile lane as a melee circle.

## Evidence so far

- Task1 targeted gate passed127 units, content/progression, real2/4 boss/field processes and trusted party owners. Task2 committed source5b7bed6..dc1ff1d passed132 units, native scene/safe-area/focus/local-save isolation, actual local/native four-kit defeats, real native2/4-client fights/rejoin/Leave and trusted native2/4-owner recovery. Trusted proof includes40XP earned while reserved, one dropped reward ACK, admission backoff, and8/16 durable ledger operations.
- Two simultaneous graphical clients passed at1280×720/full3D resolution: unique artifact1797085345127247667. Four simultaneous graphical windows failed the real-defeat predicate on WSLg/Mesa llvmpipe; this remains unaccepted performance evidence.
- Actual four-member sessions passed with each member rendered separately and three real native headless peers, all using production authority/controls. Per-kit wide artifacts:1797086003376349071,1797086045637020590,1797086069559777398,1797086118239345882. These explicitly use half3D resolution with full1600×720 UI; production settings stay unchanged. Every member contributes, canonical snapshots agree, and reservation/rejoin/explicit removal remain asserted. All kit captures and rejoin views were inspected.
- Standard/wide/simulated-cutout invite/error forms were rendered and inspected. Corrected cutout field/rejoin capture1797086253641394493 waits for actual layout propagation and checks HUD bounds; full1280×720 UI and half3D resolution. An earlier capture applied insets too late for cached canvas transforms and is superseded, not reused as proof.
- Task3 native WSS probe exercises the actual Party screen/controller, all four kits and both skills/dodge/ultimate edges through a certificate-checked loopback TLS terminator. Wrong expected hostname is refused before admission/input. A six-second smoke passes with zero pending/rejected inputs; this is integration evidence, not latency acceptance. Native trust uses normal CA/hostname verification by default; an optional trusted chain supports private hosting and unsafe TLS options are refused.
- Initial100ms RTT/2% loss native run reproduced legitimate delayed-input rate rejection. New133rd unit test was RED14 assertions, then GREEN after a16-input bounded burst allowance; sustained replenishment remains one token per authority tick. Buffered packet limits remain finite. Delivery bursts cannot advance combat time or displacement, duplicate consumed sequences are refused, and excess input remains rate limited.
- Fresh native WSS kernel-impairment matrix completed all six60-second windows with every sent input acknowledged and zero rejections/pending requests. It still **fails latency acceptance**. At100ms RTT/2% loss, all4953 inputs completed, per-client p95 was241.458–250.535ms,43–66 acknowledgments exceeded250ms, peak packet7335B,575 kernel drops. Required p95 is≤150ms and at most one>250ms acknowledgement per minute. Wrong-hostname refusal remains a separate passing identity test. Full matrix artifacts: `build/verification/party-wss-netem.json`; desktop kernel evidence, not a phone/carrier result.
- Final flow regressions reproduced stale kit controls after joining another party and duplicate town destinations after rapid Leave. Scene test RED4, then GREEN after rebuilding kit-bound controls/effect readers on admission and guarding the town transition. Online progression and local-save isolation remain unchanged.
- Actual authority Staff cast→wire read model→shared effect view→expiry regression reproduced a leftover projectile parent mesh. It now removes both shell and parent after the existing fade. RED1→GREEN0; the complete gate includes `ability_cleanup.gd`. This fixes accumulation in solo and party fields without changing attack/reward rules. It does not establish the cause of all four-window software-renderer failures.

| RTT / loss | Per-client p95 ack | Acks over250ms per client | Completion |
|---|---|---|---|
|0 /0%|8.550–19.080ms|0|4955/4955|
|0 /1%|9.368–16.613ms|0|4959/4959|
|0 /5%|33.666–80.546ms|2–19|4947/4947|
|100 /2%|241.458–250.535ms|43–66|4953/4953; budget fails|
|200 /1%|408.345–418.934ms|242–280|4950/4950; stress case|
|200 /5%|578.576–763.007ms|1048–1107|4942/4942; stress case|

This supports retaining WSS only as a development transport. Integrating the protected UDP candidate with authenticated admission, exact action semantics, reconnect and current payloads remains necessary; the earlier prototype result does not waive this failure.

One clean full-run attempt subsequently hit a raw fifth-client reply deadline: the admitted four-member party kept running, while the fifth log contained startup only. Evidence1797088049630055656 lacks enough old process/state data to diagnose it. Ten targeted runs with admission/socket tracing passed; this is not a claimed fix. Tests now retain open errors, connection states, abnormal exits, assertion failures and process statuses. At that point fresh full/CI checks and review were outstanding; subsequent exact-source gates now pass as recorded below. The historical failure remains undiagnosed.

CI then identified a false canonical mismatch below game vector precision: a facing component changed from0.000769950274843723 to0.00076995027484372 when parsed/reprinted for diagnostics. The134th unit confirms the native read model retains the authority's exact Vector2 bits. A real socket test was RED for missing original-wire observation, then GREEN after the client gained a no-op observation hook for accepted original snapshot text; stale/malformed packets are excluded. Test traces compare those original packets with strict equality, while presentation clock/HP/generation checks stay intact. Fresh four-kit and native2/4-player process proofs pass. Snapshot byte metrics now use original text instead of re-encoding; the earlier matrix's byte figures were re-encoded frame sizes. Latency timings/failed budget are unchanged evidence and require current-source confirmation.

A later local full-run attempt stalled before its first bot result while WSL also timed out on basic commands. Read-only resource checks confirmed full swap and severe memory pressure. No user service, model or VM was restarted. Pressure later cleared without intervention. Official Windows Godot/JDK checksums and a clean separate Windows import were verified as a fallback; no phone or Windows APK claim follows from that. Subsequent complete source CI and Linux packaging evidence is recorded below; these earlier local stalls remain failed runs.

## Final review and silent connection loss

The independent whole-branch review found one Important lifecycle defect: a radio blackhole can keep TCP/WebSocket open indefinitely, blocking same-owner admission and preventing reservation expiry. The new trusted-process regression keeps both clients alive behind a controllable proxy that drops traffic and close frames. It failed the seven-second reservation deadline on the reviewed source. After the fix it passes waiting without gameplay input, bounded reservation, cleared held actions, fresh trusted same-actor admission with the original sequence/scope, stale-socket isolation, forced close cleanup, and eventual durable expiry without rejoin. The complete corrected gate passed on the published source; see delivery evidence below.

Admitted clients now send a strict heartbeat every500ms, independently of combat and readiness. Five seconds without a heartbeat retires the binding and starts the existing30-second vulnerable reservation. Socket closing also retires immediately; an unacknowledged close is released within one second. Retirement detaches the actor before suspension, so delayed traffic or duplicate closure cannot affect a rebound actor. Heartbeats cannot submit movement, advance combat or grant rewards. This bounds transport ownership, not carrier outage duration or rejoin success after the reservation expires.

Review found no Critical or Minor issues. WSS latency acceptance, protected UDP integration, simultaneous graphical-four performance, physical phones, the complete authenticated RPG loop, public hosting, final APK verification and the unexplained historical fifth-client startup are explicitly outside that source review's acceptance. They remain open; no performance or comparative-quality claim follows.

## Reproduce

```bash
GODOT=/path/to/pinned/godot bash tools/check_party_client.sh
python3 tools/test_party_liveness.py --godot /path/to/pinned/godot
python3 tools/test_party_transport.py --local-smoke --duration-ms 6000
python3 tools/test_party_transport.py --identity-only --duration-ms 1000
# WSL/Linux root configures only a fresh isolated namespace; game runs as project owner.
python3 tools/test_party_transport.py --duration-ms 60000
GODOT=/path/to/pinned/godot BOT_SEEDS=7,11,42,99,2026 FOREST_BOT_SEEDS=7,11,42,99,2026 bash tools/check.sh --export
```

The network runner impairs only the encrypted client/proxy port in both directions; it leaves the internal proxy/authority leg undelayed so declared RTT is not doubled. It preserves kernel qdisc/drop statistics, per-client action/all-input latency, pending/rejected counts and actual field payload sizes. Wrong-hostname errors are checked separately from normal clean-run diagnostics. Tests create no public listener, production account or host-network change.

## Player and delivery limits

Online invitations currently come from trusted development tooling; the app does not yet provide public sign-in, automatic party creation or a deployed game service. Remote entry requires WSS and a fresh single-use scope-bound ticket. A future hosted test needs a concrete reviewed host/account setup and owner approval for the public deployment. No host or public port was deployed here.

The online view keeps progress separate from local solo adventures. Unified authenticated online town/preparation, spending remote loot/specializing, account access and a deliberate legacy-local migration policy remain necessary for the complete RPG loop. Dungeon objectives/boss/town flow follows that bridge. Current-protocol protected transport acceptance cannot be inferred from the old ENet experiment or localhost results. Physical Android FPS/heat/touch/player acceptance, native iPhone signing/testing without a Mac, and comparative quality evidence remain open.


## Verified preview delivery — 2026-12-13

[v0.37.0-rpg2](https://github.com/caspar5911/aetherhunt/releases/tag/v0.37.0-rpg2) is published from32ac6eee0bc36c24d9ec8f8cbc57e26dcd5dc832, with [draft PR34](https://github.com/caspar5911/aetherhunt/pull/34) stacked on PR33. No main merge. [Complete corrected CI48997877550](https://github.com/caspar5911/aetherhunt/actions/runs/48997877550), job150707328280, passes134 GDScript units,90 art tests and every existing/new gameplay, scene, bot, raw/native/trusted-party, storage/recovery and WSS identity gate. The final review's one Important lifecycle finding is covered RED→GREEN by the real blackhole test including unacknowledged close cleanup; no deferred Minor findings. Earlier failed local full checks remain failed evidence, not relabelled passes. Prior five-seed solo proofs cover unchanged gameplay, with fresh current-source CI and focused tests.

Linux pinned4.7.2 exports succeeded after WSL pressure cleared. The Windows fallback is not claimed as a successful APK. Signed arm64 Android debug APK0.37.0-rpg2/code59,47938928B, minimum24/target36, Internet permission. SHA256:`de7098df343914428ab6409f5696fc44dfa7d7c3743d2e5a60dda86b1428d103`. v2/v3 signatures and the exact previous release's certificate match verified. The actual APK assets and WebPCK independently start town, field and Party entry for180 desktop headless frames each; APK excludes test scripts. GitHub asset digests, an independent public APK download, public checksum and screenshot digests match. Public `package-checks.json` records source/CI/package proof; local `verification.json` and `remote-verification.json` retain full evidence.

Fresh current-source60s100ms RTT/2% loss check completes4929/4929 acknowledgments,0 pending/rejected, all four kits with50 action edges each, peak original snapshot6961B and582 kernel drops. Per-client p95:241.491/241.653/258.293/267.791ms; acknowledgments>250ms:48/59/70/100. It still fails150ms/at-most1-per-minute acceptance. Evidence:`build/verification/party-wss-final-critical.json`. No need to repeat the unchanged six stress windows to confirm this failure. Acknowledgement timing does not establish aimed-action resolution; the integrated protected UDP work must verify actual outcomes too.

This closes the playable-preview delivery task, not the full RPG-04 bridge or the owner's broader quality goal. Public account/party access/hosting, unified online town/preparation/spending, integrated protected transport, dungeons, native iPhone delivery and actual Android/player/comparison acceptance remain open. The unexplained historical fifth-client startup timeout is retained as a risk despite traced reruns and complete CI. Four simultaneous graphical-client performance remains unaccepted.
