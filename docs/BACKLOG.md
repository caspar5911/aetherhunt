# Backlog
IDs are stable. Status: ✅ done, 🔨 in progress, ⏳ next, 💤 later. Acceptance criteria are what "done" means; tests or
device checks prove them. Design details: docs/GDD.md (section 12 lists scope per phase).

## P0 Foundation
| ID | Task | Acceptance criteria | Status |
|---|---|---|---|
| P0-01 | Pin and install the toolchain | Godot, templates, JDK, SDK verified by checksum; versions and commands in TOOLCHAIN.md | ✅ |
| P0-02 | Godot project and layout | `game/` imports headless with no errors; layout as MASTER_PLAN §13 | ✅ |
| P0-03 | Input layer | keys, gamepad and touch map to the same intents; release_all on focus loss; covered by smoke test | ✅ |
| P0-04 | Touch controls | floating joystick + MOBA button arc, multi-touch, all buttons on screen at 16:9 | ✅ (device feel: P0-09) |
| P0-05 | Hunter movement and dodge | camera-relative move, facing, 2 dodge charges with i-frames and recharge; smoke-tested | ✅ |
| P0-06 | Hunt camera and lock-on | follow, zoom, lock-on frames hunter and monster, toggles off; smoke-tested | ✅ (replaced by P1-11) |
| P0-07 | Greybox clearing | seeded clearing, boundary holds in all directions; smoke-tested | ✅ |
| P0-08 | Tests and CI | unit runner + smoke test pass headless; GitHub Actions runs them | ✅ |
| P0-09 | Device check | the debug APK installs and runs on the owner's Android phone; touch feels right; FPS noted | ⏳ owner |
| P0-10 | Renderer decision | Mobile vs Compatibility measured on device (FPS, heat) and recorded in ADR 0002 | ⏳ with P0-09 |

## P1 Big-monster slice (Sword and Shield vs the Bristleback)
| ID | Task | Acceptance criteria | Status |
|---|---|---|---|
| P1-01 | Combat simulation core | pure rules for HP, hit zones, part damage and breaks, stagger, rage, cooldowns; unit-tested | ✅ |
| P1-02 | Bristleback brain | data-driven states (idle, notice, approach, telegraph, attack, recover, rage, exhausted); deterministic with a seed | ✅ |
| P1-03 | Bristleback attacks | Charge (hoof scrape tell), Tusk Sweep, Stomp; telegraph shapes on the ground; recovery windows | ✅ |
| P1-04 | Sword and Shield kit | 3-hit chain, Cleave, Shield Charge, hold Guard, perfect guard + Resolve | ✅ |
| P1-05 | Hit feedback | hit-stop, sparks, numbers, part-break burst, screen shake (setting) | ✅ |
| P1-06 | Downed and revive | downed at 0 HP, back to camp after 15 s solo; 3 faints end the hunt | ✅ |
| P1-07 | Hunt flow | start, win (monster down) and lose screens; restart | ✅ |
| P1-08 | Bot playtest | careless bot must lose, skilled bot must win, through the input layer only; no stuck states; fight length, faints and hits per attack logged | ✅ (5 seeds; 1 in CI) |
| P1-09 | Ultimate: Bulwark Slam | charges from hits and perfect defenses; aimed leap, area stagger and five-second shield; cancel, lifecycle and collision regressions | ✅ implementation; physical feel covered by P1-10 |
| P1-11 | MOBA controls (owner feedback) | auto-target (no LOCK), fixed camera, hold ATTACK walks in and keeps swinging, drag-to-aim skills with a ground indicator from the real hitbox, ✕ cancel spends nothing, thumb-sized buttons that never overlap; smoke + bots | ✅ |
| P1-10 | Playtest gate | 3–5 testers on a physical phone want to fight again | ⏳ owner |

## P2 and later (summaries)
P2: town hub, Emerald Forest open map, tracking, Moss Golem and Ember Drake, wildlife, statuses, crafting, essences,
monster book, hunter rank. P3: headless hunt server and transport spike. P4: co-op alpha with the Staff and Bow.
See MASTER_PLAN §12 for gates.

## Mechanics-first foundation (owner direction, ADR 0005)

The owner confirmed this priority and the party/open-map structure. The concrete scope below is proposed in `superpowers/specs/2026-12-01-mechanics-foundation-design.md`; product-code implementation awaits review of that written specification. Original phase IDs remain for history. The existing P1 phone gate is still unrun.

| ID | Deliverable | Dependencies and acceptance | Status |
|---|---|---|---|
| MF-00 | Reviewed foundation specification | Existing GDD/source audit; owner reviews scope and proposed mechanics clarifications; record builder questions | In review |
| MF-01 | Reusable combat and content contracts | MF-00; retain P1 regressions; Staff/Golem prove distinct supported behaviors through common rules and validated definitions | Proposed |
| MF-02 | Durable progression loop | MF-00 and MF-01 contracts; verified rewards, craft/equip, one essence slot, rank/mastery/book, no duplicate/lost transactions across retry/restart | Proposed |
| MF-03 | Freely explorable greybox map and hub | MF-01/MF-02; connected areas, tracking, hunt/expedition, preparation interactions; repeat a full save/resume loop | Proposed |
| MF-04 | Authoritative 1–4-player party play | MF-01/MF-02 contracts; server-owned movement/combat/progress, lobby, revive/Surge, reconnect and two/four-process validation plus measured network criteria | Proposed |
| MF-05 | Native mechanics acceptance | MF-03/MF-04; reproducible APK, rendered checks and actual phone touch/performance tests; owner judges the complete loop | Proposed; device gate remains open |

Finished art, large object/monster rosters, shared public town and MMO population are later work. Passing local automated checks does not by itself complete MF-05.
