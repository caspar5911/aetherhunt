# ADR0032 — Field patrols that feed crafting

2026-12-15, builder decision within ADR0030 and the owner's request to continue and make the game fun.

Ordinary field kills currently grant common materials, while every base recipe needs a part. Add a bounded patrol to each field visit: defeat each of its six authored encounters at least once. Repeated kills of one respawn do not advance the patrol. Completion grants one part from each species present plus 60 bonus XP in Emerald Forest or 90 in Ember Ridge. Ordinary drops and card odds stay unchanged. A fresh visit offers a fresh patrol; departure/failure keeps committed rewards but ends that visit's unfinished patrol.

The existing saved hunt nodes already record defeated encounters. Compute completion from those nodes, atomically alongside the final defeat; no claim action, client-reported completion, clock, new profile field or save migration. The shared reducer applies the same rewards for local and trusted online characters. Barrow keeps its own clear objective and rewards.

Show progress, the reward and a nearest unfinished encounter hint in the local HUD and online party view. Hints use live positions and names; they are straight-line guidance, not a claim of a traversable route. Existing fixed camera and manual controls remain. Completion feedback follows a saved receipt locally; online combat progress comes from authoritative snapshots and save status remains explicit.

Balance hypothesis: a forest circuit yields 180 XP and enough materials for one base piece from each of its three species. This makes an early return to the Forge useful, without requiring a boss win. It is not evidence that players find the game fun; phone playtesting remains outstanding.

Spec and plan: `../superpowers/plans/2026-12-15-field-patrols.md`.
