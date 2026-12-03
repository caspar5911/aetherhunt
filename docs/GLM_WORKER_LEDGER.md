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
