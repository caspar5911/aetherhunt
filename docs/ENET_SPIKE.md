# Encrypted UDP transport experiment

2026-12-02 (Singapore). Reversible experiment on reviewed authority baseline `c77ca0e`, in a separate detached worktree; not the live Android preview or the final party protocol.

`game/tests/enet_probe.gd` wraps the baseline Godot authority in raw ENet connections with DTLS. Both sides bind loopback. The server generates an ephemeral RSA certificate in memory and writes its public certificate into the runner's private temporary directory. Clients explicitly trust that certificate and validate the expected `localhost` hostname using `TLSOptions.client`, not unsafe TLS options. A negative control expecting `wrong.invalid` failed its TLS handshake, exited nonzero and sent zero inputs; the expected failure was checked separately from clean performance runs. This demonstrates server certificate verification in the prototype, not production identity or certificate provisioning.

Four independent Godot clients each send ten intents/second for sixty seconds. Unacknowledged requests repeat at 20 ms intervals; the authority caches bounded per-peer sequence replies so duplicate packets cannot call `submit` twice. Snapshots are sent independently at 20 Hz. All performance requests use movement intents; exact-once gameplay action IDs, payload-conflict rejection, current protocol validation, reconnect/reservation and ticket authentication still require final integration. The baseline uses deliberately public loopback fixture identities and is unsuitable for an internet deployment.

Actual packet impairment: `tc netem` in a new `unshare --net` namespace with only loopback, half the target RTT delay per leg and the requested loss. Host networking is untouched. Root configures the isolated namespace, then runs the game as the unprivileged project owner. Each run has a sixty-second input window plus five seconds to drain replies. Measurements use each requesting client's monotonic send-to-first-ack time, including retries and pending/rejected requests. Server simulation stays at 60 Hz. This is desktop kernel impairment, not a phone/carrier test.

| RTT / loss | Per-client p95 ack | Long stalls (>250 ms) | Result |
| --- | --- | --- | --- |
| 0 / 0% | 8.5–8.6 ms | 0 | All 2,400 requests acknowledged |
| 0 / 1% | 8.6–8.7 ms | 0 | All 2,400 acknowledged |
| 0 / 5% | 33.4–50.1 ms | 0 | All 2,400 acknowledged |
| 100 / 2% | 108.5–133.4 ms | 0 | All 2,400 acknowledged, zero rejections; prototype meets timing budget |
| 200 / 1% | 208.5–216.8 ms | 2–3 per client | All 2,400 acknowledged, zero rejections; stress case |
| 200 / 5% | 241.6–241.7 ms | 10–17 per client | All 2,400 acknowledged, zero rejections; stress case outside the 100 ms budget |

The critical case recorded 506 dropped kernel packets among 25,629 transmitted packets. Maximum acknowledgment was 175.0 ms. Its p95/stall budget passed, unlike the initial WebSocket baseline. These results support carrying ENet/DTLS forward as the next transport candidate; they do not declare the final co-op build accepted. The current gameplay protocol, reliable action semantics, large snapshots, party lifecycle and mobile controls must be integrated and retested before acceptance.

Raw results are ignored `build/verification/enet-dtls-netem.json` and `enet-dtls-netem-extra.json`. All six cases completed with zero outstanding requests or admission failures. A one-second portable-runner smoke also passed four clients/all40 inputs. An initial shutdown-order error in the probe (flushing a destroyed host) was repaired before clean final runs.

```sh
# Linux root/capabilities for isolated namespace setup; Godot runs unprivileged.
python3 tools/test_enet_spike.py --run-user casparlzk
python3 tools/test_enet_spike.py --run-user casparlzk --cases 0:0 --duration-ms 1000
python3 tools/test_dtls_identity.py # no root needed; expected failed TLS handshake
```

The portable runner verifies namespace separation before changing qdisc, uses separate temporary test-data paths, scans normal process logs for engine errors, bounds waits and terminates only its own children. It exits nonzero on probe failure or a failed critical criterion; sub-minute runs do not claim acceptance. `--project` and `GODOT_BIN` select an imported checkout/pinned binary.

Godot API references: [ENetConnection DTLS setup](https://docs.godotengine.org/en/stable/classes/class_enetconnection.html), [ENetPacketPeer flags](https://docs.godotengine.org/en/stable/classes/class_enetpacketpeer.html), [TLSOptions verification](https://docs.godotengine.org/en/stable/classes/class_tlsoptions.html).
