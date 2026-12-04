# Vanguard full-body visual target

Date:2026-12-04. Branch:`codex/vanguard-visual-target`; baseline:`a6af053` (Q18 head craft). Android development target:0.30.0-quality18/code50. Final full export/signature verification passed; prerelease upload/download verification is pending.

## Visible result and limits
The Vanguard now has a fitted ivory cuirass and asymmetric layered shoulders, dark flexible joints, leather gloves/pouches, a long split jade coat with gold hems, fitted trousers and substantial boots. A tapered cyan-fuller sword rests low clear of the face; a pointed-oval jade shield has an ivory/gold rim, crystal and physical mounted rear grip. Neutral cyan chest core is separate from family-dyed armour. All six recipe palettes and independent gear slots still apply.

This is one representative full-body pass. The existing head remains; facial animation, hand-crafted texture detail, all other body kits, wider world/monster polish and overall commercial art acceptance remain open. Actual engine captures are evidence of the implementation, not of parity with the generated concept or a successful commercial game. POCO is unavailable: native FPS, heat, touch and human-player acceptance are unrun.

## Source and art decisions
The built-in generated reference and exact prompt are docs/art-targets/vanguard-body-v1.png and .md. It is outside game resources and not a gameplay screenshot. Blender authors original geometry over the recorded rig; no image is pasted onto a model, no copied franchise asset, paid asset service, runtime AI, model endpoint or serving change.

Early actual renders were rejected: old balloon trousers/thin boots, bare-metal ivory, chest intersections, floating shield trim and a dotted fuller undermined the design. Fitted skin-transferred lower-body geometry replaces old Vanguard legs/feet. Torso plates ray-fit source geometry and transfer spine weights; cloth trims share their garment skin field. Ivory-only rough low-metallic enamel data retains every other ORM pixel and all six shared albedos. Sword fuller wraps the blade ridge; shield trim is clipped/projected onto its actual convex fan.

Normal QA reproduced four warped rim triangles; triangulating before normal recalculation fixed them. Actual walking QA reproduced low sole penetration; toe/heel rocker follows the original unchanged walking arc rather than lifting the whole boot. Dense61-sample bounds report Ready/Guard minimum+0.001645m, Run+0.007344m, Walk-0.042754m, within the explicit45mm envelope. No foot-animation timing change is used to hide geometry errors.

## Preserved behavior
Original pre-redesign GLBs were checked byte-for-byte against git a6af053 before generating a frozen contract outside game resources. Skeleton transforms, original head and torso/hands triangle geometry/skin/normals, all non-upper-limb curves and all animation channel names remain exact. The three other character GLBs remain byte-identical. Six attack contacts at0.4s compare within1e-6; independent review measured maximum4.77e-7.

Intentional edits: Vanguard outfit/legs/feet/weapon geometry, glove UV/material and upper-limb Ready, unguarded locomotion and attack-transition curves. The new contract also protects material and UV coordinates on1,404 non-glove torso triangles; only actual fully hand-weighted glove triangles are exempt. Historical head-only fidelity still protects the other three kits. Damage, progression, protocol, authority, physics/controller and fixed MOBA camera rules are unchanged.

## Actual asset cost
Production Vanguard GLB:3,230,308 bytes, up43,196 from baseline3,187,112. 9,330 total triangles and22 surfaces: head744/1; outfit3868/2; source torso3214/6; boots784/1; trousers392/1; shield116/6; sword208/4; chest core4/1. Normals, winding, non-collapsed geometry, source skin, finite/compact posed lower-body bounds, Ready face/ground clearance and both actual grip geometry-to-palm distances are checked. One512x256 Vanguard physical atlas variant is added; family albedo atlases remain shared. Geometry/material counts are not FPS evidence.

## GLM contribution
Private run20261204-vanguard-target used gx10-current:177 prompt/1411 completion tokens (6 reasoning),25.37s. GLM proposed pure profile interpolation and initial tests. Coordinator added an extreme finite-range counterexample and corrected overflow/NaN with scaled heights and weighted endpoint blending; six helper tests pass. Coordinator authored every final art asset, integration and acceptance check. Raw worker context remains private and model settings/endpoint are unchanged.

## Review and verification
Fresh independent review found an Important missing shield grip: fingers closed against a featureless rear plate. A failing imported-material check reproduced it; the plate was moved clear of the palm, and a separate leather grip plus two mounted posts were added. The updated rear render and actual dual-palm tests at61 samples in each of eight clips close the finding. Re-review independently reran the preservation checks and verified their baseline against git; no remaining Critical/Important issue in the scoped review.

Focused imported geometry/material/pose/grip and preservation checks pass. Full tools/check.sh --export passed on the final model:96 unit cases,57 Python art checks, scene/gear/pose/camera/UI checks, three bot hunts, saved forest rewards, separate two/four-client authority, six storage cases and real progression/service-restart/retry integration. Web/Android exports passed. Android0.30.0-quality18/code50 APK44,429,644 bytes; v2/v3 signatures verified; SHA-256 `86cb80991718aa5610271b1e16d483b3f19677f5d6a4d892aee044c194ec3aa1`. Camera bounds cache and real shipped-model portrait are rebuilt for the final GLB. Final standard Mobile/wide Compatibility starter/mixed preparation and hunt captures were inspected; software llvmpipe renders cannot establish native performance. Prerelease publication and downloaded APK verification are pending.
