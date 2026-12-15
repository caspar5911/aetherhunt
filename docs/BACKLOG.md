# Backlog
IDs are stable. Status: ✅ done, 🔨 in progress, ⏳ next, 💤 later. Acceptance criteria are what "done" means; tests or
device checks prove them. Design details: docs/GDD.md (section 12 lists scope per phase).

## RPG direction (2026-12-12, ADR0030)

| ID | Deliverable | Acceptance | Status |
|---|---|---|---|
| RPG-13 | Field patrols that feed crafting | Six unique encounters per visit, guaranteed species parts and bonus XP, clear local/online HUD, atomic retry-safe rewards, actual Forge purchase and original-HP trusted co-op evidence | In progress 2026-12-15: ADR0032; 232 units, local save/Forge and two-client trusted patrol pass; full gate/review/export/release pending |
| RPG-01 | Persistent character growth | Legacy profiles migrate; field defeats grant20XP, boss wins40XP; exact retry and no boss-counter inflation; level2 specialization changes real stats | ✅ Corrected full gate/review and trusted lost-ACK proof |
| RPG-02 | Live ordinary-monster field | Six live enemies, shared combat/cooldowns, multi-target effects,30-second respawn, no per-defeat scene reset | ✅ Pure/scene/full gate plus terminal-order/geometry regressions |
| RPG-03 | Playable field milestone | Town entry, visible XP/loot, return/specialize/relaunch, save outage/recovery, layouts/render/export/review/verified APK | ✅ Released0.36.0-rpg1; signed APK, CI and independent public-download checksum match |
| RPG-04 | Party adventure bridge | Integrated authoritative1–4-player field client, prediction/interpolation, reconnect, trusted saved progress and measured transport | In progress: native controls/ready/rejoin and real2/4-client trusted rewards pass; online preparation done 2026-12-13 (prepare server, Online Forge from the party screen, join race fix); current impaired-transport acceptance, one solo+online character (owner decision) and phone evidence remain |
| RPG-05 | Party dungeon and boss loop | Bounded dungeon with party objective and boss, trusted outcomes and town return using RPG-04 | ✅ Done 2026-12-13: party barrow through the authority (DTLS, level gate, Warden, win, rewards saved in the real trusted store; reached from town's Party button); local Thornveil Barrow slice (level-3 gate, nine non-respawning Barrow monsters, Warden wakes on clear, saved kills/win bonus, town entry) — spec `superpowers/specs/2026-12-13-thornveil-barrow-dungeon-design.md`. Town return: by the owner's decision the online hunter is a separate character, and its rewards are spendable from Mossbrook's Online hunter entry and the party screen Released in v0.39.1-rpg4. |
| RPG-06 | Field snapshot state hardening | Reject unsupported creature states while accepting all legitimate simulation states | ✅ Enum/HP consistency regressions, corrected complete CI and verified0.37.0-rpg2 preview |
| RPG-07 | Silent transport recovery | Live blackhole reserves within7s, same trusted owner resumes, stale socket cannot control/suspend rebound actor, expiry closes scope | ✅ Real proxy RED→GREEN, corrected complete CI and verified0.37.0-rpg2 delivery |
| RPG-10 | Asynchronous trusted saves | Move trusted-store requests off the authority tick so a slow store never stalls combat | Accepted 2026-12-13: worker-thread store, per-connection redemption, busy joins, per-tick settlement; 0 late ticks with 30% of replies 150 ms late (was 170 ms and a failure); slow-store stage in tools/check.sh. See STATUS |
| RPG-11 | Monster cards | Ordinary defeats drop their species' card (4%, rolled from the defeat's operation id, so retries never re-roll); cards socket into crafted gear in preparation, one per item, kept through upgrades; effects apply with their item; old saves migrate | Done 2026-12-13: schema 5, Forge card list and Socket buttons, field drop banner and card gem; spec `superpowers/specs/2026-12-13-monster-cards-design.md`. Next: boss cards, online sockets Released in v0.39.0-rpg4. |
| RPG-12 | Ember Ridge, the second field | A level-4 field with its own monsters and spawn ids, a town entry, saved defeats gated by level, distinct look, online-capable | Done 2026-12-13: six Gloomkits/Cinderwings (160/150 HP, 0.45× damage, 30 XP, their species' cards at 4%), `level_gate` on saved ridge defeats below level 4, town Ridge button, ashen terrain/foliage tint, authority refuses an under-level join (`level_gate`) and saves ridge defeats in the trusted store (`test_party_barrow.py --ridge`); `ridge_adventure` scene and `test_ember_ridge.gd`. Also: field nameplate declutter and the Forge card album Released in v0.39.0-rpg4. |
| RPG-09 | Buffered skill taps | A skill tapped during another move plays next or reports a busy refusal; never vanishes silently (found by the RPG-08 action measurement) | Done in 0.38.0-rpg3: aim kept, superseded/busy refusals, unit tests and measurement resolution |
| RPG-08 | Integrated protected party transport | Verified DTLS/native controls/current payload, exact action recovery/aim, trusted lifecycle/rewards and measured real action processing≤150ms p95 at100ms/2% loss | Accepted for the development preview in 0.38.0-rpg3: 100ms/2% loss action p95 78-101ms, no stalls, every action exact and exactly once; 200ms RTT exact but fails the stall criterion; CPU-load disconnect fixed (time-based peer budget, bounded resends). Remaining: public hosting, party refusal feedback |

## Current takeover priorities (2026-12-11)

Historical phase rows below remain for traceability; they are not a current implementation inventory. The owner asked Codex to take over the latest `claude/hunt-loop` source and continue checked milestone releases.

| ID | Deliverable | Acceptance | Status |
|---|---|---|---|
| HL-01 | Safe repeated hunt navigation | Rapid and mixed NEXT/Replay/Home actions produce one destination and one active saved hunt; failed-write retries still work | ✅ Full local gate, clean-runner CI and independent review passed |
| HL-02 | Legal roamer starting positions | All six species fit the ground and clear shared rocks/landmarks before their first tick | ✅ 64 generated entries over 32 seeds plus full gate/review |
| HL-03 | Last stand lasts until defeat | Long hunts keep last-stand rage/speed and never emit calm; ordinary rage still ends | ✅ Full local gate, clean-runner CI and independent review passed |
| HL-04 | Takeover patch release | Full checks/export, independent review, signed APK and downloaded checksum, CI and truthful prerelease | ✅ Published v0.35.1-loop2; tag, server digests and independent public download/checksum verified |
| COOP-01 | Integrated authoritative party client | Session/lobby, server-owned state, prediction/reconciliation, safe reconnect and trusted progression in the playable app; repeat impaired transport tests | Next core-mechanics priority; current standalone probes are not completion |
| DEVICE-01 | Physical-phone acceptance | Install/touch/readability, sustained frame times and heat, repeat-hunt feedback on the actual Android device | Still pending device access |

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

The owner confirmed this priority and the party/open-map structure, then delegated independent implementation (“can you do everything on your own first”; “resume”). Scope is in `superpowers/specs/2026-12-01-mechanics-foundation-design.md`, execution in the matching implementation plan. Original phase IDs remain for history. The existing P1 phone gate is still unrun.

| ID | Deliverable | Dependencies and acceptance | Status |
|---|---|---|---|
| MF-00 | Reviewed foundation specification | Existing GDD/source audit; bounded scope and implementation choices delegated by owner; record builder decisions | Authorized |
| MF-00A | Early two-client authority proof | MF-00; existing kit/monster, server-owned movement/collision/cooldowns/damage, intent/snapshot contracts, background-input reset and preliminary transport measurement | Complete through c77ca0e; independent review approved |
| MF-01 | Reusable combat and content contracts | MF-00A contracts; retain P1 regressions; implement behavior families exercised by Staff/Golem; separate shared templates from instance state | Complete a5b7e91; independent review approved |
| MF-01R | Playable combat preview release | MF-01; selectable kits/species, correct touch aiming/labels, greybox effect views, checked signed Android APK and GitHub prerelease | Complete; v0.2.0-mf1 published, remote APK digest verified |
| MF-02 | Durable progression loop | MF-00A/MF-01 contracts; one playable hunt-to-reward-to-craft/equip/essence loop; save/reload and retry/commit-failure checks; no duplicate grants or free-heal/stat drift | In progress; Task 3 |
| MF-03 | Freely explorable greybox map and hub | MF-01/MF-02; connected areas, tracking, hunt/expedition, preparation interactions; separated party exploration preserves collision and monster state | Proposed |
| MF-04 | Complete 1–4-player party play and content proof | MF-00A/MF-02/MF-03; verified identity boundary, lobby, revive/Surge, reconnect and four-process network tests; definitions-only variant proves reuse | Proposed |
| MF-05 | Native mechanics acceptance | MF-03/MF-04; reproducible APK, rendered checks and actual phone touch/performance tests; owner judges the complete loop | Proposed; device gate remains open |

Finished art, large object/monster rosters, shared public town and MMO population are later work. Passing local automated checks does not by itself complete MF-05.

## ART-01 Forest and character presentation
- Dependencies: current cartoon model integration.
- Scope: procedural ground variation, instanced undergrowth, readable clearing landmarks, character material polish.
- Acceptance: actual rendered captures inspected, full check and Android debug export, unchanged combat geometry.
- Status: implemented; final verification in ART_PASS_REPORT.md. Next: bespoke hero/monster silhouettes, authored terrain transitions, improved combat animation and physical Android comparison.

## ART-02 Aether forest redesign
- Scope: hunter costume and both weapons; Bristleback tusks/muzzle/crest; original stone/crystal Golem; blended clearing/forest terrain and mud; broadleaf trees, ferns, camp/nest/waystones; home portraits/theme, HUD/ability symbols; crescent hit trails and translucent rune spell fields.
- Acceptance: actual rendered captures in Compatibility and Mobile Vulkan; model animation/part-break/armor-regrowth and staff source-scale regression; full check/export and signed Android preview.
- Status: implementation and review complete; completed combined validation/report at GRAPHICS_REDESIGN_REPORT.md. No physical Android performance claim. Future art iteration follows owner playtest feedback.

## Quality goal (owner authorized continuous implementation)
| ID | Deliverable | Acceptance | Status |
|---|---|---|---|
| Q-01 | Player comfort and impact feedback | Persist separate preferences, safely pause/release input, smooth bounded shake, reduced damage/victory flashes; reviewed worker code, actual scene/render checks, signed preview | Published v0.18.0-quality1; downloaded APK hash verified |
| Q-02 | Representative original monster craft | Quadruped Bristleback silhouette, readable anatomy and breakable parts, animation aligned with combat, rendered inspection and gameplay contracts | Published v0.18.1-quality2; downloaded APK hash verified |
| Q-03 | Target-device acceptance | POCO F9 Ultra installation/touch, frame times, 20-minute heat session and repeat-hunt player feedback | Pending physical device |

## Q-04 Emerald Forest craft
- Regional ground and walk-boundary treatment, paired fern fronds, batched licensed broadleaf trees, original camp/ruin/tree/spring/nest landmarks.
- Authored islands use shared component footprints; real physics and authority agree, visually empty ground remains free. Roaming rejects blocked goals and cached obstacle-aware movement reaches legal destinations around landmarks. View-aware cutaway keeps the hunter visible behind tall scenery.
- Actual front/rear/whole-map captures and fresh review completed; final full checks/export and APK signature passed. Publication is recorded in FOREST_CRAFT_REPORT.md and STATUS.md.
- The map remains part of the ongoing quality goal. Next craft priority: hunter/weapon motion and first-hunt presentation, with native POCO testing still pending.

## Q-05 Hunter and weapon motion craft
- Original role weapons and full-body attack/guard/cast/weapon-ready locomotion, actual contact-tick sampling and visible hit-stop.
- Actual imported-skeleton/geometry and all-four-kit scene checks pass; review caught and regression-fixed terminal recovery. Published v0.19.0-quality4, downloaded APK hash verified; final full export/publication is recorded in HUNTER_MOTION_CRAFT_REPORT.md.
- Further character identity/material artistry, distinct Staff/Marksman chain stages and physical POCO testing remain open.

## Q-06 Hunt debrief and upgrade loop
- Structured truthful reward cards, actual focused buttons, settled-save/collection status and direct upgrade route with preserved weapon context.
- Actual per-kit win/craft/equip/persistence, failed finish/carve retry, early departure bonus, mouse/touch replay, practice isolation and size/focus checks pass. All six existing monsters' materials support upgrade suggestions.
- Published v0.19.1-quality5 with downloaded APK hash verified; final full check/export/review and preview artifact evidence: HUNT_DEBRIEF_REPORT.md. Physical POCO/user acceptance still pending.

## Q-07 Hunter equipment craft
- Original fitted plate profiles, arm-wrapped shoulder layers, kit-specific split garments and shared albedo/ORM atlas, preserving the recorded CC0 body/rig and all contact motion.
- Actual skin/material/UV/winding/geometry budgets and grip checks pass; 11,760 sampled world bone transforms preserved exactly. Front/rear/lifecycle/gameplay captures inspected; regenerated portraits.
- Published v0.20.0-quality6 with downloaded APK hash verified; final full check/export/review/artifact record: HUNTER_EQUIPMENT_REPORT.md. More distinctive face/anatomy/surface artistry, combat-camera readability and target-device/player evidence remain open.

## Q-08 Combat framing
- Fit current posed heads/feet/outer bounds with fixed input orientation, source-hashed offline bind boxes, viewport-aware fitting, smooth follow/fade, teleport reset and visible-coach clearance.
- Actual attachments corrected to metre scale; default/ranged/posed/moving/forest-edge/zoom checks pass. Render ground expanded only; collision/authority unchanged.
- Full check/export/review/artifact evidence: COMBAT_FRAMING_REPORT.md. Native POCO and real-player acceptance remain pending; faces/anatomy/material and other monster/world artistry continue.

## Q-09 Monster material identity
- Replace blanket colour on four monsters with semantic organic/eye/horn/prop palettes and roughness; tier tint body only, protected eye contrast through feedback.
- Preserve authored boar/golem source channels, geometry, rigs, motion, framing metadata and simulation. Actual18 species/tier scenes, source/texture/instance isolation and feedback/break checks pass.
- Published v0.21.1-quality8 with downloaded APK hash verified; full check/export/render/review evidence: MONSTER_MATERIAL_REPORT.md. Further original anatomy/textures and physical POCO/player evidence remain open.

## Q-10 Emberwing authored surfaces
- Original offline scales/dorsal/wing/scute albedo and varied organic roughness over the recorded model. UV-only unwrap, source-hashed cache and exact remap preserve rig/skin/motion/geometry.
- Source/vertex/UV/seam/channel/clean-build/mip and1472 imported bone-pose checks pass after reproduced failures. Actual renders, review fixes and final full check/export passed; published v0.22.0-quality9 with downloaded APK checksum verified: EMBERWING_SURFACE_REPORT.md.
- Increased UV seam vertices and two1024-square texture maps are explicit costs; native POCO performance/heat and art acceptance remain unmeasured. Original anatomy and broader world/monster artistry continue.

## Q-11 Combat interface craft
-19 original weapon/ability SVG glyphs, measured two-row labels, kit/shield/Resolve/faint identity, truthful party-max boss HP and breakable-part progress/broken/regrowth feedback.
- Input targets and gestures preserved. Returning head guard clears new header; all4-kit/aspect/state checks and original420+120 returning motion checks pass. Actual normal/wide/state captures and fresh review complete; final full check/export passed.
- Published v0.23.0-quality10 with signed/download-checksum-verified APK; evidence in COMBAT_INTERFACE_REPORT.md. Native cutout/readability/touch/performance/heat and real-player acceptance remain pending, with original art craft continuing.

## Q-12 Hunt usable-screen integration
- Pure physical window/safe-area mapping, mobile adapter and shared hunt bounds; transformed touches/aim/cancel and geometry-change gameplay reset, matching camera/head/foot/pointer regions.
- Forest caption separated from part row; modal content reflow settles within usable area. New mapping/input/4320-tick posed camera/modal tests pass after reproduced failures; independent review complete.
- Published v0.23.1-quality11 with full check/export, signature and downloaded APK checksum verified: HUNT_SAFE_AREA_REPORT.md. POCO unavailable now; native boundary/feel/performance/heat, launcher-wide safe layout and broader original craft remain open.

## Q-13 Moss Golem surfaces
- Original baked slate fracture/strata/lichen and moss grain, preserving existing crystal/core cues and all source triangle/skin/animation data. Same triangle/surface budget; UV vertices3546 to3812 and shared1024-square albedo/ORM pair.
- Shared UV-only pipeline retains exact shipped Emberwing output. Source-hash/attribute/crystal/channel/seam/determinism and actual2408-pose/imported-mip/plate/core/regrowth checks pass; fresh review/full build/export passed; v0.24.0-quality12 signed preview published and downloaded checksum verified. See MOSS_GOLEM_SURFACE_REPORT.md. Native POCO/player acceptance and broader art remain open.

## Q-14 Encounter ground presentation
- Original gold brackets replace raised target torus; full static source warning footprint/boundary, continuous progress, one source-shaped surface and stable cached local mesh. Existing shape/dimension/target/timing/lifecycle contracts preserved; no simulation/authority changes.
- Actual all-species attacks,38304 transformed vertices/triangle interiors, independent occupancy probes, broken radius, moving targets, cross-heading reuse, cancellation and shader/material checks pass; standard/wide/Mobile/Compatibility renders inspected; fresh review clear. Final full build/export and APK signature passed; v0.25.0-quality13 preview published and downloaded checksum verified: GROUND_INDICATORS_REPORT.md. Native POCO/player acceptance remain open.

## Q-15 Terrain surface craft
- Original seamless moss, soil and leaf-litter data with height-derived shallow world normals, shared by clearing/forest materials. Existing region/path/boundary masks and all physical geometry/authority preserved. Two 512-square data maps, two shader samples, explicit costs; no FPS claim.
- Periodicity, seams, channel/normal/storage and clean-rebake checks pass; actual imported mip/size checks and default/wide/far/forest/warning renders inspected. Fresh review and matched-renderer QA correction complete; full build/export/signature passed, v0.26.0-quality14 preview published with downloaded checksum verified: TERRAIN_SURFACES_REPORT.md. POCO unavailable; native and human acceptance remain open.

## Q-16 Hunt preparation presentation
- Deliberate Loadout/Target/Forge/Quests pages, selected-kit 3D showcase, larger art and fixed truthful hunt summary/actions. Isolated preview/no gameplay processing, shared safe bounds and responsive columns/preview folding. Existing progression/actions/gates preserved.
- Actual four-kit signals, five layouts/all pages, recovery/save/gate states, real Forge button craft/equip/persistence and modal directional/Tab focus checks pass; new render family inspected and fresh review fix completed. Final full build/export/signature passed; v0.27.0-quality15 preview published with downloaded checksum verified: HUNT_PREPARATION_REPORT.md. POCO unavailable; native feel/FPS/heat and wider quality/player/art gates stay open.

## Q-17 Crafted equipment identity
- Owned equipped recipe IDs now drive four independent visual slots across all kits and six families; original dye maps and bounded head trophies, per-instance source-preserving overrides, real Forge preview refresh and saved-hunt application. Protocol5 server snapshots carry strict per-actor gear; no client cosmetic fields or live deployment.
- Original GLB BIN/triangles/attributes/rig/animation remain; material index split runs in production builder. Exact preservation/idempotence, palette/import, descriptor/forgery/distinct-profile authority, pose/frame/feedback/isolation/main-startup/Forge checks pass. Fresh review clear; full check/export and APK signature passed; v0.28.0-quality16 preview published and downloaded APK checksum verified. See CRAFTED_GEAR_REPORT.md. Bespoke full-set armour anatomy, co-op UI and native POCO/player acceptance remain open.

## Q-18 Original hunter heads
- Original authored face/hair/head trim over unchanged body/Head rig and combat motion; four silhouettes and actual face landmarks, no overlapping old head. Continuous fitted beard and source-colour matching. Source facial palette batches to one vertex-colour surface with explicit runtime material support.
- Geometry/area/winding/normals/skin, posed head-to-bone bounds, semantic existing motion/non-head mesh/skin/UV contracts and actual rendering/gear/portrait/framing checks pass. Full check/export and APK signature passed; review-root defect reproduced/fixed and independent recheck clear; corrected full export/signature passed; v0.29.0-quality17 preview published and downloaded APK SHA verified. See HUNTER_HEAD_CRAFT_REPORT.md. Full-body art, facial animation, native phone/player and broader quality gates remain open.

## Q-19 Vanguard full-body visual target
- Original layered ivory/jade armour, split coat, leather gloves, fitted legs/boots, tapered low sword and pointed-oval shield with mounted rear grip. One built-in generated development concept outside the game, exact prompt recorded. Actual original Blender geometry evaluated independently.
- Scoped git-baseline preservation and dense imported normals/pose/grip/ground checks pass; fresh review attachment defect reproduced/fixed and re-review clear. Final full check/export and v2/v3 APK signature passed; v0.30.0-quality18 preview published with downloaded APK SHA verified; see VANGUARD_VISUAL_TARGET_REPORT.md. Other body kits, more authored surface/anatomy polish, full world/monster quality, native POCO and human-player gates remain open.

## Q-20 Bristleback surfaces and crest attachment
- Source-position hide/fur/muzzle/ivory/bristle/hoof colour/roughness with shared1024 pair; original rig/body/tusks/eyes/skin/motion retained. Only14 crest POSITION/NORMAL streams are fitted to actual torso, all63 root points embedded. Original raw source stays exact.
- Missing-source UV gap reproduced/fixed; previous surfaced assets rebuild identically. Corrected full check/export/signature pass (96 units,74 art checks plus runtime/bots/network/progression). Actual stage and practice forest Mobile/Compatibility views inspected. Independent scoped review clear after screenshot dimension guards/rerender verification; v0.31.0-quality19 preview published and downloaded APK SHA verified; PR25 remains draft. See BRISTLEBACK_SURFACE_REPORT.md. Native/player/full commercial/coarse geometry/pattern polish remain open.

## Q-21 Trusted acknowledgement verification
- Correct immediate-ack timing assumption using bounded real-authority settlement, deterministic committed-but-unacknowledged victory and independent durable-write evidence; preserve all production timeouts/security/reward/idempotence logic.
- Full real-process progression passes; permanently suppressedACK remains a failing deadline; focused review clear. Local full check/export/signature and clean-runner GitHub CI passed; v0.31.1-quality19/code52 patch published and independently downloaded SHA verified; PR26 remains draft. See TRUSTED_SETTLEMENT_CHECK_REPORT.md.

## Q-22 Original forest landmark family
- Implemented: curved broken masonry, contained recessed spring, continuous old tree/crown/roots, hollow splintered nest stump/endgrain and original draped camp beacon. Existing shared world/layout rules unchanged; original mipmapped material family and preserved cutaway channels.
- Geometry/material/collision/rebuild/actual renderer checks, corrected independent review and full local check/export/signature pass. Source562b625/draftPR27; clean-runner CI and v0.32.0-quality20 preview passed with downloaded APK SHA verified. Phone/player/full world/commercial gates remain open. See FOREST_LANDMARK_ART_REPORT.md.

## Q-23 Aether Staff full-body target
- Implemented under final verification: original continuous fitted tunic/sleeves, layered ivory mantle, split lined tails, leather details/lower body and connected asymmetric crescent staff, preserving source hands/head/rig and other kit exports. Original generated reference outside runtime.
- Source-linked preservation,3133imported poses,4948covered garment rays, actual renderer/integrated views and corrected independent re-review pass. Current cache/portrait/provenance updated; corrected full check/export/signature passed96unit/90art plus integrations; Clean-runner CI passed; v0.33.0-quality21/code54 development preview published and independent public-download APK SHA256 verified. Native/player/full-roster/commercial gates remain open. See STAFF_VISUAL_TARGET_REPORT.md.
