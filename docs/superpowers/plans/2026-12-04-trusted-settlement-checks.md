# Trusted progression acknowledgement settlement checks

Parent sole writer; existing reviewer completed focused read-only review with noCritical/Important issue. Production authority/store/retry/security behavior stays unchanged. User delegated autonomous fixes; no live deployment or main merge.

Evidence: art source8f7974d passed local full checks, while GitHub failed immediate win/craft assertions in progression_authority.gd. Private real-handler200ms ACK delay reproduced identical failures: trusted_service_no_ack, pendingfinish, in-memorywins0/rev2; independently read SQLite hadwins1 beforeACK. The100ms RPC deadline+2sbackoff are intentional. The tight simulation fixture stopped at monster death and assumed synchronous acknowledgement.

Choose condition-based verification using real authority step/retry,6s monotonic deadline and5ms CPUyield. Keep emptyqueue/error/win/material checks and subsequent craft/equip/reload/exactretry strict. Do not lengthen production timeout or suppress failed persistence. Add test-only wrapper around actualHandler that drops first successful finish response AFTER realStorecommit and records durablewins1; all authentication/schema/storage behavior delegates to production. Later normal outage/restart cases remain.

- [x] Reproduce lateACK failure before fix with independent durable-write evidence.
- [x] Implement bounded actual authority settlement and deterministic droppedACK fixture in standard real-process suite.
- [x] Positive full real-process progression passes. Negative always-drop fixture still fails the settlement deadline; no false success.
- [x] Focused independent review; noCritical/Important finding.
- [x] Record docs/ADR, create draft stacked PR, require GitHub full check on clean runner.
- [x] Export/sign/verify patch development preview with same art; upload and independently download hash. Version0.31.1-quality19/code52 avoids reusing a published artifact/tag. Original game/art/protocol/runtime unchanged; only test-harness and version metadata differ.

Local logs /tmp/aether-trusted-late-ack-repro.log, /tmp/aether-trusted-settlement-green.log, /tmp/aether-trusted-settlement-negative.log. Native/player/commercial gates remain open; broader goal is active.

Clean-runner CI job144969250830/run47311952054 completed success, with lostfinishACK durablewin/recovery proof present in log. Local full suite/export96units74art and APK52 signatures passed. Sourceec58b71, draftPR26; publication/download verification pending.

Final delivery: Published [v0.31.1-quality19](https://github.com/caspar5911/aetherhunt/releases/tag/v0.31.1-quality19), source `ec58b713fd541e100bb9288833a436259dd2a537`, with [draft PR26](https://github.com/caspar5911/aetherhunt/pull/26) stacked on PR25. Clean-runner CI, local full check/export, v2/v3 signature, server digest and independently downloaded APK SHA all pass. Main remains unmerged; no live/model/endpoint change. Native/player/commercial gates and broader game goal remain open.
