# GLM worker ledger - quality milestone1

Owner explicitly requested using the existing local GLM as a worker, with the coordinator taking over anything it cannot complete. The production model endpoint/name/configuration was not changed and no LLM is added to the game runtime.

| Work unit | Worker result | Coordinator acceptance |
|---|---|---|
| Four-file quality audit through OpenCode plan agent | Read files, but did not return a final audit within240s | Timed out; coordinator performed the audit and selected the bounded comfort/persistence milestone |
| Presentation preferences store | GLM returned a strict JSON source proposal | Reviewed and integrated; clamp/type handling, save/load round-trip and missing/corrupt-file behavior passed tests that had failed against a stub |
| Smooth shake envelope | GLM returned a pure GDScript source proposal | Reviewed; ordinary envelope/overlap/frame-rate tests passed. Coordinator added an out-of-range-strength regression, observed failure and added a strength clamp; all tests then passed |
| Independent four-file review (`20261202T180146Z`) | GLM returned a bounded review in 73.44s; 4,096 prompt / 2,711 completion tokens | Accepted slider-write coalescing and unreadable-preferences notice, reproduced both with failing scene tests, then fixed. Rejected the suggested hunt focus restoration: a real Space-key regression proves that leaving focus on Settings steals dodge input |
| Player UI, pause/input ownership, settings/audio/FX integration and flash lifecycle | Coordinator implementation | Real scene tests include nested pause ownership, persisted controls, immediate camera neutral and reduced damage/victory flashes |

Reusable local worker command is stored privately alongside the run artifacts, outside the public repository. It reads the existing OpenCode model configuration, uses bounded low-reasoning requests and returns proposals only. It never automatically applies code or publishes. Failure/timeout transfers the task to the coordinator. Raw prompts/responses remain private because they can contain machine-local paths/context.

Accepted worker run IDs and actual API usage:
- `20261202T174431Z`: `gx10-current`, {"prompt_tokens": 756, "completion_tokens": 635, "total_tokens": 1391, "prompt_tokens_details": {"cached_tokens": 0}, "completion_tokens_details": {"reasoning_tokens": 62}}
- `20261202T174913Z`: `gx10-current`, {"prompt_tokens": 687, "completion_tokens": 932, "total_tokens": 1619, "prompt_tokens_details": {"cached_tokens": 0}, "completion_tokens_details": {"reasoning_tokens": 370}}

No valuation or commercial success is claimed. Quality acceptance remains governed by real tests, rendered inspection and target-device/player evidence.

## Original quadruped craft follow-up
- `20261203-bristleback-legs`: existing GLM returned a pure two-link IK and foot-target source proposal in 32.61 s (254 prompt / 1531 completion tokens). Parent independently tested planted stance against body travel, IK segment lengths/reach/bend, loop continuity and swing bounds. A new contact-velocity test failed: the proposed sine height stopped abruptly at ground contact. Parent changed height to squared sine; all five tests passed. Forward trajectory is position-continuous, not velocity-continuous; the worker's broader C1 claim was rejected.
- Coordinator authors original anatomy/rig/clips, checks actual exported motion and handles presentation integration. Initial rendered inspection caught torso winding and rearing-axis mistakes; exported rig tests reproduced wrong anticipation and a running hoof dip, then passed after correction and60Hz baking.
- `20261203-bristleback-review`: larger 14,424-token context exhausted its 3,500-token completion budget entirely in reasoning (103.32s) and produced no review content. This is a failed review, not approval. Coordinator took over and used the requesting-code-review skill's fresh reviewer. It found death/interrupted-recovery pose snapping; both reproduced in actual exported-rig scene tests and were fixed before publication.
- Fresh reviewer rechecked the corrected hierarchy/transition logic, independently ran `bristleback_craft.gd` with Godot 4.7.2 (exit 0, 0 failed), and approved with no remaining Critical/Important findings. Coordinator remains responsible for the final full check/export and release artifact.

## Forest craft worker and coordinator ownership
- `20261203-forest-anchor`: GLM returned the pure exterior-anchor placement proposal in 26.84 s (231 prompt / 1206 completion tokens). Coordinator reviewed the negative-radius clearance logic, removed an unnecessary global class name and corrected an ambiguous comment. Deterministic selection, invalid inputs, impossible placement and sampled footprint exclusion pass. The helper is used for the exterior camp beacon; primary landmark islands use authored shared component data after actual camera inspection rejected exterior-only placement.
- Coordinator authored regional ground/boundary treatment, original fronds/landmarks/camp, licensed tree batching and camera cutaway. A fresh reviewer found overbroad collision and blocked roaming goals; the coordinator reproduced/fixed them. Its independent movement probe then found a real valid-goal detour failure; coordinator added a cached obstacle-aware navigation adapter and reproduced all failures before the fix. Reviewer independently verified four original crossings and 85 additional routes, then approved the navigation fix. Separate cutaway review found no major issue and independently ran the scene test.

