# Terrain surface craft implementation plan

> For agentic workers: execute inline with superpowers:executing-plans; one fresh read-only final review.

**Goal:** replace blurred ground material with readable original moss/soil/leaf detail, subtle real lighting relief and roughness variation at normal phone combat composition.

**Architecture:** bake original seamless world-scale surface data into two512-square linear data maps; no new runtime procedural micro-noise loops. First RGBA map stores moss tone, earth tone, litter mask and roughness detail; second RGB map encodes a shallow world-up surface normal. Sample both at8m repetition with mipmaps/repeat filtering. Retain current broad/regional/path/camp/pool/walk masks. Apply microtone/leaf variation inside those masks, control normal strength and material roughness. Geometry, colliders, scenery/navigation, camera and all actors stay unchanged.

**Visual direction:** jade moss clumps, irregular warm earth grains, sparse muted ochre leaf litter concentrated at verges, restrained relief. No baked shadows, large glyphs, grid/checker patterns or exaggerated pebbles. Mips must preserve calm floor readability behind combat warnings. No normal-map-from-albedo claim: normal derives from the authored height signal, not external geometry AO.

- [x] Capture baseline standard clearing and forest camp/meadow/grove/hollow/nest. Ask local gx10-current for bounded periodic-noise helper, review/test; define tile dimensions/scale and source provenance.
- [x] Genuine RED seam/channel/budget/normal/clean-rebuild checks, then author baked data/normal family and shader integration. Actual importer verifies linear/mip/VRAM/repeat settings in clearing and forest. Existing source path/walk/collision contracts remain green.
- [x] Inspect repeat sheet and actual before/after default/wide/forest/near/far Mobile and Compatibility renders, plus warning visibility. Adjust artwork rather than claiming tests imply finished art. Fresh independent review, fix important findings.
- [x] Full checks/export/signature and published preview/download verification; record exact costs, worker role and native/player limits. No endpoint/service/main changes.

Native POCO remains unavailable. No desktop inference of native FPS/heat or claim the full quality goal is met.
