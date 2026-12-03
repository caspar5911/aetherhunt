# Crafted gear identity preview

Crafted equipped items now change the hunter in preparation and saved hunts. Body and boots use independent original dye atlases, weapons use the equipped family colour, and helmets add small species trophies; available authored head triangles also use their own palette. Six families support all four kits and mixed slots. Level-two aether accents use the family emission. Clearing returns original materials. Existing Forge actions and stats are preserved; no new wardrobe-selection UI is claimed.

## Source and boundaries

The descriptor is derived through equipped item IDs, owned item records and known matching recipe slots. Wrong-kit weapons do not contribute. Exact four-slot metadata is added to resolved kits and authority snapshots. Protocol **5**, content **combat-2+progression-2+gear-1**, requires matched clients/servers. The live server was not deployed/restarted. Commands/join still reject extra fields, including cosmetic injection. Party snapshot identity does not complete the separate co-op presentation/UI work.

The asset postprocess keeps every original binary byte, triangle corner attribute, node, skin and animation and splits only index/material regions. It is applied by the production Blender model exporter and is idempotent. Existing project/CC0 licences remain recorded. Six 512x256 RGB dye maps preserve source variation and share original physical maps; mipmapped desktop/mobile compressed imports are tracked. Trophy geometry is original, bounded and attached in a metre-compensated head-bone frame. Four rigs/animations/hand contacts remain. This is material identity and small trophies, not full bespoke armour models or commercial art acceptance.

Appearance overrides remain per hunter, never shared source materials. Skin/hair and physical maps/factors are preserved. Current-equipment emission is restored after feedback. Existing preview actor/rig is retained on same-kit Forge refresh; hidden preview processing remains controlled by the home UI. Trophy AABB corners join full/head camera framing, with no runtime vertex scan.

A/B close-ups exposed dark self-intersection from the prior inflated next pass on skinned joints. Removing that skin pass cleans the starter and crafted hunters; rigid weapons retain outlines. Diagnostic no-ink captures are not release evidence. The remaining stylised low-poly anatomy is visibly below the requested commercial reference and remains future work.

## GLM contribution

Local `gx10-current` proposed the pure descriptor: **203 prompt / 1492 completion tokens (14 reasoning), 31.56 s**, private run `20261204-gear-descriptor`. Coordinator assembled it into the existing RefCounted API, added the empty descriptor, tests, all network/render/asset integration and authored the visual work. No endpoint/model setting changed, no automatic code application, runtime AI, external artwork download or paid service.

## Acceptance evidence

Focused tests cover ownership/slot/kit identity, exact schema, malformed metadata, immutable inputs, unchanged derived stats, JSON wire roundtrip and command forgery rejection. Four distinct profiles admitted through an isolated in-memory progression store using the real reducer each retain their own snapshot identity. Separate two/four-process network checks cover matching canonical starter descriptors; trusted storage integration remains required in the full check.

Scene acceptance covers all families/kits, mixed independent slots, original shared material isolation, skin/hair and physical-map/factor preservation, clear/default, real saved-hunt startup, same-actor real Forge actions, feedback emission restore, four motion clips with sampled crest scale/framing inclusion, and distance mipmaps. Existing geometry/pose/contact/camera checks remain. Python checks preserve triangle multisets, attribute references, binary prefixes, node/skin/animation and repeated postprocess output, including reconstruction from retained source primitives. An independent reviewer also compared all original GLB binary bytes/nodes/skins/animations against d118806 and found no Critical/Important issue.

Actual Mobile and Compatibility software renders cover starter/crafted/mixed kits and all six staff families. Integrated preparation and forest-hunt captures use valid isolated seeded profiles, not earned-player-progress claims. Wide captures use 1706x720; default 1280x720. Logical screenshots and llvmpipe timings do not establish native POCO FPS, heat, touch response or real-player acceptance; the phone is unavailable.

## Explicit asset costs

Armour triangles stay 1278 / 996 / 1624 / 994 (Sword and Shield / Staff / Crusher / Marksman). Armour surfaces increase from one to 3 / 3 / 2 / 2; extra index streams add 8,932 / 7,240 / 10,608 / 6,840 GLB bytes. Imported vertex storage may be split across surfaces; no geometric detail was added by that split. Six dye PNGs total 370,188 source bytes and use mipmapped compressed desktop/mobile imports; the shader replaces the existing albedo sample. Up to six small rigid trophy pieces add bounded geometry/material instances per equipped helmet. Dropping the skin outline next pass also changes draw cost; no net FPS improvement is claimed.

The independent review's two nonblocking coverage suggestions were addressed: rebuilt-output triangle/BIN assertions and distinct admitted profile identities. The first complete local check passed; the final versioned full check/export also passed exit 0: 96 GDScript unit cases, 42 Python checks, both new gear suites, existing scene/camera/UI/motion checks, three bot hunts, saved forest rewards, separate two/four-client authority, six storage tests and real progression restart/retry. Web and Android exports passed. Android 0.28.0-quality16/code48 APK is 44,482,399 bytes; v2/v3 signatures verify, SHA-256 `8bcbfe3b78a876307aa162a692e9b3e0a1b443ac84dc596859d7c512c2963570`. Publication/download verification follows below. Broader game quality goal remains active.