## Hunter motion craft
- `20261203-hunter-phase`: existing `gx10-current` returned a pure phase sampler in 14.24s, 233 prompt / 672 completion tokens (8 reasoning). Coordinator reviewed boundaries/non-finite handling and integrated after failing stub tests; all three new tests passed. Existing reviewed planar IK also supports the offline 3D limb solver.
- Coordinator authored four role weapon/motion exports, visible presenter/integration and actual skeleton/skinned-geometry checks, and corrected palm/finger axes and a two-handed hammer reach defect from inspection/tests.
- Fresh independent reviewer found a frozen finishing strike when results stopped authoritative ticks. Four regression cases reproduced it, then passed with presentation-local terminal recovery; no simulation tick mutation. Final re-review is recorded in the craft report.

## Hunt debrief
- `20261203-debrief-rows`: `gx10-current`, 6.48s, 214 prompt / 301 completion tokens (5 reasoning). Bounded pure reward-row formatter, no IO/mutation. Coordinator reviewed source; three failing stub checks became green for type/count filtering, deterministic order and unchanged input.
- Coordinator owns UI, actual-save reporting/navigation and early-departure carve safety, all-six-species upgrade fix, scene/layout/render verification and review remediation. Endpoint/model configuration remains unchanged.

## Hunter equipment craft
- `20261203-garment-weights`: gx10-current, 5.50s, 209 prompt / 266 completion tokens (5 reasoning). Pure smooth torso/thigh partition with finite/type/bounds guards. Coordinator reviewed source and ran four failing-stub/green tests for anchored seam/hem, partition/monotonicity, smooth endpoint derivative and invalid geometry.
- Coordinator authored geometry, atlas and runtime integration; inspected/corrected shoulder and belt fit, rejected a pose-changing export shortcut and rebuilt from original source. All 11,760 sampled transforms match exactly. Fresh reviewer independently confirmed those artifacts/logs and found no residual Important issue. Endpoint/config unchanged.

## Combat framing
- `20261203-perspective-fit`: gx10-current,27.53s,408 prompt/1339 completion tokens (414 reasoning). Pure feasible-center-interval perspective proposal. Coordinator reviewed and integrated after a failing real-projection stub; added bounded growth, actor-specific regions, fixed-center head guard and actual camera-offset checks.
- Coordinator owns bind-space cache generation/current-pose integration,42-degree composition, smoothing/hold/fade/teleport behavior, coach reservation, attachment-scale correction, visual-ground repair and all static/moving/render/export evidence. Independent re-review reproduced passing motion/projection/ground/open-world checks. Endpoint/model configuration unchanged.

## 20261203-monster-palettes
- Task: bounded exact-name semantic material colour/roughness proposal for four blanket-tinted monsters.
- Actual fixed served model gx10-current through the existing OpenCode configuration;253 prompt/864 completion tokens (15 reasoning),19.04s. Raw proposal/metadata remain in private worker storage.
- Parent reviewed, changed roughness/contrast, corrected guessed Sporeling cap/body mapping from actual renders, wrote integration/tests, and retained all release authority. No automatic worker application, runtime AI or endpoint/config change.

## 20261203-emberwing-patterns
- Actual gx10-current proposal request:161 prompt/1567 completion tokens (419 reasoning),38.54s through existing OpenCode provider config. No endpoint/config change.
- Proposed groove helper returned0.4787/0.0 for its own expected<0.02/>0.85 samples. Rejected. Coordinator takeover produced continuous nearest-cell field, genuine failing-stub groove tests, UV-only/baked artwork, source-preserving integration and acceptance. Raw proposal/metadata stay in private worker storage; no automatic application or runtime AI.

## 20261203-ability-glyphs
- Actual gx10-current19-icon SVG proposal:320 prompt/1662 completion tokens (13 reasoning),34.66s, through existing OpenCode provider settings.
- Coordinator validated allowed elements/attributes, inspected rasterized/in-game art, changed shield interiors/blink/margins, wrote semantic mapping, font wrapping, HUD/status work and all acceptance. Raw worker context/proposal stays private. No automatic application, endpoint/config changes or runtime AI.

