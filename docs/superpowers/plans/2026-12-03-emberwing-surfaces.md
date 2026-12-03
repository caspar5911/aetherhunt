# Emberwing authored surfaces implementation plan

Goal: add original baked scale/wing/horn surface identity readable at the fixed phone combat camera; source shape and motion remain unchanged. Owner delegated continuous redesign choices. Coordinator chooses bounded Emberwing visual target before extending to more creatures.

Approaches: runtime procedural shader (adds fragment cost and skinned-space issues); Blender roundtrip/unwrap (risk to recorded rig poses); chosen Blender UV-only temporary mesh unwrap, deterministic GLB attribute remap and offline rest-space bake (preserves source animation/accessor bytes and yields ordinary PBR textures). The source UVs all equal(0,1); texture assignment alone cannot work. Padded Smart-UV islands on an unrigged temporary mesh permit continuous 3D-authored colour/roughness across triangle boundaries without touching source vertex positions/weights. UV seam splitting increases indexed vertex count is an explicit cost, capped and recorded; no added triangles or surface passes. One1024-square albedo and ORM set for body/membranes; eyes and horns retain material separation. Metallic0. No new dependencies beyond existing Python/Pillow. No runtime AI, paid services, endpoint or gameplay changes.

- [x] Bounded local GLM groove helper proposal; review continuous sampling and colour/roughness artwork at real model scale.
- [x] Test remap preserves every source vertex position/normal/joint/weight and all animation/skin/node bytes; islands have gutters, valid coverage, texture budget, deterministic files. Reproduce known-texture erasure before preserving authored maps.
- [x] Bake derived aether/emberwing.glb/maps, integrate source material retention, regenerate framing metadata and portraits. Actual engine bone poses/geometry/camera/feedback and standard/wide/animated renders must pass.
- [ ] Fresh review, full checks/export/signature and downloaded preview verification; update provenance and remaining native/art gates.

Review focus: chart seams/mip bleed; roughness channel import; colour-space multiplication; deformed UV continuity; shared source material mutation. Native POCO performance/heat and real-player art acceptance remain open.
