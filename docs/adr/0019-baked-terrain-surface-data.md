# ADR 0019: world-scale baked terrain data

Status: accepted under owner continuous quality authorization, 2026-12-03.

Use two shared 512-square linear data maps at 8 metres per repeat to add original moss, earth, litter and shallow relief. Preserve existing broad/region/path/camp/pool/walk masks and all physical/authoritative geometry. Detail RGBA channels carry tone/tone/litter/roughness; relief RGB encodes world-X/Y-up/Z normals derived from authored height. Transform normals into view space, use repeated mipmapped sampling and preserve the existing matte lighting model.

Costs are two texture samples and map storage; this is a visual improvement without a native performance claim. No runtime procedural micro-noise loops, new ground draw or collision change. See TERRAIN_SURFACES_REPORT.md.
