# Monster material identity implementation plan

Goal: restore readable eyes, body/underside, horns, wing membranes and equipment to four blanket-tinted monsters. Owner continuous redesign delegation applies; coordinator selects the palette direction.

Architecture: a small semantic material helper copies existing StandardMaterial3D, assigns species-specific colours/roughness by source material name, preserves original authored boar/golem materials and textures, and limits tier tint to body surfaces. Existing geometry, rigs, framing cache and simulation stay unchanged. This is material identity, not a claim of finished anatomy or texture artistry.

Approaches considered: retain uniform tint (loses facial cues); discard tint entirely (restores source identity but loses project palette); chosen authored semantic palettes (retain readable anatomy and project direction without new geometry/runtime shader cost). No new paid assets or runtime AI.

- [x] Reproduce actual scene failures: pupils/eye-white/body contrast on four species. Record before renders using current fixed camera.
- [x] Ask local GLM for bounded palette proposal; coordinator chooses colours, integrates semantic helper and verifies imported source names.
- [x] Verify per-surface normal/tier colour, per-instance isolation, source materials untouched, hit flash/calmed restoration and part breaks; inspect actual Vulkan standard/wide and portrait renders.
- [x] Fresh independent review, complete existing checks/export, update provenance/status and publish/download-verify Android preview.

Review focus: Godot material name suffixes; alpha tint losing eyes; emission restored after hit/rage; unrecognised/new materials preserving textures; no duplicate geometry/material pass increase. Native POCO/player acceptance remains open.
