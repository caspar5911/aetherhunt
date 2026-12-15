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

Full gate, review, APK verification, CI and published asset: pending final delivery checks. No main merge, public game host, phone test or comparative-quality claim.
