# ADR0017: source-preserving baked Golem surfaces

Status: accepted under owner quality-work authorization,2026-12-03.

Use ordinary shared1024-square albedo/ORM textures for original weathered stone/lichen/moss over existing Golem geometry. Preserve cyan crystals and armour/core simulation cues. A reusable UV-only baker retains source rig/animation/non-UV attributes, with existing Emberwing byte/pixel output regression. An unrigged temporary unwrap may weld coincident vertices; source geometry never does. Match triangle corners geometrically after Blender operations. Reject overlaps, insufficient packing and stale source caches before writing art.

This adds UV seam vertices and two texture samples per textured surface; no new triangles/material passes or runtime procedural shader. Full original anatomy and physical phone acceptance remain separate open work. See MOSS_GOLEM_SURFACE_REPORT.md.
