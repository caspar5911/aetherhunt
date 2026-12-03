# Combat camera framing

Owner's continuing quality/redesign instruction delegates implementation, retaining fixed MOBA input orientation and authoritative gameplay. Coordinator implements inline with bounded local GLM math and fresh review.

Evidence: current camera assigns 3m size to every non-colossus; actual Emberwing render clips its head behind HUD. Geometry measurements also exposed Bogfrog eye/Gloomling horn BoneAttachments inheriting 230x/210x world scale while compensating only model scale2.3/2.1. Added parts are tens of metres away; fix before using actual art bounds. Current world lens clamp can alter look_at angle at boundaries.

- [x] Real scene regressions for metre-scale/head-adjacent breakable attachments; fix rig scale compensation and verify actual render/break behavior.
- [x] Measure source-model bind-space envelopes, cache compact per-species/bone bounds and verify them across representative animation poses; no per-frame skinned-vertex scan. Include ground warning/target footprint and preserve flying hover.
- [x] GLM pure perspective fit helper with independent real Camera3D projection tests; fit actors into a phone combat region, stable default orientation, smooth distance-based transition to exploration, exponential follow smoothing and snap/reset behavior. Keep existing wheel zoom limits and fixed input basis.
- [x] All-six-species/all-four-kit/approach-side, ranged reach, extreme map edge, target-loss, frame-time and transition checks; actual standard/wide captures, provenance/docs, independent review and full checks/export before a preview.

Fit should use actual 3D bounds and the viewport aspect, with margins for HUD and thumb controls; compact monsters need not inherit the colossus zoom. Bosses remain large relative to the hunter; measured fitting/readability improves framing but is not native-device FPS or finished art acceptance. No gameplay, reward, network, model-serving or paid-service change.
