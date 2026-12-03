# Hunter equipment craft

Owner's ongoing redesign/quality instruction delegates implementation. Coordinator implements inline, local GLM supplies bounded mathematical assistance, fresh review before publication. Preserve the same hunter/weapon-kit structure, rigs, gameplay, contact timing and endpoint.

Existing three hooded kits share one bulbous shoulder/breastplate/tube-cloak accessory mesh. Replace those additions with authored polygon profiles and skin-weighted cloth, retaining recorded CC0 base body/rig and motion. Vanguard: asymmetric layered shield-side armor and fitted breastplate; Staff: narrow mantle, high collar and long split coat; Crusher: broad layered pauldrons, leather apron/belt; Marksman: light asymmetrical vest/coat and ammunition gear. Common jade/ivory/bronze with controlled kit accent. These are weapon-loadout identities, not new classes or claimed cosmetic progression.

- [x] Measure actual imported rest bones and render baseline; GLM bounded cloth weight helper with meaningful boundary tests.
- [x] Author explicit plate/garment profiles in tools/art/hunter_equipment.py, integrate build_hunter_motion.py and rebuild four role GLBs/catalog. Remove only old accessory meshes, not base anatomy. Skin flexible cloth to torso/leg roots; no runtime cloth simulation.
- [x] Preserve differentiated metal/leather/cloth shading at runtime; geometry/material/deformation checks across actual imported animations, existing grip/stance/contact checks and gameplay-camera captures.
- [x] Rebuild/inspect portraits; provenance/hash/budget record, independent review and full check/export; publish only checked Android preview.

Acceptance: visibly distinct equipment silhouettes front/back and in fixed gameplay camera; fitted seams rather than floating primitive lumps, intact hands/weapons/animations, no zero-area/inverted faces or buried coat hems, measured mesh/material budgets. Run cloth deformations at ready/run/attack/dodge/death; document any limits. No paid assets or runtime AI. Phone performance/heat and real-player art acceptance remain pending; no completed commercial-quality claim.
