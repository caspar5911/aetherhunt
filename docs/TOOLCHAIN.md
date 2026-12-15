# Toolchain (pinned) and commands

Field patrol checks: `bash tools/check_patrol.sh` runs units and real local/party scene, save-retry, Forge and layout regressions (including headless standard/small/cutout checks). `python3 tools/test_field_patrol.py --godot /path/to/pinned/godot` runs two native DTLS screens against the real trusted service and original-HP authority. Render fixtures: `godot --rendering-method gl_compatibility --path game -s res://tests/capture_patrol.gd`; PNGs go to `build/verification/patrol-*.png`. These checks are also included in `tools/check.sh`; only rendered capture needs a display. No new tool or dependency.

Protected link gate: `GODOT=/path/to/pinned/godot bash tools/check_protected_link.sh`. Adds real verified DTLS peers, hostname/CA refusal, malformed/oversized/burst rejection, exact original text and three channel/large unreliable-fragment checks under a deterministic every-twentieth encrypted UDP drop proxy. No root privileges, host networking or public listeners. This is not current native-party/RTT/action acceptance; the adapter/impairment gate remains required. Temporary private keys stay outside Git and diagnostic copies contain logs only.

Protected input-delivery gate: `GODOT=/path/to/pinned/godot bash tools/check_input_delivery.sh`. Runs all units, actual four-kit delayed/reordered action/state comparison, existing authority and real socket snapshot/Leave checks. The journal has no sockets, scenes or wall-clock IO; it uses existing authority ticks and command validation. This focused gate does not certify DTLS/native integration, current-payload latency or a new APK.
Verified on 2026-12-01 on Ubuntu 26.04 (x86_64). All tools are installed in the user's home folder (no sudo, no
system packages). Nothing here is paid.

| Tool | Version | Source | Verification |
|---|---|---|---|
| Godot editor | **4.7.2-stable** (official, standard build) | github.com/godotengine/godot releases | SHA512-SUMS.txt |
| Godot export templates | 4.7.2-stable | same release (`Godot_v4.7.2-stable_export_templates.tpz`) | SHA512-SUMS.txt |
| OpenJDK | **17.0.21.1+2** (Eclipse Temurin) | api.adoptium.net | SHA-256 from Adoptium |
| Android command-line tools | 23.0 (`commandlinetools-linux-16111833_latest.zip`) | dl.google.com repository2-3.xml | SHA-1 from Google's repository XML |
| Android SDK packages | platform-tools, build-tools 35.0.1, platforms;android-35 | `sdkmanager` | sdkmanager |

## Install (Linux, user space)
```bash
# Godot 4.7.2 (editor + export templates), verified
mkdir -p ~/.local/share/godot/4.7.2 && cd ~/.local/share/godot/4.7.2
gh release download 4.7.2-stable -R godotengine/godot -p 'Godot_v4.7.2-stable_linux.x86_64.zip' \
  -p 'Godot_v4.7.2-stable_export_templates.tpz' -p 'SHA512-SUMS.txt'
grep -E 'linux.x86_64.zip$|_export_templates.tpz$' SHA512-SUMS.txt | grep -v mono | sha512sum -c -
python3 -c "import zipfile; zipfile.ZipFile('Godot_v4.7.2-stable_linux.x86_64.zip').extractall('.')"
chmod +x Godot_v4.7.2-stable_linux.x86_64 && ln -sf "$PWD/Godot_v4.7.2-stable_linux.x86_64" ~/.local/bin/godot
# export templates go to ~/.local/share/godot/export_templates/4.7.2.stable/ (the 'templates/' folder of the .tpz)

# OpenJDK 17 (Temurin) and the Android SDK, in ~/.local/share/aether-tools
#   JDK:  download the Linux x64 JDK 17 tarball from api.adoptium.net, check its SHA-256, untar to .../jdk17
#   SDK:  download commandlinetools-linux-*_latest.zip (checksum from repository2-3.xml),
#         unpack to .../android-sdk/cmdline-tools/latest, then:
export JAVA_HOME=~/.local/share/aether-tools/jdk17
SDK=~/.local/share/aether-tools/android-sdk
yes | $SDK/cmdline-tools/latest/bin/sdkmanager --sdk_root=$SDK --licenses
$SDK/cmdline-tools/latest/bin/sdkmanager --sdk_root=$SDK "platform-tools" "build-tools;35.0.1" "platforms;android-35"

# Debug keystore (development only; never committed)
$JAVA_HOME/bin/keytool -genkeypair -keystore ~/.local/share/aether-tools/debug.keystore -storepass android \
  -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
```
Then set, in Godot's editor settings (`~/.config/godot/editor_settings-4.7.tres`), `export/android/java_sdk_path`,
`export/android/android_sdk_path`, `export/android/debug_keystore`, `..._user` (androiddebugkey) and `..._pass`
(android). Alternatively the keystore can come from `GODOT_ANDROID_KEYSTORE_DEBUG_PATH/_USER/_PASSWORD`.

