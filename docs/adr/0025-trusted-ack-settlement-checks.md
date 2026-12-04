# 0025: Verify acknowledged settlement after combat ends
Date:2026-12-04. Status:accepted test-harness correction.

The trusted adapter intentionally uses100ms RPC deadlines and2s backoff, retaining ordered idempotent operations when an acknowledgement is missing. A fast in-process combat fixture assumed the terminal combat event also meant the storage response had arrived. CI failed reward/craft assertions; a real-handler200ms ACK delay reproduced that failure while SQLite already held one durable win.

Test the intended retry contract. After combat, drive actual authority steps with5ms yields until the queue drains or a6s monotonic deadline expires. Require emptyqueue, clearederror, exactlyone win and expectedmaterials before preparation/craft. Do not relax runtime timeouts, change rewards or ignore errors.

A test-only writer wraps the production handler and suppresses exactlyone successful finish response after commit, independently recording durablewins1. Authentication/schema/storage remain actual production code. This case runs in every real-process progression check; existing restart/outage cases remain. A permanently suppressedACK counterexample must still fail.

Patch preview0.31.1-quality19/code52 carries identical game/art/runtime with corrected verification and metadata. No deployed service, credential, endpoint, transport protocol or main merge changes. Source8f7974d's historical CI result is not rewritten or represented as passing.
