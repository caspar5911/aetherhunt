# Emerald Forest craft milestone

Owner's ongoing comprehensive quality goal and original graphics request authorize this work. Current rendered audit: areas share a generic floor, nest has a hard circular patch and fake walk-through mounds; repeated fern stars and spherical crowns dominate. The camp shelter also looks solid but has no authority collision. Improve the actual map and navigation readability rather than adding more disconnected content.

## Direction
Preserve the five-area loop, monster start, fixed MOBA camera and four weapon/six species contracts. Warm inhabited camp, sunlit meadow, cool moss grove, lush hollow and scuffed earth/root nest. Reuse the recorded CC0 broadleaf meshes in batched forest trees; original fern fronds and authored landmarks distinguish each area. Place large noninteractive landmarks outside the walkable union with verified footprint clearance. New shelter blocker is explicit shared world data and rendered/physical geometry, not client-only collision. Ground biome/boundary transitions derive from the same world areas/paths. Keep the fight centres clear and all monster-size routes traversable.

- [x] Use a bounded GLM worker for clearance placement math; validate/fix/take over.
- [x] Add tests proving footprint exclusion, unchanged routes and shelter authority/physical agreement before implementation.
- [x] Implement regional ground/edge treatment, proper frond geometry, batched broadleaf trees, original landmarks/camp/nest craft.
- [x] Inspect before/after actual area and encounter captures; fix occlusion, misleading floors and placement defects.
- [x] Fresh review, scene/gameplay/nav/occlusion checks, final full checks/export and signed APK.
- [ ] Publish preview and verify downloaded APK.

Physical POCO F9 Ultra performance/touch/heat and human repeat-hunt evidence remain pending. No model endpoint changes, paid services/assets or main merge.

## Render-driven placement revision
Initial play-camera captures showed that large exterior landmarks were clipped or too easy to miss. Move the four primary landmarks into authored clearing-side islands with shared authority/scene blockers, off centre-to-centre routes. Keep only the camp edge beacon and small exterior dressing on footprint-excluded anchors. Capture this actual revised layout; do not accept the earlier exterior-only arrangement as the quality goal.
