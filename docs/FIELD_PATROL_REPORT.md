# Field patrol milestone — 2026-12-15

Branch `codex/field-patrol`, based on clean handoff46d97ac and released0.39.1-rpg4. Design/acceptance: ADR0032 and `superpowers/plans/2026-12-15-field-patrols.md`.

## Player change

Each field visit has a patrol: defeat each of its six encounters at least once, in any order. Repeated respawns count once. Emerald Forest pays60 bonusXP and one Bristleback/Bogfrog/Sporeling part; Ember Ridge pays90 bonusXP and one Gloomling/Emberwing part. Ordinary drops/card odds stay the same. Six forest defeats yield180XP and the materials for a base crafted piece from each species. Return to the Forge to choose what to craft; a new visit starts a fresh patrol. Leaving/failure keeps earned rewards and ends unfinished visit progress.

The HUD shows six progress pips, rewards and the nearest unfinished live encounter's name/distance/bearing. Bearings are straight-line guidance, not navigation around scenery. Local completion is shown after its saved receipt. Online objective state comes from authority snapshots and online save status stays visible. The Barrow keeps its Warden objective. Ridge's old hardcoded +20 banner now shows its30XP reward.

## Verification

- Reward RED→GREEN: baseline232 units/14 patrol failures, implementation232/0. Covers arbitrary kill order, repeated generations, no early reward, exact final-kill replay, another visit, independent field progress and dungeon exclusion. Existing schema5 remains valid; content compatibility version changes to progression-7-patrols.
- `patrol_adventure`: actual town action, six original100HP monsters defeated through held attack (fixture positions hunter beside each encounter), no per-kill modal, blocked final write retains five saved encounters, identical retry saves180XP/three parts, then actual Forge craft/equip and process-style file reload with zero boss wins. This is a Controls-driven scene check, not a human exploration playtest.
- `tools/test_field_patrol.py`: independent real certificate-verified DTLS authority, trusted SQLite service and two native screens; actual stick walking/held attacks against six170HP party-scaled monsters (no HP reduction). Both HUDs reach6/6; savedXP[180,180], three parts each; exact final-kill Store replay returns the same receipt/profile.
- Party scene: authority snapshots, missing death followed by generation2, world/session reset, error/rejoin hiding and cutout-safe geometry. Ridge banner regression fails with the old+20 text. Layout fixtures at1280×720,1706×720 with insets and800×450 with insets, including ability-overlap assertions. Rendering uses WSLg/Mesa llvmpipe; fixture captures are not combat or phone performance evidence.

## Delivery evidence

Published [v0.40.0-rpg5](https://github.com/caspar5911/aetherhunt/releases/tag/v0.40.0-rpg5) from `7115bc973a79e44c20ffec40d50efbaf539c547f`. Android code63, 48,040,810bytes, v2/v3, certificate SHA256 `c7f17a379696decf142ded54574d4d6b6d4405aa9d7620da3ac099c2e5713219`, arm64/min24/target36. APK SHA256 `c5c673b940272fce0eaf49cc03ed9b6241b7ea29d43f308a40fd8b4aa6cab50b`; GitHub digest/size, tag source and independently downloaded bytes verified. Full uninterrupted exact-source CI49488678594 / job152349630389 success; its log includes both new patrol tests and all checks passed. Actual exported Web PCK smoke tests instantiate town, forest, level-ready Ridge and Barrow for180frames each, checking that they remain in the expected world rather than silently falling back to town.

Local original/full and corrected/full runs encountered different pre-combat admission timeouts during host stalls/memory pressure. Retained evidence: party-session-failures/1797318959620183928 and party-liveness-failures/1797320466784582030 under build/verification; logs patrol-full-gate.log and patrol-full-gate-final.log. A second original-source rerun was intentionally stopped after review found a source fix was needed (patrol-full-gate-rerun.log); it is not a pass. The corrected full prefix passed through2/4 WSS lifecycle; the exact unchanged tools/check.sh suffix from failed WSS liveness through every remaining stage and exports passed (patrol-resumed-gate.log). Uninterrupted local-load acceptance is not claimed; no timeouts/gates or transport code were changed. The full uninterrupted final-source CI passed independently.

## Independent review and deferred presentation issues

One fresh read-only whole-branch review of46d97ac..3672e46, followed by one fix pass7115bc9. Important Cancel obstruction reproduced at all3 layouts with actual held touch; hiding informational panels during aim passes, cancellation spends no cooldown and panels restore. Online completion's wrong-character Forge direction was regraded Important and reproduced at all3 party sizes; it now says Online hunter. Corrected focused/rendered gates and full CI pass; no re-review or fresh approval is claimed.

Deferred minors: XP feedback shows nominal amounts near/at4500XP; the nearest combat-target arrow may disagree with patrol guidance after a respawn; online encounter completion/nominal rewards can precede persisted status on independent channels, especially compact/development views. Review found no duplicate or lost reward path. Physical feel/performance/enjoyment and the underlying host-stall cause remain unverified. No new external assets, dependencies, paid infrastructure, public game host or main merge.

## Rulings retained for handoff


- Ruling: retain this plan's private workspace as handoff evidence — owner asked to check where previous agents stopped; deletion would discard useful recovery notes — cost is a small ignored scratch directory.
- Ruling: implement and publish the bounded milestone under the owner's standing autonomous-work/release authorization — no repeated confirmation is needed for the same already-authorized release workflow — cost if wrong is an unwanted prerelease, not a main merge or public game server.
- Ruling: start the independent source review after uninterrupted exact-source CI passes, while the local export gate finishes — release still waits for its signature/package checks — cost is that initial source review does not include final APK evidence.
- Final: Ruling: phone feel/performance/enjoyment remain unverified — adb currently lists no device, and scripted checks cannot establish human enjoyment — cost is an outstanding physical playtest gate.
- Final: Ruling: retain the host-stall limitation instead of speculatively rewriting unchanged transport — observed4889ms waits/empty startup log and pressure, independent full CI passes — cost is that severe host stalls can still interrupt co-op admission.
- Final: Ruling: signing/package checks remain a separate release gate — verify the final APK before publishing rather than claiming a source review covers binaries — cost if missed is an incompatible or broken download.
- Ruling: resume local checks at the failed stage using the exact unchanged check.sh suffix, while requiring a full uninterrupted final-source CI pass and checked local exports — repeated green-prefix runs consume resources without diagnosing host starvation — cost is no uninterrupted local acceptance under severe host stalls.
