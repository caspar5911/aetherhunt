# Aether forest graphics redesign

Goal: redesign all visible graphics in the current playable slice: hunter and both weapon presentations, both monsters, training clearing and forest, home screen, HUD, controls and combat feedback. This is an original cartoon fantasy game; Mobile Legends informs readability and finish, not copied assets.

Owner delegated routine creative/implementation choices previously and requested this redesign after clarifying the initial pass was insufficient. Proceed without another design approval loop. Keep Godot 4.7.2, fixed camera, simulation, rewards, touch hit targets and animations. No paid assets/services or public deployment.

Art direction: jade/celadon woodland, slate-violet shadow, ivory/gold hero armor, cyan aether gems, ochre/ivory Bristleback, moss/slate crystalline Golem. Layered organic canopies, worn ancient stone, paths blended into ground rather than floating polygons. Quiet combat ground, denser edge dressing. Hero and monster shape changes must remain legible at actual camera scale.

1. Author reproducible Blender model redesign using the licensed CC0 rigs/animations, original armor/tusks/stone shells, consistent materials; export GLB, import and inspect both weapons and monsters in multiple animation states.
2. Replace flat ground/path overlays with one world-space terrain material derived from actual map routes; redesign scenery, camp, nest, forest and clearing while preserving collisions. Batch repeated decor.
3. Redesign HUD/control art with original symbols and dark teal/gold framing while preserving labels, touch regions and cooldown feedback; improve home screen previews and shared theme. Polish visual combat effects without changing outcomes.
4. Render game/menu/state captures and inspect; run tools/check.sh --export, validate signature/hash; document actual evidence, device limits and asset provenance.

Acceptance: every listed visual area receives concrete changes; models animated without detached geometry; terrain/warnings readable; full checks succeed; honest screenshots and local APK delivered. No claim of matching a commercial art team's quality or physical phone performance without evidence.

Integration ruling: discovered newer gameplay on claude/feel-study (87385d4/v0.16.1-mf30) during release audit. Merged that history into the art branch, retained all six species/four kits/Trials/quests/audio/nature content and diorama. Presentation conflicts resolved; no differences in simulation/content/network/services against that baseline. Updated preview to0.17.0-art1/code32. Expanded portraits to all ten selections and pinned HUNT footer around scrollable content. Revalidated integrated81-test game plus art regressions.