## Everyday commands (from the repository root)
```bash
tools/check.sh             # import + units + smoke + mobile regressions + one bot seed (what CI runs)
tools/check.sh --export    # ... + web build (build/web) + Android debug APK (build/android/aetherhunt-debug.apk)
BOT_SEEDS=7,11,42,99,2026 tools/check.sh --export  # full P1 five-seed balance gate plus builds
godot --headless --path game -s res://tests/run_tests.gd   # unit tests only
godot --headless --path game -s res://tests/smoke.gd       # smoke test only
godot --headless --fixed-fps 60 --path game -s res://tests/p1_regressions.gd
godot --path game                                          # run the game (needs a display)
```

The mechanics branch check also runs content, authoritative input/collision and playable selection/effect regressions, plus separate two- and four-client Godot process checks. Every Godot invocation has a bounded timeout and its log is scanned for runtime errors even if the process exits zero. The mechanics feature branch is included in CI push checks. See `TEST_REPORT_MF1.md` for the 0.2.0 preview artifact and `NETWORK_SPIKE.md` for the explicitly failed early impaired-WebSocket criterion.
Install the APK on a phone with USB debugging on: `~/.local/share/aether-tools/android-sdk/platform-tools/adb install -r
build/android/aetherhunt-debug.apk`, or copy the file to the phone and open it (allow installing from that source).

## Visual check without a display
Serve `build/web` (e.g. `python3 -m http.server 8150 --bind 127.0.0.1` inside it) and screenshot it in headless Chrome
with `--use-angle=swiftshader --enable-unsafe-swiftshader`. This uses the Compatibility renderer and software
rendering: good for layout and readability, not for performance or Mobile-renderer looks.

## P1 completion verification

Exporter output is retained in `build/logs/export-web.log` and `build/logs/export-android.log`; a failed export prints its log. The check script exits before exports if any gameplay test fails.

For signature verification, invoke the pinned Java directly if it is not on PATH (the `apksigner` shell wrapper may ignore JAVA_HOME):
```bash
~/.local/share/aether-tools/jdk17/bin/java -jar \
  ~/.local/share/aether-tools/android-sdk/build-tools/35.0.1/lib/apksigner.jar \
  verify --verbose build/android/aetherhunt-debug.apk
sha256sum build/android/aetherhunt-debug.apk
```

With a working local display/graphics driver, capture four actual rendered P1 states:
```bash
godot --path game --rendering-method gl_compatibility --audio-driver Dummy \
  --fixed-fps 60 -s res://tests/capture_p1.gd
```
Output: `build/verification/*.png`. This was exercised under WSLg with Mesa llvmpipe software rendering. It verifies rendered state and layout only. Physical Android installation, performance, heat and touch feedback remain unrun; see `PLAYTEST_P1.md` and `TEST_REPORT_P1.md`.

## Graphics authoring (2026-12-03)
Blender **5.0.1** (Ubuntu package `5.0.1+dfsg-1ubuntu1`) and `python3-numpy` are installed locally for glTF authoring. No engine/toolchain upgrade is required to play/build the game.
```bash
blender -b -t 2 -P tools/art/build_characters.py
godot --headless --path game --import
godot --path game --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 -s res://tests/capture_art_portraits.gd
godot --headless --path game --import
godot --headless --path game -s res://tests/art_contracts.gd
```
The Blender pipeline keys glTF's unanimated joint channels before export, preserving their static poses alongside inverse bind matrices. Breakable meshes remain separate skinned nodes. Staff proportions derive from imported mesh units, not fixed local-unit clamps.
For the Mobile Vulkan renderer, `capture_content.gd -- --mobile-captures` writes separate evidence under `build/verification/mobile/`; CPU rendering is not device-performance evidence.

