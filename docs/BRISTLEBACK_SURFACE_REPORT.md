# Bristleback surfaces and crest attachment

Date:2026-12-04. Branch:codex/bristleback-painted-surfaces; baseline491e65f. Android0.31.0-quality19/code51. Corrected full check/export/signature and independent scoped review passed; published/downloaded APK verification passed. Broader game-quality goal remains active.

## Result
The primary monster has chestnut hide, a darker dorsal/flank/lower-leg hierarchy, lighter shoulder/cheek regions and restrained directional fibres. Muzzle, bristles, ivory root wear/growth bands and hooves have distinct colour and roughness. The original eye/nostril surfaces remain unchanged. Crest roots follow the actual back profile instead of hovering above it; the leading tuft is shorter.

This remains a development art pass. Fin-like/coarse crest shapes, joint transitions and close-up pattern repetition need further polish. It does not prove commercial-game parity. POCO is unavailable, so native FPS/heat/touch and human-player acceptance remain unrun.

## Source and intentional geometry exception
Original bristleback.glb stays byte-identical:536,320 bytes, SHA-256040776c1d688dde1572a2bf3e2e3dc460c36f05928f7d4dbb62e3a493f224d57. Prepared source appends POSITION/NORMAL accessors only for14 crest meshes; it leaves every original byte/accessor, node, skin, rig, body/tusk/eye geometry, index, material and animation intact. No source rig is roundtripped through an exporter.

Final side inspection caught18 of63 original root-ring points outside the torso or too high. fit_bristleback_crest.py samples the real Torso upper surface, buries the root cage, shortens the leading tuft and transforms normals with the inverse transpose. All63 fitted points are at least39.46mm below the upper surface (gate15mm); the original placement is a failing counterexample. Crest and dorsal faces bind rigidly to the same Torso joint, so the attachment transforms together through animation. Three checks protect contact, independently known analytic ray heights, exact retained data and unit normals. The previous surface-only APK was quarantined as pre-fix evidence and never published.

Blender unwraps a temporary unrigged prepared mesh. Its source-hashed cache is95a650f301189012a88d48a6fd89c8e793aecf3192a1019a6555dab2c3826c9c. Twenty-one overlapping chart faces were repaired; final overlap0 and occupancy43.75% before evaluated4px dilation/nearest-filled gutters. UV-only baking then preserves every prepared non-UV triangle-corner attribute. The other two eye/nostril primitives and their materials remain exact.

## Surface production and runtime
Original source-position pigment/fur fields bake to one1024 RGB albedo/ORM pair. ORM red255 is not geometry AO; blue0 is nonmetallic, green is authored per-material roughness. No normal/light/AO bake, runtime procedural noise, additional triangles, animation changes or shader passes. The first bright scale-like clumps were rejected for finer, lower-contrast fibres.

A missing-source-UV fixture reproduced the shared baker silently omitting new UVs. It now appends valid UV accessors while keeping old bytes/accessors unchanged. Existing Golem and Emberwing clean rebuilds still match exactly. Actual imported-image tests caught absent mipmaps; tracked imports now enable them. Runtime retains source material names, texture/roughness, protected eyes and per-instance tier/feedback semantics. Camera bounds/hash are regenerated only for Bristleback; other cache data remain exact. Actual model portrait is rebuilt/reimported, and its packed APK cache equals the current local cache.

## Budget and evidence
Corrected derivative903,576 bytes. Overall7,466 triangles/23 surfaces,21 textured surfaces sharing the map pair. Selected UV vertices3,501 to5,747 for5,738 triangles. Albedo833,651 bytes + ORM549,184 bytes. Storage/counts are not native GPU-memory or FPS evidence.

Seven surface checks cover original prefix/rig and prepared geometry/skin attributes, source-relative UV uniqueness/noncollapsed UV triangles, range/budget, channels/palette, seam samples, deterministic clean rebuild and protected eyes. Six fur helper checks include continuity/seed/range/extreme finite inputs and an empty-row counterexample; one missing-UV fixture and three crest-fit checks pass. Imported scene checks cover retained15 clips/960 bone poses, maps/mips/linear-green roughness/nonmetal/no double tint, surface/triangle counts, real part events, fresh-instance isolation and tier/eye preservation.

Actual stage views cover quarter/side/rear/hunt-angle, stomp/sweep/death; standard Mobile and wide Compatibility forest views cover idle/tells/contact/broken parts. Forest captures are practice fixtures (training=true), with manually selected combat states, not earned progression or a natural successful hunt. Software llvmpipe does not establish native performance. Raster reports and motion sheet are diagnostic QA.

Final corrected tools/check.sh --export passed:96 units,74 Python art checks, scene/gameplay/camera/UI, three bot hunts, saved forest rewards, separate two/four-client authority, six storage checks and real progression/service restart/retry. After the capture-only evidence fix, both helpers were exercised, all eight forest dimensions checked, and Web/Android re-exported successfully. Android0.31.0-quality19/code51 APK46,117,897 bytes; v2/v3 signatures verified; SHA-256 `22eca0fc51c2f2fc0ed3b031b945be4026bf8da63d8e9c8292f67c8f03df9cba`.

## Worker and review record
Local gx10-current fur proposal:240 prompt/2612 completion tokens (299 reasoning),59.98s. Coordinator reproduced blank root rows, added deterministic phase jitter and two counterexample/extreme tests, and authored all final art/geometry/bake/runtime integration. No endpoint/settings change or runtime AI. Separate GLM review consumed4726 prompt/3500 reasoning tokens in97.2s and returned no content; it contributes no approval evidence.

Fresh read-only review was partial before a session usage cap. Coordinator completed remaining inspection and found/fixed the crest attachment issue. After the stated reset time, independent review completed on the corrected fitter, preservation/baker/runtime changes and actual rendered views, with nine focused crest/fur checks passing. It found no Critical/Important code issue. It did catch one Compatibility broken-state PNG at588x1145 rather than1706x720: capture helpers now reject wrong actual dimensions or failed saves, and all eight normal/wide forest images were regenerated and dimension-audited. Re-review verified the corrected1706x720 broken-state image and closed the evidence finding. No outstanding Critical/Important finding remains in this scoped review. PR remains draft and main unmerged; no live service is deployed. Native/player/commercial acceptance remains open.

## Delivery
Published [v0.31.0-quality19](https://github.com/caspar5911/aetherhunt/releases/tag/v0.31.0-quality19), source `8f7974dcda9f525732eba9823afe846ab05161f5`, with [draft PR25](https://github.com/caspar5911/aetherhunt/pull/25) stacked on PR24. GitHub asset digest and an independently downloaded APK SHA-256 match the signed local build. Main remains unmerged; no live service or model serving change.

The same art/gameplay is included in the verified [v0.31.1-quality19 patch](https://github.com/caspar5911/aetherhunt/releases/tag/v0.31.1-quality19). Its source fixes a missing-ack test-harness timing assumption and passes clean-runner CI; see TRUSTED_SETTLEMENT_CHECK_REPORT.md. Historical source8f7974d CI failure is preserved, not rewritten.
