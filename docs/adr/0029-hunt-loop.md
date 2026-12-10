# ADR 0029: rare-fed upgrade ladder, roaming forest and last stand

Status: accepted under the owner's "continue and make it a complete and fun game" (2026-12-11) and the earlier agreed direction (kill, loot, upgrade, repeat; the fight comes to you; last stand instead of flee-to-nest).

**Upgrade ladder.** Rare materials were granted (pity, Alpha/Elder wins, Trials, the Trial quest) but no recipe spent them, and the ladder capped at weapon level 2 and three +12 HP armor pieces. New recipes, as data in content/progression_content.gd:
- weapon `_3` (+50%; 6 common, 3 part, 1 rare)
- weapon `_4` (+75%; 8/4/3)
- reinforced armor `<slot>_2` (+28 HP; 3/2/1)

Each one upgrades its own item through the existing `craft{recipe,source}`. No rule or operation changed, and no save migration is needed. Content version: `progression-3`.

**Roaming forest.** The simulation, authority and reward ledger stay one monster per hunt. Other monsters are client-side `MonsterSim`s stepped with no hunters, so they only graze and wander. They are presentation until engaged: not solid, not lockable, no shadows, tagged "roaming"/"next hunt", and steered away from the hunter while a fight is on.

After a win, NEXT does three things:
1. It settles the win and carve, as Hunt again does (`_prepare_departure`).
2. It starts a new hunt scene against the nearest roamer, at its position, unaware. The hunter stays where it stood.
3. It carries the other roamers over and generates one more.

Only species unlocked by RANK_GATES roam, and duplicates are allowed. A fresh forest visit's monster starts in the meadow near camp. Practice, the clearing and bots (no progression) are unchanged.

**Last stand.** In the open world, the first time a monster drops below `flee_at` (30%), it stays enraged until it falls instead of fleeing to its nest and healing. The old `_go_home` path remains but is no longer started.

Open: physical-device feel and performance, a chain reward or streak bonus (it would need a reward-rule change), and online co-op behaviour of roamers (client-only today).
