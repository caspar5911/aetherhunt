# Thornveil Barrow — first dungeon (RPG-05 local slice)

Owner goal (2026-12-13, to Claude Code): finish Codex's plan and keep making Aetherhunt a great Ragnarok-style game. ADR0030 already approved party dungeons with occasional bosses. RPG-05 is the next backlog item. This first slice is a **local, solo-playable dungeon** that reuses the field rules. The same simulation is built so the party authority can run it next, as the field went: local slice first, then the authority.

## Why this slice

Ragnarok's loop is: town → fields to level → a dungeon you are just strong enough for → a boss worth gathering a party for. Aetherhunt has the town, one field and levels 1–10, but nothing to grow *towards*. A dungeon gives levels a purpose (an entry gate), packs denser and tougher fights between bosses, and ends in a boss with a real reward. It reuses the authored monsters, the shared combat, the forest renderer (worlds are data) and the saved-reward ledger, so it is buildable without new art pipelines.

## Player experience

1. In Mossbrook, at adventurer level 3 or higher, **Enter Thornveil Barrow** appears beside Explore fields. Below level 3 it shows "Reach level 3".
2. The barrow is a linear chain of four areas: **Barrow Gate** (safe camp) → **Root Hall** → **Spore Gallery** → **Warden's Sanctum**.
3. Root Hall and Spore Gallery hold nine tougher ordinary monsters (Barrow variants of Bristleling, Brookfrog and Moss Sprout) that never respawn during the visit. Each defeat pays one common material and 20 XP, saved exactly once, as in the field.
4. Clearing every ordinary monster **wakes the Barrow Warden**, a Moss Golem with dungeon tuning, in the Sanctum. A banner and the target pointer lead you there.
5. Defeating the Warden clears the barrow. It pays the normal Moss Golem win rewards, plus a **dungeon bonus** of 60 XP and one guaranteed `moss_golem_rare`. Then the debrief offers a return to town.
6. Three faints end the visit as a failure. Kill rewards already saved are kept, as in the field.

## Rules (all numbers are first-playtest hypotheses)

- Barrow ordinary variants: the field variant's geometry (scale 0.55), but HP 140 instead of 100 and 45% of base damage instead of 35%. No parts rewards and no last stand.
- Warden: `Registry.monster("moss_golem","dungeon")`, the standard golem with HP ×0.8. It is created dormant (absent from opponents, not targetable, takes no damage) until every ordinary spawn is dead, then it spawns at the Sanctum centre.
- Party scaling is the same as the field: HP ×(1+0.7×(party−1)).
- Profile: a dungeon visit is an active hunt with `tier="dungeon"` and `species="moss_golem"`. `begin` requires adventure level ≥ 3 and no trial. `field_kill` accepts dungeon spawns (generation is always 1). `finish` with `won` applies the standard golem win, plus the dungeon bonus. `finish` with `failed` closes the visit with no boss rewards. No retroactive XP, and the operation identities already used for field kills (`owner:hunt:kill:spawn:generation`) are reused.
- Profile validation: dungeon hunts must keep `species=moss_golem`, no parts and no trial. Their spawn records must name existing dungeon spawns at generation 1.
- The client never grants kills or wins. The simulation's events drive the same queued progression adapter, with exact retries.

## Acceptance

- Pure tests: the spawn table is valid and reachable; the boss stays dormant until all ordinary monsters are dead; the visit cannot be won early; there is no respawn; win and fail results; party scaling.
- Progression tests: level gate, kills, win bonus, failure, retry/conflict, migration and validation, old profiles unaffected.
- A real scene test: from town to the dungeon, a scripted player clears the chambers, wakes and defeats the Warden, rewards are saved, then returns to town.
- Existing field/boss/party suites stay green. Inspect standard/wide/cutout renders, then the full gate, then export.
- Party dungeon play through the authority is the next slice. It is not claimed here.
