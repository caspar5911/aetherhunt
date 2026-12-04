# Aether Staff full-body visual target plan

Owner goal remains the full game's commercial-quality redesign; this is the next roster-art implementation, not a narrowed completion claim. Parent sole writer; local GLM bounded offline helper/review only; fresh independent read-only review before delivery. POCO unavailable, native/player gates remain open. Existing fixed serving endpoint and authoritative gameplay preserved.

## Design investigation
Inspect actual starter/crafted full-body and hunt renders first. Compare a recolour, a complete new character rig, and original fitted outfit/weapon geometry on the existing rig. Choose the latter under delegated design if baseline confirms silhouette/garment/weapon weaknesses. Preserve authored head, body/skin outside explicitly replaced lower clothing/glove UVs, rig/animation/contact timing and other three kit exports. Give staff kit its own layered arcane hunter silhouette within the established jade/ivory/gold/cyan family. Original generated development reference outside runtime can guide measured profiles; it is never gameplay evidence. Final target details follow actual baseline inspection.

## Tasks and acceptance
- [x] Baseline full-body multi-angle and actual starter/crafted/hunt views, immutable source contract; bounded local GLM task with actual provenance and adversarial tests.
- [x] Original fitted three-dimensional clothing, trousers/boots/gloves and staff geometry. Clear front/back silhouette and material hierarchy; plausible fit/attachments, no floating trim, coplanar noise or collapsed faces. Adopt measured original development reference, then evaluate actual meshes.
- [x] Source-preserving rig/head/torso/motion contracts and imported dense pose/hand/sole/normal/bounds checks; actual ready/run/cast/channel/blink/roll/death and gear variants under Mobile/Compatibility. Other kit exports unchanged.
- [x] Update original provenance/manifest/ADR/status/backlog, full appropriate checks/exports and independent review; close Important findings with counterexamples. No native performance claim.
- [x] Verified development preview and draft stacked PR if actual result accepted; no main merge, paid assets/services, store/live authority deployment or endpoint/model change. Wider roster/world/monster/co-op UI/player/commercial goal remains active.

Actual first-render correction: preserved legacy Medieval_Body non-Skin armour created angular teal chunks and distorted the new tunic. Replace that clothing/armour explicitly with a continuous tailored torso and sleeves. Keep original Skin hand triangles/attributes, authored head, bones and curves under a new scoped contract; old non-Skin clothing is not an invariant. New panels fit the new cloth surface, not old armour. No gameplay/authority change.

Pose allowance: lower/angle the staff Ready and unguarded locomotion hands to reveal the face and reduce the raised-pole posture. Upper-limb transition curves may change, source skeleton/non-upper curves and every clip's input timing remain exact. Ranged gameplay/contact timing and pure simulation remain unchanged; actual palm/shaft and head clearance are checked on imported poses. Original upper attack contact positions remain subject to inspection, not a reason to preserve visual body intersections.

Imported-pose counterexample: Godot30Hz import of60Hz authored staff clips produced151mm/105mm left-palm shaft misses in Bolt/Pierce at samples5/9; Blender authored frames4..10 remain35.001mm. Set staff import animation/fps60; those four misses disappear under the unchanged75mm gate. Final10mm lateral Ready adjustment addresses the separate2.8mm run-head safety-margin shortfall. Source skeleton/non-upper curves and actual clip unions remain protected; per-channel constant-track key reduction may differ for intentionally edited upper limbs.

Independent review Important fit finding: actual covered coat rays (intentional openings excluded) show41-79mm trouser penetration in Ready. Fit upper trousers to the new waist, anchor the waistband to Body and transfer actual trouser leg deformation to tails; close sash rim geometry. Preserve all original rig/motion/hand/head data, protect Vanguard defaults, add actual posed covered-ray regression. Existing larger pre-fix APK remains quarantined and is not a release.

Corrected fit:4948covered rays across12fixtures have0outside; same permanent gate rejects pre-fix165rays/worst74.525mm. Independent externalReadyprobe and re-review close bothfit/capture findings. Additional44interstitiallocomotion/blink probes:43clear, oneRunBack ray is a grazing-slit radial artefact, cloth24mm beforelegwithno visibleintersection; geometry is not distorted for that false positive. Expanded3133-pose all-direction head check findsRunRight min33.5mm vs50mm required; final20mm lateral Ready shift maintains actualshaft radius+reserve for strafe.

Final scoped re-review:3133all-direction poses pass (maxsupport57.213mm/minhead61.109mm),4948rays0outside, source/material/default-rebuild checks pass. All42current capture dimensions verified. Final corrected local full/export and clean-runner CI passed; development delivery verified.

Final corrected local full check/export passed96unit/90art and all integrations. APK54 v2/v3/package metadata verified; packed portrait/model cache bytes current. Clean-runner CI passed; development delivery verified.


## Verified development delivery (2026-12-05)
Published [v0.33.0-quality21](https://github.com/caspar5911/aetherhunt/releases/tag/v0.33.0-quality21), Android code54, from source `ce2bbc9058735e4937db7e354a8f7973b6ccde58`. [Draft PR28](https://github.com/caspar5911/aetherhunt/pull/28) remains stacked on draft PR27. [Clean-runner CI](https://github.com/caspar5911/aetherhunt/actions/runs/47444940361/job/145431873536) passed96unit/90Python art checks, full integrations and exports for that exact source. All eight initial uploaded assets match local sizes and GitHub SHA256 digests. A separate public HTTPS download independently matches the signed APK:47,812,643bytes, SHA256 `85e74673ed882e18adaeb24708254cbbda0853ae0db1f7701998f9f6d9305fcf`. Download receipt and preserved APK are in ignored build/verification/downloaded-v0.33.0-quality21.

Delivery completes this scoped Staff pass only. Native POCO FPS/heat/touch, human-player acceptance, legacy foot planting and broader roster/world/monster/co-op UI/commercial work remain open. Main remains unmerged; no store or live deployment.
