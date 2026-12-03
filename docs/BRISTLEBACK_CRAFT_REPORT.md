# Original Bristleback craft milestone - 0.18.1-quality2

The GDD's first monster is now an original quadruped boar instead of a modified upright Dino. It has a shoulder-led torso, wedge head, dark muzzle, curved ivory tusks, amber eyes, layered bristles, split hooves and a small tail. Original 16-bone rig and 15 clips replace the imported base animations (7,466 triangles; 536,320-byte GLB). The silhouette is measured against existing part locations; combat/simulation values and the other five species remain intact.

Planted stance matches body travel through a reviewed planar IK helper. Run/walk playback follows actual motion and stops when blocked. Charge anticipation, sweep and stomp poses sample real simulation-phase ticks, including shortened windups. Stomp/sweep contact is authored at the transition into active damage. Hit-stop freezes the player; interrupted windup settles without attack followthrough; death begins from the visible pose before falling. Separate tusks and mane meshes retain break reactions. The selection portrait is rebuilt from the shipped model.

## Review and observed failures
- GLM returned the pure motion helper; coordinator corrected its abrupt sine contact curve after a failing velocity regression. Five Python geometric tests now cover stance/world travel, loop, swing bounds, IK length/reach and contact velocity.
- Rendered inspection corrected torso face winding and the local/world rotation axis for rearing. Exported rig tests caught a running hoof dip (corrected 60 Hz baking) and compounded death transforms (snapshot parent/child matrices before transformation).
- GLM's larger review produced no final content after its output budget; it was recorded as failed and the coordinator used a fresh reviewer. That reviewer found death/interrupted-recovery snaps; both reproduced before fixes. Re-review approved with no remaining Critical/Important findings and independently ran the scene regression with 0 failures.
- Real imported Skeleton3D scene checks cover all four legs, exported clips, hoof height/loop, death limb attachment, stomp anticipation, simulation-phase sampling/contact, break state, stride matching, blocking, hit-stop and interrupted/death continuity. Focused checks pass.
- Actual Mobile Vulkan WSL/Mesa llvmpipe captures inspected: three-quarter, side, stomp anticipation, sweep, death, forest idle/tell/contact and broken parts. Capture scripts exit 0 without runtime errors. These verify appearance, not native phone FPS.

## Final build acceptance
Final `tools/check.sh --export`: exit 0, all checks passed after the review fixes. Included 89 unit tests, 5 motion geometry tests, all scene/content/art/progression checks, three bot scenarios, actual 2/4-client authority checks, 6 Python storage tests and actual process restart/retry recovery.

Android 0.18.1-quality2/code34 debug APK: 33,252,250 bytes; v2/v3 signature verified. SHA-256 `8341a509a8583fe277402717524beebbbf2e8ce6d4f788ad806b01982c2c32c9`. Published preview source c9a73c4; downloaded APK hash matched. Release and draft PR are recorded in STATUS.md. Physical phone performance remains unverified.

## Authoring reproducibility
An extra Blender rebuild changed the binary hash. Comparison verified identical JSON scene/rig/clip metadata, oriented triangle sets, positions, normals, weights/joints, inverse binds and animation samples; triangle ordering differed and unused UV values varied by less than 1e-6. The exact tested committed GLB was restored for publication. Semantic geometry/motion reproduction is verified; byte-identical exporter output is not claimed.

## Remaining quality work
This is a representative monster craft improvement, not commercial-quality completion. POCO F9 Ultra touch/frame-time/heat evidence and player repeat-hunt feedback remain pending. Map composition, hunter movement/weapon animation and encounter presentation still need substantial iteration. No runtime AI, paid assets/services, infrastructure changes or main merge.
