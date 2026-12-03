# Encounter ground indicator craft

## Visible change

Fine interrupted gold target brackets and small cardinal diamonds replace the thick raised yellow torus. A dark underlay helps contrast on bright ground. This remains visual target selection, not a collision or attack-radius indicator. Existing visibility/death and target-follow behavior remain in main.gd.

Attack warnings now show a clear fixed boundary around the complete source footprint from the first event, a subdued interior, and continuous outward progress. No pulsing, bloom, texture, screen flash or runtime AI is added. Source attack_shape dimensions, origins, heading, target circle positions and cross geometry drive the renderer; simulation/collision/authority/timing stay unchanged. Existing harmless regrowth warnings retain their current warning treatment; semantic differentiation is future work.

## Implementation and provenance

`ground_footprint.gd` supplies canonical local polygons; `ground_warning.gd` builds one combined surface with fill/boundary UV attributes and one ordinary unlit alpha shader. Position/facing/progress update transforms/uniforms rather than allocating two ImmediateMeshes each windup frame. A real footprint-dimension change (including broken tusks reducing a sweep radius) rebuilds the mesh. Cross geometry is the union for the simulation's four equal perpendicular lanes, avoiding alpha stacking at the centre. Border strips stay inside the source footprint; circle/sector arcs use96 subdivisions. Headless geometry and real driver-rendered shaders are both checked. Alpha border strips still overlap their own background locally; this does not claim zero overdraw.

The local gx10-current worker proposed pure footprint code:203 prompt/1898 completion tokens (542 reasoning),43.27s, private run20261203-warning-polygon. Actual tests rejected its backwards lane and unconditional radius validation (which returned empty for its own radius0 lane example). Coordinator corrected both, handled full-circle sectors, and authored the renderer/shader/target artwork, integration and all acceptance. No model/endpoint/config changes, external artwork or paid service. See GLM_WORKER_LEDGER.md.

## Evidence and costs

New tests initially failed against the old warning renderer and raised target torus; the worker-helper errors and a repeated-invalid-cross stale-mesh error were separately reproduced and fixed. Tests check38,304 transformed vertices (plus every triangle centroid and independent occupancy probes) and cover actual six-species attacks at initial/middle/final progress, moved marked circles, changed heading/origin, uniform and mesh isolation/reuse, broken-part geometry changes, cross union occupancy, first-event availability and active/stagger/interruption/death/recovery cancellation. Every transformed mesh vertex and triangle centroid must stay within source shape tolerance. Independent grid occupancy checks ensure containment cannot hide an incorrectly shrunken warning; curved tessellation is allowed only within1cm. Target triangles include index-buffer counts in their budget.

Actual original/new circle/sector/lane/cross captures at5/50/95% and standard/wide aspect, plus Compatibility captures, were inspected. Full source boundaries read early; target brackets free more visible ground than the torus. Mobile Vulkan and Compatibility runs use desktop llvmpipe and do not establish physical Android frame time, heat, touch feel or colour/readability acceptance. POCO remains unavailable.

One warning surface replaces two surfaces. Warning geometry can have more triangles than the former coarse32-segment fill, balanced by source-shape smoothing and avoiding per-frame mesh builds; actual measurements: target2048 to264 triangles; warning circle288, lane12, representative sector294, cross36. The former circle warning used64 total triangles across two32-segment surfaces; it was rebuilt every windup sync. There is one custom alpha shader and no texture sample. These source-level costs are not a measured FPS improvement.

Fresh independent read-only review found no Critical/Important/actionable Minor finding, independently reran both new suites and inspected original/new/early/late/cross images. Final `GODOT=/home/casparlzk/.local/bin/godot tools/check.sh --export` passed exit0:96 GDScript units,32 Python art checks, both new footprint suites, existing scene/camera/safe-area/material/motion checks, three bot hunts, saved forest rewards, separate two/four-client authority, six storage checks and actual progression service restart/retry. Web and Android exports passed.

Android0.25.0-quality13/code45 APK42,701,702 bytes; v2/v3 signature verified; SHA-256 `f3c64f75fb3c161eb70664041debc6160b3f2b87c42a60727a5b7a603c1af499`. Publication/download verification follows.
