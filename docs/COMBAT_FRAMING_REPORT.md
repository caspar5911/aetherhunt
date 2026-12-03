# Combat framing and head attachments

The camera now fits current posed actors rather than assigning 3m to every non-colossus. Its fixed view is 42 degrees (previously55), with no yaw/pitch change at irregular forest boundaries. Close compact fights can fill more of the screen; tall/flying monsters get room for their heads. Per-point regions reserve clear thumb space for hunter feet and HUD space for heads. An active first-hunt coach reserves180 logical pixels, including its progress dots; that extra reservation disappears when hints finish or hide.

## Implementation
Offline bind-space boxes are generated for all six monster and four hunter rigs. A positively weighted skinned vertex lies inside the union of its bone-transformed bounds, so runtime uses native Transform3D*AABB operations on the current pose, with no mesh-vertex scan. Current weapons and leap lift are included. Independent posed-vertex tests check that cached envelopes contain actual geometry. Source model SHA-256 values make stale caches fail QA after model exports.

A pure perspective fitter finds feasible camera-plane center intervals and minimum distance, respecting aspect and separate foot/head/extremity regions. Local GLM supplied its initial bounded task proposal (`20261203-perspective-fit`,27.53s,408 prompt/1339 completion tokens,414 reasoning). Coordinator reviewed, added bounded48-step growth, per-point regions and a fixed-center outward head guard, and integrated after a genuinely failing projection stub. Actual Camera3D projections test the math, including real h_offset/v_offset.

Framing runs in the render callback at priority100, after current actor poses and shake; scenery cutaways run at120 using that camera. The motion trace awaits the real `framed` callback rather than manually stepping the camera.

Follow uses exponential smoothing, a brief0.6s hold after larger poses, and a snap on hunter teleports. A smooth distance fade hands distant monsters back to the tracking pointer without a hard22m jump. Ordinary17m shots remain fully tracked. Clearing lunges can also leave the view, so the pointer now works in both worlds; area names remain forest-only. Existing wheel limits remain; deliberate manual close zoom can crop the fitted composition.

Measured art exposed another bug: Bogfrog eyes and Gloomling horn caps inherited230x/210x bone-world scale but compensated only model2.3x/2.1x. The added parts were huge and tens of metres from the head. They now compensate actual bone-world scale, remain attached during animation and retain their eye-disappear/horn-stump break states. Gameplay hit zones and rewards did not change.

The lens is allowed outside a movement island to retain a fixed input basis. Real edge captures exposed the old visual terrain rectangle. Only the PlaneMesh dimensions are extended (256m each side); existing collision floors, walls, obstacles and authoritative walk limits remain unchanged. World-coordinate terrain shading keeps its scale. The old island-lens assertion now checks actual rendered ground and fixed orientation; a separate full-frustum test is stronger than a lens-position check.

## Evidence
- `monster_attachments.gd`: actual scale/head-distance failures before correction, then0 failed; animated attachment and break-state checks.
- `perspective_fit.gd`: real projection at1280x720,1706x720 and1280x960, separate regions, translation/minimum/near-plane/invalid/numeric-bound checks and fixed-center guard with camera offsets.
- `combat_framing.gd`: all6 species/all4 kits/two landscape aspects/four bearings/4m,14m,17m; current posed-vertex containment, art hashes, head/foot regions, coach reservation, every forest area's extrema, target loss, teleport, smooth tracking fade and30/144Hz convergence.
- `combat_camera_motion.gd`:420 actual simulation ticks per species with full-speed circling, real windup/active states and a2.196m hunter leap. A Gloomling re-entry margin failure reproduced before the outward correction; final checks pass with active coach. Minimum head position is about176 logical pixels, below progress dots ending at172. This is a simulated trace, not a human playtest.
- `camera_ground_coverage.gd`: visual forest/clearing edge failures reproduced before extension, then all1728 wide-viewport corner/zoom/world/species checks pass. No floor-collider expansion.
- Actual Mobile Vulkan software captures inspected for all6 species,17m range, coach-visible fight, all5 forest boundary areas and a far clearing target, in standard and wide views. Ground endings removed; hunter remains visible in the inspected foliage-edge approaches. These samples do not prove every possible occlusion case. Comparison mode loads the original camera source from the prior commit with current actors/poses, so its images compare camera behavior rather than different model versions. Captures use Dummy audio because this WSL host's default driver can fall back.
- Fresh review independently reran projection, motion, ground coverage, open-world and attachment checks, then rechecked coach/guard initialization, completion updates and actual late render-callback ordering; no residual Critical/Important finding.

The following measurements are the minimum projected height of a standing2.5m line at the hunter root in the default returning-player view, across the checked approaches/aspects/kits. They are logical720p-equivalent projection measurements, not native phone pixel size or FPS. Large monsters and long shots still make the hunter smaller.

| Species | Near4m minimum px | Range14/17m minimum px |
|---|---:|---:|
| bogfrog | 84.6 | 45.8 |
| bristleback | 109.5 | 41.9 |
| emberwing | 61.1 | 39.0 |
| gloomling | 88.0 | 46.1 |
| moss_golem | 108.9 | 46.1 |
| sporeling | 56.0 | 36.8 |

Final `tools/check.sh --export` passed (exit0):96 GDScript units,12 Python geometry/cloth/atlas checks, all five new camera/attachment suites, existing art/motion/forest/settings/debrief/content checks, three bot scenarios, actual two/four-client authority, six storage tests and real progression service restart/retry. Web and Android exports passed; logs scanned without script/shader/runtime errors. Android0.21.0-quality7/code39 APK:36,567,470 bytes, signature v2/v3 verified, SHA-256 `2bc9fead1d759243d6f3165599069d346ee930ac46a3c4c3b83ff3180104db53`. Published [v0.21.0-quality7](https://github.com/caspar5911/aetherhunt/releases/tag/v0.21.0-quality7), source `7a47df6d171064a524d5057ac8dedb1a4331a2f7`, with [draft PR13](https://github.com/caspar5911/aetherhunt/pull/13) stacked on PR12. Downloaded release APK SHA-256 matches the local signed build.

Physical POCO F9 Ultra touch/performance/heat, real-player acceptance, further face/anatomy/material and other monster/world artistry remain open. No runtime AI, serving-endpoint/config change, paid service or main merge. This is another concrete quality milestone, not proof of commercial value or finished premium art.
