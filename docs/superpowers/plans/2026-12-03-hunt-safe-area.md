# Hunt safe-area implementation plan

Goal: keep hunt UI, touches and tracked actors out of mobile cutouts/system bars while retaining desktop full-screen behavior and existing control ownership. Owner continuous quality delegation applies.

Architecture: pure physical-display/window-to-logical-viewport mapping, mobile-only DisplayServer adapter, and one Main application method for the hunt controls. Apply safe anchors/offsets to HUD/touch/coach/pointer/settings without moving full-screen decorative FX or changing node paths. Convert raw viewport touches to Control-local coordinates; reject new fingers outside the usable rect but retain drag/release ownership. Reset inputs and queued actions if geometry changes. Camera maps fit regions to the same viewport-safe rectangle and keeps head clearance in absolute viewport units. No simulation/reward/model-serving changes.

Approaches considered: move only HUD (leaves incorrect touch/camera coordinates); crop the entire rendered viewport (loses decorative screen coverage); chosen inset interaction/display layer with explicit coordinate transforms and fitted actor regions. Native OS reading remains unverified until an actual device is available.

- [x] Bounded local GLM pure mapping proposal; RED/GREEN scaled/origin/intersection/invalid coordinate tests.
- [x] Actual scene translated touch/aim/cancel/release/exclusion and geometry-change reset regressions; integrate mobile adapter and shared hunt layout while preserving node paths.
- [x] Match camera/head/feet/pointer framing to synthetic cutouts; verify HUD/settings/debrief/coach controls and standard/wide captures, then independent review.
- [x] Full existing checks/export/signature and downloaded preview verification. Record synthetic versus physical evidence explicitly; keep native phone acceptance open.