## Player settings verification
`tools/check.sh` now also runs `res://tests/player_settings_scene.gd` (modal pause/input ownership, persistence, flash policy, deferred drag saves and unreadable-file fallback). Capture actual settings with:
```bash
godot --path game --rendering-method mobile --audio-driver Dummy --fixed-fps 60 -s res://tests/capture_player_settings.gd
```
Output: `build/verification/quality-settings-{menu,hunt}.png`. WSL llvmpipe captures establish layout only; they do not measure the owner's phone. GLM development-worker output is reviewed manually and never executed or applied automatically.

## Original Bristleback authoring and phase checks
```bash
blender -b -t 2 -P tools/art/build_bristleback.py
godot --headless --path game --import
python3 -m unittest discover -s tools/art -p test_quadruped_motion.py
godot --headless --path game -s res://tests/bristleback_craft.gd
godot --path game --rendering-method mobile --audio-driver Dummy --fixed-fps 60 -s res://tests/capture_bristleback_craft.gd
godot --path game --rendering-method mobile --audio-driver Dummy --fixed-fps 60 -s res://tests/capture_bristleback_hunt.gd
godot --path game --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 -s res://tests/capture_art_portraits.gd -- --bristleback-only
```
`build_characters.py` continues to author hunter/Golem; it no longer overwrites Bristleback. The original quadruped uses 16 bones and 15 authored clips baked at 60 Hz. Phase clips use manual tick sampling; locomotion advances explicitly at stride-matched speed, with brief pose-preserving death/interruption transitions. No toolchain/runtime version change.

## Forest craft/navigation verification
The full check now includes `forest_craft.gd` (placement, shared component/physical collision, roaming destinations, cutaway/restore) and `forest_navigation.gd` (real movement around landmarks for all six species, cached inter-area travel at three radii). The navigation adapter uses the pinned engine's built-in AStarGrid2D with four-way movement and exact-clearance look-ahead.
```bash
godot --path game --rendering-method mobile --audio-driver Dummy --fixed-fps 60 -s res://tests/capture_forest_craft.gd
godot --path game --rendering-method mobile --audio-driver Dummy --fixed-fps 60 -s res://tests/capture_forest_craft.gd -- --behind
godot --path game --rendering-method mobile --audio-driver Dummy --fixed-fps 60 -s res://tests/capture_forest_craft.gd -- --behind --cutaway-off
godot --path game --rendering-method mobile --audio-driver Dummy --fixed-fps 60 -s res://tests/capture_forest_overview.gd
```
The final command disables fog only for a whole-map QA view; gameplay keeps its normal camera/environment. Software Vulkan evidence does not establish native phone performance.

## Hunter motion authoring
After generating the recorded base character assets, run Blender 5.0.1 headlessly with `--python tools/art/build_hunter_motion.py`; optional `-- --role=crusher` rebuilds one role and merges its generated motion catalog. Run sequentially. Godot import follows export. `hunter_motion_assets.gd` validates actual skinned bounds/grips; `hunter_motion_scene.gd` checks authoritative timing/visible pose lifecycle. Both run in tools/check.sh. Render scripts: capture_hunter_motion.gd, capture_hunter_combat.gd, and capture_art_portraits.gd with `-- --hunters-only`.

## Hunt debrief checks
`tools/check.sh` includes `hunt_debrief.gd` (actual simulation/IO/navigation/craft/equip and mouse/touch) and `hunt_debrief_layout.gd` (logical viewport size/focus/scroll/count/text checks). `capture_hunt_debrief.gd` captures actual pending/settled/practice reports; optional `-- --wide` uses 1706x720. Temporary fixture saves are unique under /tmp and cleaned; owner saves are untouched.

## Hunter equipment source pipeline
Install the pinned image QA dependency with `python3 -m pip install -r tools/art/requirements.txt` (Pillow12.1.1); CI uses Python3.12 and that file. Generate atlases with `python3 tools/art/build_equipment_surfaces.py`; run Blender5.0.1 `-b -t 2 -P tools/art/build_hunter_motion.py` to rebuild from recorded source, optionally `-- --role=crusher`. Do not roundtrip an already baked GLB for equipment edits: pose comparison disproved equivalence. Godot import follows export. `hunter_pose_snapshot.gd -- --out=/tmp/before.json` records 11,760 sampled transforms for before/after comparisons. `hunter_equipment.gd` and all tools/art/test_*.py run in tools/check.sh. capture_hunter_motion.gd supports `-- --back` or `-- --lifecycle`; portraits use `-- --hunters-only`.

