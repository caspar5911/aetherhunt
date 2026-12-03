# Hunter equipment craft

The hooded weapon loadouts no longer share the same added round armor/tube-cloak shell. Existing recorded CC0 base bodies, rigs and source motions remain. Original additions now use authored chamfered plate profiles, wrapped shoulder layers and split skinned garments: Vanguard fitted cuirass/asymmetric layered armor/short tails; Staff narrow mantle/collar/long split coat; Crusher harness/apron/tool pouches/heavier pauldrons; Marksman light vest/coattails/ammunition gear. These distinguish weapon loadouts, not new classes or cosmetic inventory progression.

Original offline surface authoring produces a shared 512x256 albedo atlas layout and a packed ORM atlas (R=1, G=roughness, B=metallic). Eight swatches distinguish matte cloth/leather from restrained metal highlights with subtle surface variation. Atlas UVs have a five-pixel inset. Godot extracts per-loadout PNG copies from embedded GLBs; these generated files are tracked and hashed with the canonical authoring pair, so this is one common atlas design rather than a claim of one physical texture resource across all loaded kits. All added equipment in each model consolidates to one material surface; existing base bodies/weapons still use their recorded separate surfaces. Runtime retains texture factors/channels instead of overwriting them with a flat material.

## Measured assets
| Kit | New equipment triangles | Blended cloth vertices | Total model triangles | Total primitive surfaces | GLB bytes |
|---|---:|---:|---:|---:|---:|
| Sword and Shield | 1278 | 308 | 8534 | 21 | 3368364 |
| Aether Staff | 996 | 1064 | 7916 | 16 | 2992220 |
| Crusher | 1624 | 420 | 8732 | 17 | 3102116 |
| Marksman | 994 | 412 | 8018 | 15 | 2933348 |

These are asset geometry/surface counts, not measured GPU draw calls or phone frame times. Ink passes and other scene objects add rendering work. Native POCO F9 Ultra sustained performance/touch/heat remains unverified.

## Evidence and pipeline
- Local GLM `20261203-garment-weights`: 5.50s, 209 prompt / 266 completion tokens (5 reasoning). Pure bounded torso/thigh weight partition, coordinator-reviewed and integrated after failing stub tests. Four tests cover root/hem anchors, partition bounds/monotonicity, smooth seam derivatives and invalid geometry. Existing reviewed GLM planar IK remains in the original motion builder.
- First inspection caught flat shoulder wings and a floating Staff sash; wrapped arm-axis shell profiles and fitted waist radii replaced them. Source strip winding was authored for the visible front. GPU-equivalent imported-vertex QA validates skin partition, valid bones, UV bounds, nonzero triangle area and exported winding/normals. The winding test is calibrated to Godot's clockwise convention (native BoxMesh confirms the sign).
- An attempted reimport/export equipment-refresh shortcut altered existing poses. It was removed; equipment must rebuild from recorded original base/motion source. Final full-source rebuild equals the prior baseline at all **11,760 sampled world bone transforms**, maximum numeric delta **0.0**. Snapshot script is included for future before/after comparisons.
- Final `hunter_equipment.gd` passes: actual runtime PBR textures/channels/factors, one added surface, <5000-triangle budget, non-rigid cloth influences, finite/bounded deformation across ready/run/attack/roll/death and clear coat hems in ready/run. Existing weapon grip/stance QA also passes. These bounds checks do not alone prove absence of every body/cloth intersection.
- Actual Mobile Vulkan WSL software captures inspected front/rear, anticipation/contact, running/rolling/downed and fixed gameplay view. Portraits regenerated from the shipped models. The remaining CC0 base face/anatomy and overall surface/art direction still need further craft and player review; this does not establish Mobile Legends production quality.
- Fresh reviewer found no Critical/Important source issue, independently confirmed exact pose equality and final equipment/grip logs, and ran all four cloth-weight tests. Full check/export and preview artifact evidence follow below after verification.

Regenerate with `python3 tools/art/build_equipment_surfaces.py`, then Blender 5.0.1 `-b -t 2 -P tools/art/build_hunter_motion.py`; optional `-- --role=crusher` rebuilds one role from source. Import Godot afterward. No equipment-only GLB roundtrip is supported. Pinned image tooling is in tools/art/requirements.txt and installed in CI. No paid assets/services, model endpoint change or runtime AI.

Final `tools/check.sh --export` passed (exit 0), with 96 GDScript unit tests, 12 Python geometry/cloth/atlas checks, new runtime equipment QA, all existing motion/grip/scene/forest/settings/debrief checks, three bot cases, actual two/four-client authority, six storage tests and real service restart/retry. Web/Android exports passed; final render/export logs scanned clean. Android 0.20.0-quality6/code38 APK is 36,501,405 bytes, v2/v3 signature verified, SHA-256 `a5ab559af6d9097af9e9c6dde0e7926c7b416f194b6cbaf72d73fefc1a47eb7f`. Publication/download verification follows.