## 20261203-safe-viewport
- Actual gx10-current mapping proposal:204 prompt/735 completion tokens (154 reasoning),16.47s, through the existing provider config.
- Coordinator implemented/reviewed clipping, physical origin and logical scale; added finite/invalid guards and corrected its impossible zero-logical-width example. Coordinator owns mobile adapter, input/camera/modal integration, tests and release. No automatic application, serving/model config change or runtime AI. Raw context/proposal stays private.

## 20261203-golem-noise
- Actual gx10-current deterministic 3D value-noise proposal:172 prompt/1642 completion tokens (6 reasoning),35.91s through existing provider settings.
- Coordinator reviewed and tested bounds/negative lattice continuity/seed variation, accepted the pure offline helper, and authored stone fractures, strata/lichen, moss palette, UV-only/source-preserving bake and runtime integration. Raw proposal/metadata stay private. No endpoint/config change or runtime AI.

## 20261203-warning-polygon
- Actual gx10-current pure GDScript footprint proposal:203 prompt/1898 completion tokens (542 reasoning),43.27s through existing provider settings.
- Actual lane tests failed: backwards DOWN axis and unconditional radius validation rejected its own radius0 lane example. Coordinator corrected those cases and full-sector handling; authored all mesh/shader/target design/integration/verification. No automatic application, runtime AI or serving/config change; raw proposal stays private.

## 20261203-terrain-periodic
- Actual gx10-current proposal: 166 prompt / 1,377 completion tokens (15 reasoning), 34.20 seconds, through existing provider settings.
- Incomplete runnable implementation; inspection found a cells-unit period despite a claimed one-unit period and overclaimed exact far-float equality. Coordinator replaced the helper with tested modulo-unit scaled quintic interpolation and tolerance-based continuity/repeat checks, authored all ground texture/height/normal art and integration. Raw proposal stays private; no endpoint/config change or runtime AI.

## 20261204-home-layout
- Actual gx10-current pure layout proposal: 210 prompt / 676 completion tokens (11 reasoning), 14.28 seconds through existing provider settings.
- Actual tests rejected its doubled preview reservation (620 instead of 920 at 1280 width). Coordinator corrected the bounded policy and authored all home/navigation/safe-area/showcase/settings work and validation. Raw context/proposal stays private; no automatic application, runtime AI or model/endpoint change.

## 20261204-vanguard-target
- Actual gx10-current pure profile-sampling proposal:177 prompt/1411 completion tokens (6 reasoning),25.37 seconds through existing provider settings.
- Accepted bounded/clamped profile interpolation after reviewing validation and immutability cases. Coordinator added an extreme finite-height test, reproduced overflow/NaN and corrected interpolation with scaled heights and weighted endpoint blending; six helper checks pass. Coordinator authored all outfit/weapon/material/animation integration and preservation/pose/render QA. Raw proposal stays private; no automatic application, runtime AI or endpoint/settings change.

## 20261204-bristleback-fur and review
- Fur mask:240 prompt/2612 completion tokens(299 reasoning),59.98s. Accepted after coordinator reproduced regular blank rows and added deterministic root-phase jitter plus counterexample/extreme tests. Coordinator authored all paint/UV/bake/runtime work.
- Separate code-review request:4726 prompt/3500 reasoning tokens,97.2s, returned empty content. No review approval or code is attributed to that run; coordinator took over. Fresh read-only agent review was partial before a session usage cap, not a completed approval. Raw responses remain private; endpoint/model serving unchanged.

- Follow-up independent review after the stated reset completed the corrected crest/surface pass; no Critical/Important code issue. Its capture-size evidence finding was fixed/rechecked. Empty GLM review is still not counted as approval; fresh reviewer evidence is recorded separately in BRISTLEBACK_SURFACE_REPORT.md.

## 20261204-forest-bark
Actual gx10-current (active GLM-5.3-Flash EXL3 4bpw, TP=2) bounded pure offline bark_groove proposal:137 prompt/1228 completion tokens(633 reasoning),30.26s. Parent reproduced finite1e308 trig overflow, added modulo reduction, narrowed the profile and authored all original material/geometry/integration. Four finite/invalid/periodic/seam/meander checks pass. No external artwork, automatic code application, runtime AI or model/endpoint change. Raw prompt/response/active metadata retained privately under ignored build/worker-audits/20261204-forest-bark, outside exported resources.

## 20261205-staff-crescent
Actual gx10-current bounded offline outline request220prompt/3000completion tokens(all3000reasoning),74.38s returned empty content. No code/review accepted. Parent takeover authored/tested crescent geometry math and all model/pose/integration work. Raw prompt/response retained privately under ignored build/worker-audits/20261205-staff-crescent, outside exported resources; no runtime AI or model/endpoint/settings change.