## Combat framing pipeline
After any hunter/monster GLB export run Godot4.7.2 `--headless --path game --script ../tools/art/measure_monster_framing.gd` to regenerate both DATA/HUNTERS bind boxes and source hashes in client/camera/monster_framing.gd. Even equivalent binary reexports can change hashes; regenerate the cache, then run tools/check.sh. New suites cover real attachment scale/breaks, native camera projection/offsets, static/moving actor fits and all-world visual-ground coverage. No runtime vertex scan.

Appearance: `--audio-driver Dummy --path game --script res://tests/capture_combat_framing.gd`; add `-- --wide` for1706x720. `-- --comparison=/tmp/previous-camera.gd` loads a trusted prior camera script for before images with the same current actors. Retrieve that script from the known repository commit, not arbitrary downloaded code. Final report records simulated/WSL versus physical phone evidence separately.

Monster material checks: `godot --headless --path game --script res://tests/monster_material_identity.gd` (included in check.sh). Normal gameplay: existing capture_combat_framing.gd; rage/break render set: `godot --audio-driver Dummy --path game --script res://tests/capture_monster_materials.gd`. Rebuild only monster portraits with `capture_art_portraits.gd -- --monsters-only`. Use the pinned Godot binary and actual Mobile Vulkan renderer; Dummy avoids this WSL host audio-driver fallback. See MONSTER_MATERIAL_REPORT.md.

Emberwing surfaces: `python3 tools/art/build_emberwing_surfaces.py` uses the checked-in source-hashed UV cache and Pillow12.1.1, with no Blender requirement for ordinary rebakes. To reauthor UVs after a source change, `blender -b -t 2 -P tools/art/unwrap_emberwing.py` (Blender5.0.1) writes tools/art/data/emberwing_uv.json; then rebake, import, regenerate monster framing metadata and portraits. Python tests discover test_emberwing_surfaces.py/test_scale_groove.py; Godot check.sh includes emberwing_surface_scene.gd and actual material map-retention checks. Keep PNG imports VRAM-compressed with mipmaps. `capture_emberwing_surfaces.gd` captures animated-pose/rage/break samples; existing combat capture handles standard/wide views. Use Dummy audio for WSL captures. Source/licence/cost evidence: EMBERWING_SURFACE_REPORT.md.

Combat interface: check.sh now includes `res://tests/combat_interface.gd` (actual4-kit/3-aspect HUD + SVG/state checks). `combat_camera_motion.gd` retains420 coach frames and adds120 returning frames with another leap for each species. Capture `capture_combat_interface.gd` (plus --wide) and `capture_combat_interface_states.gd` with pinned Godot Mobile/Vulkan and Dummy audio. Optional --before mode requires trusted prior HUD/Touch source at /tmp/aether-interface-before-hunt_hud.gd and ...touch_controls.gd, obtained via git show274da85; it compares same actors/poses/simulation values. Do not load untrusted comparison code. SVGs are128-square white ink modulated by the UI; no new font/image-generation dependency. See COMBAT_INTERFACE_REPORT.md.

