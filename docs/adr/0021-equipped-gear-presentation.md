# ADR 0021: equipped gear identity and presentation

Status: accepted, preview implementation.

Crafted items previously affected derived stats but not the hunter model or party snapshot. The existing valid profile remains the source of truth: four fixed recipe IDs (weapon, helm, body, boots) resolve through equipped owned items and known recipes. A selected weapon only receives its matching recipe. Unknown/extra/mistyped fields are rejected on the wire. Client commands/join cannot select gear. The save schema, economy, damage and ownership rules stay unchanged.

Protocol 5 (`combat-2+progression-2+gear-1`) adds this strict descriptor to each authoritative hunter snapshot. Matching client/server versions are required; no live service is deployed/restarted. This is network presentation data, not an integrated co-op UI claim.

Split existing authored equipment index triangles by dominant summed skin influence into body/head/lower-leg material surfaces. Retain all original binary bytes, attributes, rig and animation; production model export applies the same idempotent postprocess. Use six small project-authored dye atlases with shared original physical maps. Small original head trophies distinguish helmets even on kits whose original armour has no head triangles. Four kits preserve their existing silhouettes and hand contacts; this is not bespoke full-set armour anatomy.

Each hunter owns its material overrides and trophy nodes. Clear restores original textures/colours/emission; effects restore current equipment emission. Same-kit preparation refreshes appearance without replacing the actor. Trophies join full/head camera bounds. Keep palettes preloaded, physical maps unchanged, no runtime AI/vertex scans. Six mipmapped compressed atlases and at most three armour surfaces have explicit costs; native performance remains unmeasured.

Close-up A/B captures exposed old inflated outline shells intersecting at skinned joints. Drop that next pass for skinned meshes; rigid weapons retain it. Prefer the clean existing mesh silhouette to the observed dark joint artefacts.
