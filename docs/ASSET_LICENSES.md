# Asset and tool licence register
Every asset in the game and every tool or model used to make one is listed here: source, licence, date, purpose.
Nothing ships without an entry. Evaluation-only material (e.g. sample motions bundled with AI tools) never ships.

## Game assets
| Asset | Source | Licence | Added | Notes |
|---|---|---|---|---|
| Greybox world, hunter and Bristleback stand-in (meshes built in code) | original, this repo | project | 2026-12-01 | Godot primitive meshes; no external files |
| `game/icon.svg` (placeholder app icon) | original, this repo | project | 2026-12-01 | to be replaced by final key art |
| Default UI font | Godot engine built-in fallback font | MIT (Godot) | 2026-12-01 | replace with a chosen font later; check its licence |
| `game/assets/models/monster_dino.glb` (Bristleback's model) | Quaternius, "Dino", poly.pizza/m/wuerCFCWNR (static.poly.pizza/1c1ae302-b948-4de4-961a-44f762b722cf.glb) | CC0 1.0 (as listed on the model page, 2026-12-02) | 2026-12-02 | animated (Idle, Walk, Run, Punch, Weapon, Jump, HitReact, Death…); SHA-256 `19b9a384…63ef`; unmodified file, tinted/animated in code |
| `game/assets/models/monster_orc.glb` (Moss Golem's model) | Quaternius, "Orc", poly.pizza/m/5vO2YJsPEf (static.poly.pizza/52a479b3-a635-4a23-92cb-6697eaa5eed5.glb) | CC0 1.0 (model page, 2026-12-02) | 2026-12-02 | animated, same set; SHA-256 `fb5d9da1…b19f`; unmodified |
| `game/assets/models/monster_frog.glb` (Bogfrog's model) | Quaternius, "Frog", poly.pizza/m/37wofOCOzG | CC0 1.0 (model page, 2026-12-02) | 2026-12-02 | animated, same rig and animation names as the dino (Idle, Walk, Run, Punch, Weapon, Jump, Jump_Land, Duck, HitReact, Death); SHA-256 `e649e238…2309`; unmodified, tinted/animated in code |
| `game/assets/models/monster_gloomling.glb` (Gloomling's model) | Quaternius, "Blue Demon", poly.pizza/m/S7jYW6Amye | CC0 1.0 (model page, 2026-12-02) | 2026-12-02 | animated, same rig and animation names as the dino; SHA-256 `6a8e743d…f87c`; unmodified, tinted/animated in code |
| `game/assets/models/monster_emberwing.glb` (Emberwing's model) | Quaternius, "Dragon", poly.pizza/m/3rUm1cN3yp | CC0 1.0 (model page, 2026-12-02) | 2026-12-02 | animated (Flying_Idle, Fast_Flying, Headbutt, Punch, HitReact, Death — a flyer's set); SHA-256 `f660d8f4…8f3a`; unmodified, tinted/animated in code |
| `game/assets/models/hunter_marksman.glb` (the Marksman's model) | Quaternius, "Animated Woman", poly.pizza/m/qJ2gsTUBHL | CC0 1.0 (model page, 2026-12-02) | 2026-12-02 | animated (Idle_Gun, Gun_Shoot, Run_Shoot, Roll, HitRecieve, Death — a shooter's set); SHA-256 `a2212729…dca8`; unmodified, animated in code |
| `game/assets/models/monster_sporeling.glb` (Sporeling's model) | Quaternius, "Mushroom King", poly.pizza/m/grnFTziU8u | CC0 1.0 (model page, 2026-12-02) | 2026-12-02 | animated, same rig and animation names as the dino; SHA-256 `45bbb9d6…2e09`; unmodified, tinted/animated in code |
| `game/assets/models/marksman_rifle.glb` (the Marksman's rifle) | Quaternius, "Sniper Rifle", poly.pizza/m/TKaBjAEofL | CC0 1.0 (model page, 2026-12-02) | 2026-12-02 | static prop; carries an internal ×100 node (7.24 m as loaded, scaled to ~1.1 m in code); SHA-256 `7cdce34d…95f3` |
| `game/assets/audio/*.wav` (all 16 audio files: 14 sound effects — swing, hit, break, perfect, hurt, guard, dodge, ult, pickup, rare, won, lost, click, roar — plus the ambience and music loops) | Original work — synthesized by `tools/make_sfx.py` (sine/noise sources with envelopes; the script is checked in and regenerates them) | No licence needed (original); script Apache-free original code | 2026-12-02 | mono 22 kHz 16-bit WAV, ~2 MB total; ambience 15 s and music 31 s loop seamlessly (crossfaded ends) |
| `game/assets/models/hunter_hooded.glb` (the hunter) | Quaternius, "Hooded Adventurer", poly.pizza/m/y9KWOVG21R (static.poly.pizza/3186b8e9-afd5-4d48-846c-b2b530cd23e2.glb) | CC0 1.0 (model page, 2026-12-02) | 2026-12-02 | animated (Idle_Sword, Run, Sword_Slash, Roll, Punch, Gun_Shoot, HitRecieve, Death…); SHA-256 `703d20f5…608b`; unmodified; shield and staff added in code |
| `game/assets/nature/*.fbx` (11 files: CommonTree_1-3, Rock_1, Rock_2, Rock_Moss_1, Bush_1, Bush_2, BushBerries_1, Plant_1, Flowers — the clearing's trees, rocks, bushes, plants and flowers) | Quaternius, "Ultimate Nature Pack" (150-model pack, FBX files extracted unmodified), opengameart.org/content/low-poly-nature-pack-1 (also quaternius.itch.io/150-lowpoly-nature-models) | CC0 1.0 Universal (pack's License.txt: "Public Domain Dedication"; verified 2026-12-02) | 2026-12-02 | static props; scaled in code (trees ×1.9); source pack zip SHA-256 `92daf8b5…ee09` |

Model style chosen by the owner on 2026-12-02: cute cartoon (Quaternius). Rejected during selection: a cube-style
Quaternius pig (not shipped) and a CC-BY 3.0 "Boar" by Poly by Google (not animated; not used).

## Tools and runtimes
| Tool | Version | Licence | Use |
|---|---|---|---|
| Godot Engine | 4.7.2-stable | MIT | engine, editor, export templates |
| Eclipse Temurin OpenJDK | 17.0.21.1+2 | GPLv2 with Classpath Exception | Android build tooling only (not shipped) |
| Android SDK (platform-tools, build-tools 35.0.1, platform 35, cmdline-tools) | see TOOLCHAIN.md | Android SDK License (accepted at install) | build and sign APKs (not shipped) |
| Godot MCP (Coding-Solo/godot-mcp) | evaluated, not installed | MIT | not adopted at P0 (ADR 0002) |
| awesome-gamedev-agent-skills (33 selected) | `93d39af1870675611f2542b4aa417cd42b2314a0` | Apache-2.0; bundled licence/notice retained | development instructions/helpers only; see GAMEDEV_SKILLS.md |
| ForgeSkills (6 selected) | `cefbba0720b58b110a2e8ab36e71e46246ea1e29` | Apache-2.0; bundled licence retained | Blender/asset pipeline instructions only |
| antigravity-awesome-skills (2 selected) | `e4dcf3977b6d1e18a2539f630bd82c2433d283e2` | MIT; bundled licence retained | mobile and game-design instructions only |

## AI tools (development only, never at runtime)
| Tool | Status | Licence (as verified) | Rule |
|---|---|---|---|
| MotionBricks (NVlabs) | to evaluate at P1 | code Apache 2.0; models under the NVIDIA Open Model Agreement (read before use); sample motions evaluation-only | samples never ship; every generated clip logged here |
| ACE-Step 1.5 (ACE-Music) | from P2 | MIT (code and model) | check every track for similarity; disclose AI use where stores require |

## Original forest presentation pass (2026-12-02)
Procedural FastNoiseLite/Gradient ground materials, instanced grass blades/flowers, waystones, shield ornament and head ornaments authored directly for Aetherhunt in GDScript. No downloaded assets, purchases or image-generation service used. Existing Quaternius models retain their recorded CC0 provenance. New source follows the project terms; no separate third-party licence added.
- `game/client/world/forest_view.gd` SHA-256: `d7857ad1147fb98bea2eb9b9a2a7e0ad30997966c541174a35acde558a89d36e`
- `game/client/hunter/hunter.gd` SHA-256: `93bfe4624bf6c2ff602b3a159412852b9283a83590b14246f2bf5919553dc09f`
- `game/client/monster/bristleback_view.gd` SHA-256: `8f3cb47c0159cb200bbac369f8f116c0ab86277a8101bf55cd7fc7e81f678fec`

## Aether forest redesign (2026-12-03)
- Original geometry/costume redesign authored with `tools/art/build_characters.py` in Blender 5.0.1. Existing hunter and Dino assets/animations from the Quaternius CC0 sources already recorded above are the inputs. Golem now uses the same licensed Dino animation rig with an original stone body; it no longer displays the Orc mesh.
- Outputs: `game/assets/models/aether/{hunter,bristleback,moss_golem}.glb`. Original additions remain project-owned; underlying source portions retain CC0. No third-party redistribution licence is changed.
- Portraits: `game/assets/ui/portraits/*.png`, rendered from actual shipped models/weapon appearance by `game/tests/capture_art_portraits.gd`, with transparent backgrounds. Same provenance as source models.
- Terrain shader, procedural forest props, skill symbols and combat trails: original source in `game/client/art`, `client/ui/touch_controls.gd`, and `client/fx/combat_fx.gd`. No paid service, image-generation API or external reference artwork was used.
- Exact output hashes and generation sources: `ART_ASSET_MANIFEST.json`.

## Quality milestone development tools (2026-12-03)
The owner's locally hosted GLM (`gx10-current`) supplied preferences-store and shake-envelope source proposals and a bounded independent review. Coordinator reviewed, corrected and integrated the code, with failures reproduced before fixes. No generated bitmap/model/audio assets, runtime AI, new downloaded assets or third-party runtime dependencies were added in this milestone. Private prompts/configuration are not included in the repository. See GLM_WORKER_LEDGER.md for actual contributions and limits.

## Original Bristleback quadruped (2026-12-03)
`game/assets/models/aether/bristleback.glb` is now entirely original geometry, semantic rig and authored animation, generated by `tools/art/build_bristleback.py`; it replaces the earlier CC0 Dino-derived Bristleback. The hunter/Golem and other species retain their recorded source provenance. Bristleback portrait is rendered from this model. No imported base mesh or animation, downloaded artwork, paid service or image generator was used. GLM supplied the pure planar IK/foot-trajectory proposal in `quadruped_motion.py`; coordinator corrected its contact-height curve and authored all geometry, rig, clips and simulation-phase integration. Exact asset hashes are in ART_ASSET_MANIFEST.json.

## Emerald Forest craft (2026-12-03)
Original runtime-authored stone/wood/rune landmarks, camp foundation/walls/pavers, paired fern geometry, region/boundary ground treatment and scenery-cutaway shader are source under `game/client/art` and `client/world/forest_view.gd`. No external reference artwork, generated bitmap, model download or paid service was added. Existing CommonTree1-3 FBX models retain the recorded Quaternius Ultimate Nature Pack CC0 provenance; the forest now instances their original meshes/materials in MultiMeshes. GLM supplied only the reviewed clearance-placement source proposal; all runtime geometry, navigation and integration were coordinator work. Exact source hashes are recorded in ART_ASSET_MANIFEST.json.

## Hunter motion craft (2026-12-03)
`game/assets/models/aether/hunter_{sword_and_shield,aether_staff,crusher,marksman}.glb` derive from the already recorded CC0 hunter bodies/rigs and locomotion/death/hit/dodge source clips. Original project additions: weapons, Marksman armor, full-body combat/guard/ready/channel poses and weapon-ready locomotion upper-body keys, authored by `tools/art/build_hunter_motion.py`. Reviewed local GLM contributes pure mathematical helpers, not third-party artwork. No paid asset/generation service or copied Mobile Legends material. Four regenerated hunter portraits render those same assets; source portions retain CC0 provenance. Exact artifact hashes are in ART_ASSET_MANIFEST.json.

## Hunt debrief (2026-12-03)
`client/ui/reward_glyph.gd` draws original project-authored vector gem/essence marks; no new bitmap/font/download. Monster portraits reuse registered shipped renders. Local GLM authored a reviewed pure reward-row formatting helper; no image assets or runtime generation from that worker.

## Hunter equipment craft (2026-12-03)
The four `aether/hunter_<weapon>.glb` files retain the already registered CC0 base anatomy/rig/source clips and original motion/weapons. New plate profiles, wrapped shoulder shells, garments, pouches/trim/ammunition geometry are original project-authored work in tools/art/hunter_equipment.py. The two 512x256 `game/assets/textures/equipment/equipment_{albedo,orm}.png` atlases are generated from original mathematical surface patterns by build_equipment_surfaces.py; no third-party image or model generator. Regenerated hunter portraits render those assets. Local GLM supplied reviewed pure garment-weight math; no runtime AI. Exact hashes/budgets appear in ART_ASSET_MANIFEST.json and HUNTER_EQUIPMENT_REPORT.md. Pillow 12.1.1 (MIT-CMU per installed package metadata, existing tool) is pinned for authoring/QA; it is not a shipped game dependency.

Godot-extracted `game/assets/models/aether/hunter_*_equipment_{albedo,orm}.png` copies carry the same original equipment-atlas provenance; each is explicitly hashed in the manifest. They are generated dependencies of the imported GLBs, not separately sourced images.

## Combat framing metadata (2026-12-03)
`game/client/camera/monster_framing.gd` stores numeric bind-space bounds derived offline from the already registered CC0/project model assets by tools/art/measure_monster_framing.gd. No new external art. Frustum fitting uses a reviewed bounded local-GLM proposal plus coordinator integration/guard math; no runtime AI. Render-only ground sizing and original attachment sizing do not add third-party material.

### Monster semantic palettes (2026-12-03)
Original project colour/roughness assignments over the unchanged recorded CC0 monster meshes. Local GLM supplied a bounded palette proposal; coordinator reviewed/adjusted and authored the integration. No external images or new model downloads. Source mesh/rig licences remain as recorded. Rebuilt monster portrait PNGs derive from the shipped models/materials via capture_art_portraits.gd. See MONSTER_MATERIAL_REPORT.md and GLM_WORKER_LEDGER.md.

### Emberwing baked surfaces (2026-12-03)
Derived game/assets/models/aether/emberwing.glb retains recorded CC0 monster_emberwing.glb shape/rig/animations. Original project UV unwrap, scale/dorsal/wing/scute albedo and roughness maps generated by tools/art/unwrap_emberwing.py and build_emberwing_surfaces.py; source-hashed UV data tracked in tools/art/data. GLM proposal failed its own checks and was rejected; coordinator authored final pattern code/artwork/integration. No external image source or paid tool service. Existing CC0 source attribution stays in force. Rebuilt monster portraits derive from shipped models/materials. See EMBERWING_SURFACE_REPORT.md.

### Combat ability glyph family (2026-12-03)
19 original AI-assisted SVG vector icons under game/assets/ui/abilities. Bounded local gx10-current proposed inner markup; coordinator validated/reviewed and altered shields, blink and margins, then authored the kit mapping and in-game integration. No third-party game artwork, external SVG references, paid asset service or runtime AI. Existing displayed portrait licences/attributions unchanged. See COMBAT_INTERFACE_REPORT.md and GLM_WORKER_LEDGER.md.

### Hunt usable-screen presentation (2026-12-03)
Project-authored layout/input/camera code using a reviewed bounded local GLM mapping proposal. No new external art, fonts or model sources; existing asset licences stay in force. Synthetic cutout bands are QA-only overlays and are labelled in captures. See HUNT_SAFE_AREA_REPORT.md.

### Moss Golem baked surfaces (2026-12-03)
`aether/moss_golem_surfaced.glb` derives from the unchanged existing project golem geometry and recorded CC0 source rig/animations. Original project UVs, stone/lichen/moss albedo and roughness maps are generated by tools/art/unwrap_moss_golem.py and build_moss_golem_surfaces.py; source-hashed UV cache is tracked. Existing crystal meshes/materials remain unchanged. Local GLM supplied reviewed pure scalar-noise math only; no external images or paid generation service. Rebuilt golem portrait renders the shipped derivative. See MOSS_GOLEM_SURFACE_REPORT.md and ART_ASSET_MANIFEST.json.

### Encounter ground indicators (2026-12-03)
Original project bracket/diamond target geometry, warning geometry and unlit alpha shader under client/fx. Local GLM supplied a reviewed/corrected pure polygon helper; no external image/model/font source, texture generation or paid service. Existing character/world assets retain their licences. See GROUND_INDICATORS_REPORT.md.

### Terrain surface data (2026-12-03)
Original project-authored moss/soil/litter data and shallow height-derived world normals: game/assets/textures/terrain/ground_{detail,relief}.png, generated by tools/art/build_terrain_surfaces.py and tile_noise2.py. No external imagery or paid generation service. Local GLM proposed incomplete/incorrect periodic-noise math; coordinator replaced it and authored all final code/art/integration. Existing world/model licences remain in force. Detail alpha is a packed roughness channel, not transparency. See TERRAIN_SURFACES_REPORT.md and ART_ASSET_MANIFEST.json.

### Hunt preparation presentation (2026-12-04)
Original static vector backdrop and simple display plinth under client/ui; the isolated hunter showcase and larger cards reuse the already recorded shipped character models/motion and portrait renders. No new external model/image/font, paid service or runtime AI. Local GLM supplied a reviewed/corrected pure layout policy. All original model/animation licences remain in force; see HUNT_PREPARATION_REPORT.md and ART_ASSET_MANIFEST.json.

### Crafted equipment identity (2026-12-04)
Six original dye atlases under `game/assets/textures/equipment/gear_*.png` derive from the project equipment atlas using `tools/art/build_gear_palettes.py` and the authored palette in `client/hunter/gear_styles.gd`. Shared original physical maps remain. Small procedural head trophies in `gear_view.gd` are original project geometry. No third-party artwork, paid service or runtime AI. Existing CC0 source hunter/rig/motion licences remain; four GLBs gain material index regions without resampling geometry, skin or animations (`split_gear_slots.py`). Local GLM proposed the reviewed pure descriptor only. See CRAFTED_GEAR_REPORT.md.

### Original hunter heads (2026-12-04)
Original authored face topology, nose/eyes/brows/lips/ears, hair silhouettes, diadems and beard in `tools/art/hunter_head.py` replace the source CC0 heads only. Source body/rig/motion licences remain; source body skin colour informs the matching head palette. Nine authored landmark palette roles bake to one vertex-colour surface, with no external imagery/new textures. Local `gx10-current` supplied a reviewed offline mesh-audit helper, not artwork or runtime AI. Updated portraits are actual runtime renders of the shipped derivative models. Source/rebuild/semantic-motion/pose/render evidence and limitations are in HUNTER_HEAD_CRAFT_REPORT.md. No paid service or third-party artwork download.

### Vanguard full-body target (2026-12-04)
Original project-authored layered armour, split coat, fitted trouser/boot geometry and tapered sword/pointed-oval shield in tools/art/vanguard_outfit.py and vanguard_weapon.py replace the Vanguard equipment/lower-body/weapon meshes. Existing recorded CC0 torso/hands/rig/source animation and project head retain their attributions. Original ivory enamel physical data derives from the existing equipment ORM; six recipe albedo palettes remain shared. Portrait is an actual shipped-model render. One AI-generated development reference, docs/art-targets/vanguard-body-v1.png, was produced with built-in image generation; full prompt/mode is saved beside it. It is outside exported game resources and is not gameplay evidence or third-party franchise artwork. Local GLM proposed reviewed/corrected profile interpolation only. See VANGUARD_VISUAL_TARGET_REPORT.md.

### Bristleback painted surfaces (2026-12-04)
Original source-position hide/fur/muzzle/ivory/bristle/hoof colour and roughness fields in tools/art/build_bristleback_surfaces.py derive bristleback_surfaced.glb with an explicit original crest POSITION/NORMAL attachment correction plus UV-only surface baking from the unchanged original project quadruped. Two1024 colour/ORM maps are project-authored data, without downloaded imagery, paid assets or runtime AI. Local GLM proposed reviewed/corrected pure clump-mask math only. Rig/motion/body/tusks/eyes/skin and other geometry retain original source; the actual model portrait is regenerated. See BRISTLEBACK_SURFACE_REPORT.md and ART_ASSET_MANIFEST.json.

### Original forest landmark family (2026-12-04)
Original project geometry in client/art/landmark_meshes.gd and assembled forest_landmarks.gd; original stone/bark/water/endgrain/foliage surface+normal pairs and camp_banner.png under assets/textures/landmarks, built offline by tools/art/build_landmark_surfaces.py. No downloaded images/models, franchise symbols, paid service or runtime AI. Local gx10-current supplied reviewed/corrected pure bark-field math only. All existing character/environment source licences remain in force; see FOREST_LANDMARK_ART_REPORT.md and ART_ASSET_MANIFEST.json.

### Aether Staff full-body target (2026-12-05, under verification)
Original project outfit/staff geometry in tools/art/staff_outfit.py and staff_weapon.py replaces legacy non-Skin armour/clothes and weapon/lower garments only. Existing recorded CC0 exposed hands/head-source body rig/animation provenance remains. Staff physical/linen maps derive from the existing project equipment atlas; original crescent math is parent-authored after an empty local GLM worker response. docs/art-targets/staff-body-v1.png is a built-in AI-generated development reference, with exact prompt/mode recorded beside it, outside exported assets. No third-party franchise image/model, paid service or runtime AI. See STAFF_VISUAL_TARGET_REPORT.md.
