# Emerald Forest craft milestone - 0.18.2-quality3

The normal HUNT map now has a warm paved camp with a solid canvas shelter, a meadow ruin, old grove tree, hollow spring ruin and rooted nest stump. Regional grass/earth colors and leaf-bed boundaries derive from the shared area/path shape. The old nest floor disc and raised fake mounds are removed; paired fern leaflets replace star blades. Recorded CC0 broadleaf models replace the spherical forest crowns in batched MultiMeshes. Original low stone/wood/rune geometry is authored in source.

## Gameplay and view correctness
Shelter and landmark component footprints are shared world definitions used by both authority and physical cylinders. The empty approach in front of the grove tree remains passable; each main monster-size route remains connected. A whole-island blocker was replaced after review because it blocked empty ground.

Roaming now rejects destinations inside scenery. The old direction-only waypoint behavior stalled on valid goals behind the tree; a pure cached obstacle-aware grid now produces verified detours. All six species reach goals from all four directions with real swept movement (the initial two-species regression was extended after the full suite and independently rerun). A fresh reviewer independently checked the original reproducer and 85 additional legal routes across three body radii.

Rear-view captures exposed complete hunter occlusion under the tall grove canopy. View-aware opaque-dither cutaway now reveals the hunter while retaining the grounded base/roots, and restores full scenery when clear. Actual cutaway-disabled control and enabled captures were compared. Collision and authority never depend on visibility.

## Evidence and limits
- The initial missing placement helper/scene fixtures were observed failing before integration. The GLM helper passed deterministic preferred-edge placement, invalid-input and footprint-exclusion tests after review.
- 160-seed actual roaming-goal regression produced 9 failures before destination filtering; after the fix it passes.
- Actual movement regression produced 9 failures before obstacle-aware detours; after the fix it passes for all six species and swept camp-to-nest routes at radii .45/1.5/2.0.
- Real CharacterBody3D checks verify scene collision and authority footprint agreement. Scene checks also verify cutaway and restoration.
- Fresh review findings about overly broad collision, blocked goals and failed detours were reproduced and fixed; re-review found no remaining Critical/Important issue. The cutaway was reviewed separately and independently scene-tested.
- Mobile Vulkan WSL/Mesa llvmpipe captures inspected at five landmarks from front and rear, plus a fog-disabled whole-map QA overview. Normal gameplay retains fog and the fixed camera. Shader/script capture logs are clean. These are appearance checks, not native phone frame-time/heat results.

Final `tools/check.sh --export` passed (exit 0), including 89 units, 5 geometry tests, all forest/rig/scene and existing authority/progression checks, three bot scenarios, actual two/four-client processes, six Python storage tests and real service restart/recovery. The new all-six-species navigation extension was separately run and passed; Android was re-exported after that test-source update. Godot export/render logs were scanned with no script/shader/runtime errors.

Android 0.18.2-quality3/code35 debug APK: 33,273,343 bytes; signature v2/v3 verified. SHA-256 `754ab9eb9fca898c18cb2800f9fbeb6b299a605269d78904f29ba5ac6bcccc8e`. Published preview source ca9ca3d; the uploaded APK was downloaded and its SHA-256 matched. Release and draft PR9 are linked in STATUS.md. Physical POCO F9 Ultra testing remains pending; see PLAYTEST_QUALITY.md.

This is a map craft milestone within the ongoing quality goal. Hunter/weapon movement, further environment artistry, first-hunt polish and real-player/device evidence remain substantial work. No valuation or completed commercial-quality claim. No paid services, model endpoint changes, runtime generative AI or main merge.
