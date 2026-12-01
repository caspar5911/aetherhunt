# Early transport measurement

2026-12-01. This is an exploratory desktop baseline, not acceptance of the final co-op client. Tested runtime: reviewed commit `c77ca0e`, protocol v1, in a separate detached worktree so ongoing content edits could not change the measurement. Godot 4.7.2, four independent clients plus dedicated authority, 60 Hz simulation / 20 Hz snapshots / 10 inputs per second per client. A client measured monotonic send-to-ack time; intentional ability wind-up was excluded.

Actual Linux `tc netem` ran on loopback inside a fresh `unshare --net` namespace for each case, with half the specified RTT delay on each leg and the stated packet-loss percentage. Godot ran as the unprivileged project owner. The namespace contained no external interfaces; host networking was not changed. This measures kernel packet impairment on desktop loopback, not Android hardware or a mobile carrier. Kernel drop counters for the critical case recorded 487 drops among roughly 25,000 packets. Tests ran for a planned 60-second input window plus a five-second acknowledgment drain. Some impaired clients exited early on rate rejection, recorded below rather than hidden from the results.

| RTT / loss | Per-client p95 ack | Long stalls (>250 ms) | Result |
| --- | --- | --- | --- |
| 0 ms / 0% | 8.6–16.6 ms | 0 | All 2,400 inputs acknowledged |
| 0 ms / 1% | 8.5–8.6 ms | 0 | All 2,400 inputs acknowledged |
| 0 ms / 5% | 33.3–116.6 ms | 0–13 per client | All acknowledged; max ack 666.8 ms |
| 100 ms / 2% | 241.9–266.6 ms | 25–33 observed per client | **Fails** p95 <=150 ms and <=1 long stall/minute; one client stopped after ~43 s on rate rejection |
| 200 ms / 1% | 425.1–466.6 ms | 148–212 per client | Completed; recorded stress case, not the 100 ms acceptance budget |
| 200 ms / 5% | 708.2–974.8 ms | Not normalized: clients exited early | All clients eventually hit rate rejection; no full-minute success claim |

WebSocket/TCP therefore remains **unaccepted** for the co-op latency criterion. Reliable-stream recovery creates visible stalls. The four-input burst budget also rejected a legitimate 10 Hz sender after delayed TCP packets arrived together. An independently measured, certificate-verified ENet/DTLS prototype subsequently met the critical timing budget (all 2,400 intents acknowledged, per-client p95 108.5–133.4 ms, zero >250 ms stalls); see `ENET_SPIKE.md`. It remains a transport candidate, not acceptance of the final client. Follow-up work must preserve exact-once action semantics, protected transport and reconnect, handle legitimate arrival bursts, and correlate rejected/outstanding requests. Re-run the integrated final protocol/client before claiming acceptance.

Raw baseline results: ignored `build/verification/baseline-network-netem.json`. Original baseline runner/probe were isolated verification instruments. The portable committed successor is `tools/network_spike.py` plus `game/tests/network_probe.gd`; it uses fresh namespaces and fails nonzero for failed probes or a failed critical criterion. It was smoke-tested against protocol v2 for one second/four clients, all 40 inputs acknowledged, p95 8.4–8.7 ms, zero long stalls. This smoke proves tool integration, not a repeated full matrix. A syntax error during the initial tool port was corrected before the passing smoke.

```sh
# WSL/Linux root only configures the isolated namespace; run-user owns Godot processes.
python3 tools/network_spike.py --run-user casparlzk
# Short integration check; not latency acceptance:
python3 tools/network_spike.py --run-user casparlzk --cases 0:0 --duration-ms 1000
```

`--project /absolute/worktree` selects another imported checkout with the same probe script installed; `GODOT_BIN` selects the pinned engine binary. Root/capability access is required for namespace/netem setup, never for the game processes. The tool creates only its own children and terminates them on exit. Its temporary test data directories do not read a player's local profile. Further content, profile and lifecycle tests are separate from this transport baseline.
