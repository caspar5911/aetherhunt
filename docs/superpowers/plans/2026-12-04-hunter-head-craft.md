# Hunter head craft implementation plan

Parent sole writer. User has delegated redesign decisions and continuous implementation; read-only independent final review. Local GLM bounded pure mesh-audit helper; no runtime AI or fixed endpoint change.

## Design decision
Three kits still share the hooded CC0 source head; facial landmarks and kit identity read poorly. Choose explicitly authored heads over adding more accessories or doing only a texture recolour. Existing source would constrain the silhouette; a new full-body/rig replacement adds unnecessary contact/motion risk. Author controlled original facial ring topology, nose/eyes/brows/lips/ears, and four hair/headgear profiles in Blender metre-space while reusing the existing body/Head bone and motion generation. This is stylised game anatomy, not photoreal faces or facial animation. Keep original outfit/gear recipes and attachment behaviour. No paid service/external artwork, production infrastructure or main merge.

Visual target: open angular vanguard face, dark swept hair/ivory temple guard; slender staff face with swept raven hair and narrow diadem; broader crusher jaw with russet beard/short hair and iron brow; slim marksman face with blond swept fringe and tied hair. Restrained skin planes, clear eye/eyebrow/nose/mouth landmarks; no spheres over the face or huge opaque visor. Existing jade/ivory/gold world direction remains. First accept Vanguard in actual engine front/side/portrait/full hunt scale before producing the family; iterate original geometry until visual improvement is evident.

## Acceptance / tasks
- [x] Inspect actual rest geometry, source materials, generated motion pipeline, identity/framing/portrait integration; save baselines. Local GLM proposes tested pure mesh audit only. RED actual-head/landmark/pose tests.
- [x] Author first head as controlled original mesh in production Blender builder. Actual engine comparison and geometry/scale/winding/normal/skin checks before family expansion.
- [x] Complete four distinct head/hair silhouettes, face landmarks and source material isolation/gear compatibility. Existing skeleton/actions/contacts and non-head geometry preserved at meaningful values (exporter may reorder). Replace old source head, no overlapping hidden duplicate. Regenerate framing and source portraits; all actual motion/equipment/gear tests pass.
- [x] Inspect front/three-quarter/rear/closeup/full preparation/hunt and crafted trophy states, same renderer comparisons. Fresh independent review, fix Important findings.
- [x] Full check/export, signatures, draft stacked PR/prerelease and downloaded APK verification. Update current docs/asset provenance and explicit budgets. Native POCO unavailable, no native FPS/heat/touch/commercial-quality claim; broader objective remains active.

## Concrete file responsibilities / verification
- tools/art/hunter_head.py: original profile rings and facial landmarks/hair/beard/head trim; Head-bone skinning; corner-colour bake into one matte material surface. Production build_hunter_motion.py invokes it before unchanged action generation; hunter_equipment.py removes only two obsolete hood-trim pieces. No runtime geometry generation.
- tools/art/mesh_audit.py + test_mesh_audit.py: reviewed local GLM offline index/finite/area/perimeter audit, exercised by every authored head part.
- tools/art/hunter_motion_contract.py + test_hunter_head_motion.py + data/hunter_head_motion_contract.json: canonical source cda9860 reference for exact existing animation/bone/non-head corner/skin values; UVs compared numerically within 1e-6 instead of a brittle rounded hash. Includes body/feet/legs, weapons and body/boot armour. Source head and its obsolete head-trim triangles are the intentional exclusions.
- game/tests/hunter_head_craft.gd: actual imported head, one colour surface/landmark palette, no duplicated source head, finite normals/clockwise winding, no collapsed triangles, normalized Head-only skin and Ready/Run/Roll/Death pose bounds; all four kits, under 1400 triangles each. Registered in tools/check.sh.
- game/tests/capture_hunter_heads.gd: raw shipped/baseline GLTF front/quarter/side/back comparison, supports distinct compatibility filenames. capture_gear_integrated.gd --head-craft writes distinct milestone names. capture_art_portraits.gd --hunters-only regenerates actual-runtime cards.
- client/camera/monster_framing.gd regenerated after final GLBs; gear_appearance.gd protects Head_Authored material alongside skin/hair.
- ASSET_LICENSES / ART_ASSET_MANIFEST / HUNTER_HEAD_CRAFT_REPORT / STATUS / BACKLOG / TOOLCHAIN and new ADR record current evidence and remaining gates.

Observed RED: all four missing authored heads. Early snapshots exposed oversized nose, old hood trim floating before the face, beard sticker gaps and fringe fragments; source geometry is refined, not hidden through capture edits. Initial one-surface import and all original semantic-motion checks pass. Final family rebuild running; final captures/review/full export pending.

Final model family built/imported, colour-flag failure reproduced and fixed in actual per-instance renderer; final pose/attachment/semantic/portrait/framing checks green. Full --export passed96unit/48Python plus all scene/gameplay/network/progression. APK0.29.0-quality17/code49 signed; review/publication pending. Two preliminary review gaps (pose position and mesh-node transforms) now pinned.

Fresh final review found detached Marksman ponytail root. Source ring centres corrected,20 actual cap/root overlap pairs asserted during rebuild; original faulty ring counterexample correctly rejects, independent audit confirms13 root/tail pairs. Reviewer independently inspected refreshed side/back/quarter and reran motion/head/gear checks: Important closed, no remaining Critical/Important. Corrected final full check/export session52448, log/tmp/aether-head-final-verified-check.log; capture refresh session69354. No preview published yet.

Corrected final --export run completed exit0. Signaturev2/v3 pass; final APK44,318,559 bytes, SHA256 1c5272ebe8473d09ed5f1b4a48bc23be7a60fdf05941dcb5d1e0965870a91ff9. Final portrait QA true and authored manifest hashes match. Source/PR/release/download verification next.

Completed preview milestone: Published [v0.29.0-quality17](https://github.com/caspar5911/aetherhunt/releases/tag/v0.29.0-quality17), source `1ba7d80e5c0a3a72c13167e6452f3e21ec989f84`, with [draft PR23](https://github.com/caspar5911/aetherhunt/pull/23) stacked on PR22. Independently downloaded release APK SHA-256 matches the signed local APK; main stays unmerged and no live service was deployed.
Broader billion-dollar-quality objective remains active; physical phone/player/commercial art/full-body/facial-animation/co-op UI gates remain open.
