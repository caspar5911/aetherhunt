# 0012 - Pose-aware fixed combat framing

Status: accepted,2026-12-03.

Use current bone-transformed art bounds and a pure perspective fitter instead of one monster-size heuristic. Offline bind-box generation covers positive-weight skinning without runtime vertex scans; source hashes and posed-vertex QA catch stale or incorrect caches. Reserve heads/feet separately so the full outer box need not consume the central phone combat region. The fixed pitch is42 degrees, yaw0; island-edge lens clamping must not rotate the input basis. Extend visual ground only, preserving simulation and collision dimensions.

Frame at render priority100 after current actor poses/shake; cutaways run at120 using the new camera. Dynamic QA must await the real callback.

Exponential follow, a brief zoom-out hold, teleport snap, smooth distant-target fade and urgent outward head correction protect moving composition. The first-hunt coach supplies a logical-pixel top reservation only while visible/unfinished. Distant tracking arrows also apply to clearing lunges. Actual projection/animation/terrain/render evidence is required; static snapped fits alone do not prove moving visibility or foliage occlusion. Phone performance and player acceptance remain separate gates.
