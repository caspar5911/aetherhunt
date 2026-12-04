# Trusted acknowledgement settlement verification

The art preview's local74-art/96-unit/full integration checks passed, but GitHub source8f7974d failed two progression assertions. The failing test stopped on monster death and immediately assumed the trusted storage acknowledgement had arrived.

A separate real-process200ms delayed-finish response reproduced the exact failures. Godot reported trusted_service_no_ack, pendingfinish, profilewins0/revision2; independently read realSQLite already heldwins1 before the response. This establishes the missing-ack path, rather than lost storage or changed art/reward rules.

The fixture now drives real authority_session.step retries with5ms CPUyield and6s monotonic deadline, then still requires emptyqueue, cleared error, exactlyonewin and expectedcommonmaterials before craft/equip/reload/receipt checks. Production100ms timeout,2sbackoff, state reducers and all game code remain unchanged.

The standard Python driver now starts a test-only subclass of the actual authenticated Handler for the first service. A writer wrapper suppresses exactlythefirst successful finish receipt after the realStore has closed its committed transaction, records dropped=true/durablewins_before_ack=1, and otherwise delegates. Existing finally cleanup, unauthorized/replay checks, lifecycle/outage/restart/write-failure cases remain.

Full real-process progression passes with deterministic ACK loss, including craft/equip/reload/exactretry and restart proof. A private always-drop fixture still produces a bounded failed settlement; it is rejected rather than silently accepted. Focused independent review found noCritical/Important issue and verified the runtime retry call path and delegated security/storage.

A new patch source/preview is pending clean-runner CI and export/delivery verification. No historical failing CI result or published tag is rewritten. Native phone/player/commercial acceptance and the broader game goal remain open.
