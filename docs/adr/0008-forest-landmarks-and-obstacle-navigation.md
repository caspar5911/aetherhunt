# ADR 0008: forest landmarks, shared component collision and cached detours

Status: accepted under the owner's comprehensive game-quality direction, 2026-12-03.

Make the existing five-area forest readable through distinct ground treatment, landmarks and foliage. Initial camera captures showed exterior-only hero landmarks were clipped or easily missed, so four primary landmarks now occupy authored clearing-side islands, away from the connecting centre routes. The camp beacon remains outside the walkable union. No new content purchases or map/weapon/species expansion.

The world's data owns each solid landmark component and the shelter footprint. Both authority circles and matching physics cylinders come from those definitions. Whole-island cylinders were rejected after review because they blocked visibly empty ground. Low stump-root litter is intentionally walk-over dressing.

Existing centre-route navigation ignored scenery and stalled on legal destinations behind the new tree. Add a pure cached AStarGrid2D adapter: one-metre four-way cells, conservative body clearance, bounded route cache, exact circle/walk-shape look-ahead checks, and revision invalidation. Keep the existing FSM and combat rules; roaming rejects blocked destinations. No scene physics or runtime AI service participates in authority decisions.

Landmark cutaway is presentation only. Camera-to-hunter body/head bounds tests gradually remove occluding upper geometry with opaque dithering; grounded bases remain visible and collision does not change. The shader preserves current untextured landmark color, roughness and emission. Physical-phone performance is still an independent gate.
