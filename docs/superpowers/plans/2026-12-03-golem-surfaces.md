# Moss Golem surface craft plan

Goal: make the existing original stone/moss golem read as weathered rock and vegetation at the phone combat view, preserving crystal/core cues, plate breaks/regrowth, source geometry and all animation.

Choice: source-hashed UV-only unwrap + ordinary baked albedo/roughness maps. Runtime procedural shading would add fragment cost; full rig export would risk recorded poses. Reuse the validated source-preserving baker, extending it to several meshes/material slots while requiring existing Emberwing output to remain byte/pixel-identical. Keep the untextured source GLB and ship a distinct surfaced derivative. No new triangles/surfaces; added UV vertices/textures must be counted. Crystal surfaces retain existing materials/emission.

- [x] Inspect measured source coordinates/materials; bounded local GLM deterministic noise helper, review/test and author broad stone cracks/strata/lichen and moss artwork.
- [x] Extract shared UV/remap/bake core with actual unchanged-Emberwing regression; unwrap source slate/moss slots only, keep source nodes/skin/curves/non-UV triangle attributes exact, and generate derivative/maps with gutters and deterministic clean builds.
- [x] Integrate and verify imported material/mips/pose/part/core/regrowth/tier/feedback, regenerate framing hash and only golem portrait. Inspect actual default/ranged/wide/posed/rage/core captures before fresh review.
- [ ] Full existing checks/export/signature and downloaded preview verification; provenance, explicit texture/vertex cost and remaining native/art gates recorded.

Source raw mesh positions use shared metre-scale glTF Y-up coordinates; selected mesh nodes have no local TRS. Body stone and armour moss use authored colours/roughness; cyan remains on the original crystal surfaces. No fake geometry-AO or normal-map claim. Existing fixed camera, collision/rules/rewards and serving endpoint remain. POCO unavailable now; native performance/heat/player acceptance stay open.
