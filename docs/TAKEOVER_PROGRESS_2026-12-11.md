# Aetherhunt takeover and hunt-loop stability

Owner request: check actual progress and continue development, taking over from Claude. Standing authorization: publish checked playable milestones and continue; no main merge, paid services or public game hosting is implied.

## Starting point

- Latest source/release: `fae8f2b`, `claude/hunt-loop`, [v0.35.0-loop1](https://github.com/caspar5911/aetherhunt/releases/tag/v0.35.0-loop1). Draft PR30's headless CI passed.
- Active Codex branch: `codex/hunt-loop-stability` in the existing isolated `/home/casparlzk/projects/aetherhunt/.claude/worktrees/town`. The clean Claude branch is retained at its original commit. The older Codex mechanics worktree has two pre-existing documentation edits and was left untouched.
- Four kits: Sword and Shield, Aether Staff, Marksman and Crusher. Six species: Bristleback, Moss Golem, Bogfrog, Gloomling, Emberwing and Sporeling.
- Current implemented loop: walkable Mossbrook NPC hub, forest combat, local roaming/chain encounters, Standard/Alpha/Elder tuning, quests/trials, loot, saved gear/essences/mastery, four weapon levels and reinforced armor.
- Architecture already includes dedicated authority/strict intents and separate trusted progression. Two/four process checks are real evidence of those components; a complete playable party/lobby/reconnect client is still missing. The ENet/DTLS experiment is a transport candidate, not a deployed co-op service.
- Later owner direction supersedes the initial design's tracking/gathering/expedition/flee requirements: emphasize fighting, loot, upgrading and repeating. Preserve the new last stand and town rather than restarting an old milestone.

## Baseline verified

`GODOT=/home/casparlzk/.local/bin/godot bash tools/check.sh` at the unchanged latest runtime: exit 0. 102 GDScript units, 90 Python art tests, all listed scene/UI/combat/world checks, clearing/forest/Alpha bots, saved forest rewards, two/four-client synchronization and six transactional store tests plus actual authority/relaunch/lost-ack recovery integration passed. This does not replace device testing.

## Reproduced defects and corrections

1. **Repeated navigation opens multiple hunts.** NEXT, Replay and Home all schedule deferred scene removal. A second successful action in the same frame could create another destination. One hunt then received `invalid_hunt` because the other already owned the profile's active record, leaving a playable scene unable to settle or leave. Shared departure now refuses a new transition once this scene is queued for removal. Failed writes do not queue removal, so they remain retryable.
2. **Roamer positions ignored scenery.** The generator checked ground boundaries with a fixed radius but ignored the shared rock/landmark footprints. Existing seed 3 placed a Golem inside the old tree; correction on its first physics ticks visibly moved it. Species is selected before candidate placement, and its actual radius must fit both ground and obstacles with a small clearance.
3. **Last stand had a hidden expiry.** The supposedly permanent last stand used a ten-minute rage deadline. It could calm and slow during a long hunt. Last stand is now an explicit rage condition with no timed expiry or calm event; ordinary timed rage retains its prior behavior.

## Regression evidence

- Before runtime changes, the new scene runner reported **22 failures** across rapid/repeated/mixed successful navigation.
- New units reported **33 failures**: four last-stand assertions and 29 generated-spawn overlaps over 32 seeds.
- After the minimal fixes: **105 unit tests, zero failures**; `tests/hunt_chain_stability.gd`, **zero failures**. Its nine navigation pairs exercise actual combat victory, persistent win/carve, destination count and ownership; no mocked navigation or player save is used.
- The previous failed-write navigation regression remains part of the full gate. New test scripts use unique temporary profiles and are included in normal CI checks.

## Delivery status

Version metadata: `0.35.1-loop2`, Android code 57. Full final checks/export, rendered inspection, independent fix review and publication are pending at this document's first commit. Artifact hash and publication evidence will be appended after those actions actually succeed.

The next core-mechanics priority is integrated party play and reconnect over a validated transport, preserving the now-playable solo loop. Physical Android controls/performance/heat and player feedback remain unrun here; no iPhone build is claimed without the Mac/Xcode toolchain. No changes to GX10 model serving, endpoints or infrastructure are part of this task.
