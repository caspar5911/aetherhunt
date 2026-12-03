# Ground indicator craft implementation plan

> For agentic workers: use superpowers:executing-plans inline; one fresh read-only review at completion.

**Goal:** improve every encounter's target and attack-ground presentation, keeping exact simulation shape dimensions/orientation/timing and clear threat readability.

**Architecture:** replace the target torus with a fine segmented gold bracket mesh. A reusable warning MeshInstance3D builds local geometry once per canonical shape/dimensions, moves/rotates with the authoritative world footprint, and uses one ordinary unlit alpha shader with progress uniform for calm background, a clear fixed boundary and inward-to-outward progress. Boundary strips stay inside the hit footprint. Circle/sector/lane/cross remain supported; cross is a combined mesh rather than four draw calls. No textures, bloom, pulsing or runtime AI.

**Tech:** pinned Godot4.7.2/GDScript, existing Mobile and Compatibility renderers; reviewed local GLM bounded polygon-helper proposal.

**Design decision:** original jade/gold target identity and warm red/ivory danger, with geometric silhouette and temporal fill as additional cues. Keep the fixed camera and simulation/collision/network contracts unchanged. Preserve _telegraph visible/hide lifecycle; retire the second warning fill mesh only after existing captures/tests are adapted. No inference of native FPS/heat; POCO unavailable.

- [x] Establish original target/windup captures for circle/sector/lane/cross. Read actual attack_shape and lifecycle; create failing actual-view tests for boundary dimensions, world transform, windup progress and cancellation/death, shared material/mesh isolation and mesh reuse across changing position/facing.
- [x] Ask/review/test local gx10-current polygon helper; parent takeover if incorrect. Implement warning/target geometry and shader, integrate in main/monster view. Validate triangle winding/bounds and source footprint correspondence, all species attacks at initial/mid/final progress and dynamic target/facing/cross changes.
- [x] Inspect actual standard/wide danger/target/combat renders in Mobile and Compatibility. Refine readable widths/colour/fill; meaningful shader diagnostics checks. Fresh independent review and fix important findings.
- [ ] Full checks/export, signed preview and downloaded checksum verification; source/provenance/explicit draw/triangle costs and unresolved native/player gates recorded. No main merge or service changes.

Acceptance does not equate passing tests with premium quality: actual ground presentation must read better than old captures and still communicate full danger footprint before impact.
