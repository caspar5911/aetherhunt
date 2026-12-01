# ADR 0002 — Engine version, renderer and toolchain
Status: **Accepted** (design lead, under the owner's delegation) | Date: 2026-12-01

## Context
P0 must pin a reproducible toolchain and pick a renderer, verified against official sources rather than assumed.

## Decisions
1. **Godot 4.7.2-stable** (released 2026-08-18; the latest stable on the official godotengine/godot GitHub releases at
   P0), standard (non-.NET) build, **GDScript** only. Downloads are verified against the release's SHA512-SUMS.txt.
   *Alternatives:* the .NET build (C#) adds a runtime and slower iteration for agents; an older 4.x would miss fixes.
2. **Renderer:** *Mobile* (Vulkan) on Android with `rendering_device/fallback_to_opengl3=true`, so phones without
   good Vulkan drivers fall back to *Compatibility* (OpenGL ES 3) automatically; *Compatibility* on web (required).
   This is provisional until P1 measures FPS and heat on the owner's phones and a mid-range device. If Mobile is not
   clearly better there, switch Android to Compatibility for the widest device support.
3. **Android:** a plain APK export (no Gradle) for development: **OpenJDK 17** (Eclipse Temurin 17.0.21.1+2),
   Android SDK **platform-tools**, **build-tools 35.0.1**, **platform android-35**, **cmdline-tools latest (23.0)**, as
   the Godot 4.7 Android export docs require. NDK and CMake are only needed for Gradle builds (AAB for Google Play):
   install them when release builds start. Target SDK reported by aapt2: 36. Architecture: arm64-v8a only.
4. **Tests without plugins:** a small headless runner (`game/tests/run_tests.gd`) and a smoke test driving the real
   scene (`game/tests/smoke.gd`). GUT and gdUnit4 were not needed yet; reconsider if tests outgrow the runner.
5. **Visual checks without a display:** a web debug export screenshotted in headless Chrome with software WebGL. It
   uses the Compatibility renderer, so it shows layout and readability, not Mobile-renderer fidelity or performance;
   device checks remain required.
6. **Godot MCP (Coding-Solo/godot-mcp, MIT): not adopted at P0.** Its features (launch the editor, run the project,
   capture output, create scenes and add nodes, UID tools) wrap the same Godot command line the project already uses
   directly with full control (import, tests, smoke test, exports). Launching the editor needs a display, which the
   build machine does not have. Revisit when the art pipeline produces many hand-made scenes, or when an agent works
   on a machine with a display.
7. **CI:** GitHub Actions runs import, unit tests and the smoke test on every push to main and every pull request,
   with Godot downloaded and checksum-verified. Exports are not run in CI yet (templates 1.2 GB; Android SDK); they run
   locally through `tools/check.sh --export`.

## Consequences
- Every command is in `docs/TOOLCHAIN.md`; `tools/check.sh` refuses any Godot other than 4.7.2-stable.
- Upgrading Godot is its own ADR with a full check run and a device test.