Hunt safe layout: check.sh includes hunt_safe_area.gd, safe_area_camera.gd and safe_modal_layout.gd. The first checks coordinate/input/UI reset; the second6-species/3-inset coach+returning pose traces; the third settings/debrief bounds/focus and long rewards. Capture capture_hunt_safe_area.gd (+ --wide), capture_safe_modals.gd with pinned Godot Mobile/Vulkan and Dummy audio. --before requires trusted gitb59eae3 camera/pointer files at /tmp/aether-safe-before-camera-hunt_camera.gd and /tmp/aether-safe-before-ui-monster_pointer.gd; no untrusted comparison code. Black bands and reward quantities are synthetic QA fixtures, not native-device readings or actual reward grants. The mobile adapter uses [DisplayServer interfaces](https://docs.godotengine.org/en/stable/classes/class_displayserver.html#class-displayserver-method-get-display-safe-area) only on mobile; current project root window uses canvas_items+expand. See HUNT_SAFE_AREA_REPORT.md.

## Golem/source-preserving surface authoring
Use existing Blender5.0.1/Pillow12.1.1/Godot4.7.2. `blender -b -t 2 --python-exit-code 1 --python tools/art/unwrap_moss_golem.py`, then `python3 tools/art/build_moss_golem_surfaces.py`. Blender exit-code option is mandatory for reliable script failure detection. Production rebakes use tracked source-hashed UV JSON and Python only. Shared uv_surface_bake.py keeps existing Emberwing GLB bytes/PNG pixels unchanged. No new tool dependency; see MOSS_GOLEM_SURFACE_REPORT.md.

## Ground marker QA
Pinned Godot4.7.2 runs tests/ground_footprint.gd and ground_indicators.gd in tools/check.sh. capture_ground_indicators.gd accepts --wide; --original labels baseline captures made before source changes (it does not reconstruct old renderer). Driver captures require --audio-driver Dummy on this WSL host; --rendering-method gl_compatibility checks the second renderer. measure_ground_indicators.gd records actual source triangle counts. No new dependency.

## Terrain surface authoring
Existing Python/Pillow 12.1.1: `python3 tools/art/build_terrain_surfaces.py`. Tracked packed data maps rebuild without Blender or new packages. `test_tile_noise2.py` and `test_terrain_surfaces.py` cover periodicity, seams/channels/normals and clean rebuilds; actual imported maps are checked by game/tests/terrain_surfaces.gd in tools/check.sh. capture_terrain_surfaces.gd uses --compat to label Compatibility runs separately, and supports --wide and a --before label for baselines captured before changing source. Surface data use VRAM compression, generated mips and linear custom samplers; source metadata/provenance are in TERRAIN_SURFACES_REPORT.md.

## Hunt preparation QA
Pinned Godot 4.7.2: home_layout.gd and hunt_preparation.gd are in tools/check.sh. Actual UI tests include isolated valid profile/backup fixtures and real Forge button transactions, safe layout/focus sweeps and preview lifecycle. capture_hunt_preparation.gd accepts --wide/--cutout/--compact/--portrait/--error; --compat gives renderer-specific filenames. Synthetic insets are labelled. No new tool dependency; existing shipped models/portraits are reused.

## Crafted equipment presentation
`python3 tools/art/build_gear_palettes.py` regenerates the six original dye maps (Pillow version remains pinned above). `build_hunter_motion.py` invokes `split_gear_slots.py` after each GLB export; for existing original exports use `python3 tools/art/split_gear_slots.py game/assets/models/aether/hunter_*.glb`. The postprocess is idempotent. Regenerate bind bounds after any model change using `godot --headless --path game -s res://../tools/art/measure_monster_framing.gd`. `gear_identity` and `gear_appearance` acceptance suites run in the full check; capture scripts `capture_gear_identity.gd` / `capture_gear_integrated.gd` support `--compat` filenames and the latter `--wide`. Protocol5 clients/servers must match; this task deploys no live authority.

## Original hunter head rebuild
`blender -b -t 2 --python-exit-code 1 -P tools/art/build_hunter_motion.py` builds all four authored heads/gear/motion outputs; `-- --role=sword_and_shield` selects one. `hunter_head.py` authors the head and batches its corner palette; `mesh_audit.py` rejects bad authored triangles. Regenerate framing (`measure_monster_framing.gd` command above), then actual runtime cards with `godot --audio-driver Dummy --path game -s res://tests/capture_art_portraits.gd -- --hunters-only`, and re-import PNGs. `hunter_head_craft.gd` joins the full check. `capture_hunter_heads.gd -- --role=<weapon>` records four actual-actor head views; optional `--source=<original.glb>` records baseline source import and `--compat` keeps names distinct. `capture_gear_integrated.gd -- --head-craft [--wide]` keeps this milestone's UI/hunt evidence separate. No toolchain/dependency/model endpoint change.

## Vanguard full-body target (2026-12-04)
Use the pinned Blender/Python/Pillow/Godot versions above. Rebuild only this kit; other three exported files remain byte-identical:
```bash
blender --background --python-exit-code 1 --python tools/art/build_hunter_motion.py -- --role=sword_and_shield
godot --headless --path game --editor --import
godot --headless --path game --script ../tools/art/measure_monster_framing.gd
godot --headless --path game --script res://tests/vanguard_visual_target.gd
godot --path game --audio-driver Dummy --rendering-method mobile --script res://tests/capture_vanguard_target.gd
godot --path game --audio-driver Dummy --rendering-method mobile --script res://tests/capture_art_portraits.gd -- --only=hunter
godot --path game --audio-driver Dummy --rendering-method mobile --script res://tests/capture_gear_integrated.gd -- --vanguard-target
godot --path game --audio-driver Dummy --rendering-method gl_compatibility --script res://tests/capture_gear_integrated.gd -- --vanguard-target --wide --compat
```
The builder regenerates Vanguard-only enamel physical data with system Python/Pillow before export. Frozen pre-redesign contract is git-verified a6af053 data; never replace it using the redesigned model. Scoped source/motion/UV/material checks run in the standard Python discovery; actual61-sample/eight-clip checks are registered in tools/check.sh. Captures use separate Vanguard-target names and valid isolated starter/mixed profiles, not earned gameplay. The concept reference and prompt are under docs/art-targets, outside runtime resources. No native phone measurement is claimed.

## Bristleback painted surfaces (2026-12-04)
```bash
blender --background --python-exit-code 1 --python tools/art/unwrap_bristleback.py
python3 tools/art/build_bristleback_surfaces.py
godot --headless --path game --editor --import
godot --headless --path game --script res://tests/bristleback_surface_scene.gd
godot --path game --audio-driver Dummy --rendering-method mobile --script res://tests/capture_bristleback_surfaces.gd
godot --path game --audio-driver Dummy --rendering-method mobile --script res://tests/capture_bristleback_surfaces.gd -- --candidate
godot --path game --audio-driver Dummy --rendering-method mobile --script res://tests/capture_bristleback_hunt.gd -- --surfaced
godot --path game --audio-driver Dummy --rendering-method gl_compatibility --script res://tests/capture_bristleback_hunt.gd -- --surfaced --compat --wide
godot --path game --audio-driver Dummy --rendering-method mobile --script res://tests/capture_art_portraits.gd -- --only=bristleback
```
Tracked1024 UV cache is prepared-source-hashed; unwrap when original source or crest-fit geometry changes. unwrap_bristleback.py and the baker deterministically prepare the fitted source under build/art, preserving original input. Crest fitting modifies only the documented POSITION/NORMAL streams; all other original streams remain. Shared baker adds new UVs to originally unwrapped primitives without changing original accessor/BIN bytes. Tracked map imports enable mipmaps. Capture suffixes preserve baseline evidence; forest states are labelled practice fixtures, not earned natural hunts. Whole-game/native/player quality is not inferred from these checks.

## Trusted settlement verification (2026-12-04)
`python3 tools/test_progression.py --godot /path/to/pinned/godot` now deterministically drops one committed finish acknowledgement through tools/fixtures/lost_finish_ack_server.py, a test-only wrapper of the production handler. It verifies real authority retry/settlement before craft, with durable-write proof and all existing lifecycle/outage/restart checks. Production adapter deadlines and behavior are unchanged.

## Forest landmark art family (2026-12-04)
```bash
python3 tools/art/build_landmark_surfaces.py
godot --headless --path game --import
godot --headless --path game -s res://tests/landmark_art.gd
godot --headless --path game -s res://tests/forest_craft.gd
godot --path game --audio-driver Dummy -s res://tests/capture_landmark_stage.gd
godot --path game --rendering-method gl_compatibility --audio-driver Dummy -s res://tests/capture_landmark_stage.gd -- --compat
godot --path game --audio-driver Dummy -s res://tests/capture_forest_craft.gd
godot --path game --rendering-method gl_compatibility --audio-driver Dummy -s res://tests/capture_forest_craft.gd -- --compat --wide --behind
```
Original512 RGBA maps pack albedoRGB/roughnessA; paired tangent normal maps use data sampling. Imports retain mips, disable alpha-border rewriting. Banner256 is opaque. Source render/normal/collision/cost checks and true native-phone limits are in FOREST_LANDMARK_ART_REPORT.md.

## Aether Staff full-body target (2026-12-05)
```bash
blender --background --python-exit-code 1 --python tools/art/build_hunter_motion.py -- --role=aether_staff
godot --headless --path game --import
godot --headless --path game -s res://tests/staff_visual_target.gd
godot --headless --path game -s res://tests/staff_garment_fit.gd
godot --headless --path game --script ../tools/art/measure_monster_framing.gd
godot --path game --audio-driver Dummy -s res://tests/capture_art_portraits.gd -- --only=staff
godot --path game --audio-driver Dummy -s res://tests/capture_staff_target.gd
godot --path game --rendering-method gl_compatibility --audio-driver Dummy -s res://tests/capture_staff_target.gd -- --compat
godot --path game --audio-driver Dummy -s res://tests/capture_staff_hunt.gd -- --surfaced
godot --path game --rendering-method gl_compatibility --audio-driver Dummy -s res://tests/capture_staff_hunt.gd -- --surfaced --compat --wide
godot --path game --audio-driver Dummy -s res://tests/capture_gear_integrated.gd -- --only=aether_staff
```
Staff source/import60Hz and stable arm bend-plane frames are explicit; other rig/kit defaults remain unchanged. Frozen2322114 source contract preserves original Skin/head/rig/non-upper motion/timing; legacy clothing is intentionally replaced. The garment test's optional --source=<pre-fix.glb> supports a bounded Ready negative control. Reference/prompt paths and exact tested limits are in STAFF_VISUAL_TARGET_REPORT.md. No native phone measurement is inferred.

## Native party client (2026-12-12)

Silent-loss regression: `python3 tools/test_party_liveness.py --godot /path/to/pinned/godot`. Uses only ephemeral loopback TCP ports and a temporary authenticated SQLite service. Both clients remain alive while a proxy drops traffic and close frames. Covers heartbeat while unready, five-second liveness retirement, one-second closing cleanup, same-owner sequence/scope rejoin, stale socket isolation and30-second expiry. Included in `tools/check.sh`; no host networking or services are altered.

```bash
GODOT=/path/to/pinned/godot bash tools/check_party_client.sh
python3 tools/capture_party_clients.py --godot /path/to/pinned/godot --clients 2
python3 tools/capture_party_clients.py --godot /path/to/pinned/godot --clients 4 --wide --rendered-slot 0 --render-scale 0.5
godot --path game --rendering-method gl_compatibility --script res://tests/capture_party_ui.gd -- --cutout
```

The client gate fails engine diagnostics even when Godot exits0. It covers132 units, native safe-area/save isolation, local four-kit reach, socket snapshot/Leave delivery, actual four-kit and2/4-player Controls, and real trusted2/4-owner reconnect/reward retry. Full check includes these gates. Captures use unique directories with actual PNG dimension checks. `--rendered-slot` explicitly renders one member while the others use real native headless scenes; repeat0..3 to inspect all kits. `--render-scale 0.5` halves only test3D resolution, retaining full UI dimensions. `--cutout` simulates insets for the captured frame. These test settings do not change production settings or establish phone FPS, touch feel, transport acceptance or four simultaneous graphical-window performance.

Task3 adds a133rd delayed-burst unit regression and native WSS checks to the full gate. `python3 tools/test_party_transport.py --local-smoke --duration-ms 6000` uses ephemeral local TLS ports and a generated temporary test certificate. `--identity-only --duration-ms 1000` verifies a wrong expected hostname cannot send input. For real impairment, run the same tool as WSL/Linux root without those flags: each case creates a fresh isolated net namespace, filters only its encrypted TLS port, runs Godot as the unprivileged project owner, records metrics/drop counters and exits nonzero when the critical100ms/2% budget fails. The current full matrix does fail that latency budget; see `PLAYABLE_PARTY_SESSION_REPORT.md`. It never changes host networking or listens publicly.


Preview0.37.0-rpg2/code59 was exported with the pinned Linux tools after memory pressure cleared, then v2/v3/certificate/metadata and actual APK/Web town/field/Party startup checked independently. Complete source CI48997877550/job150707328280 passes134units/90art plus all integrations, including blackhole liveness. The signed public download matches47938928B/SHA256de7098df343914428ab6409f5696fc44dfa7d7c3743d2e5a60dda86b1428d103. Windows fallback tools were verified/prepared but did not produce the published package. See PLAYABLE_PARTY_SESSION_REPORT.md for exact limits and source.

Preview0.38.0-rpg3/code60 (Thornveil Barrow, buffered skills, DTLS load fix) was exported with the pinned Linux tools from commit6e44cf9, which CI49032853219/job150820706240 passes (full gate incl. native DTLS party and the dungeon scene test). The APK is v2/v3 signed with the same certificate as0.37.0; the exported pack starts town, then field and barrow through town, for180 frames each without errors. The signed public download matches47985890B/SHA256945d45198cea8867fb4c5fdaa5e7ebda79636167435f3c69e13acafe04ffb529.
