# Quality milestone one - 0.18.0-quality1

Player Settings now persist master volume, impact-shake strength and reduced bright flashes separately from progression. Settings are accessible from the menu and during a local hunt. Opening them pauses the local hunt and clears held controls; closing restores pause ownership and keyboard dodge. Camera impacts decay smoothly and return exactly to neutral when disabled. Damage and victory pulses share the reduced-flash policy. Slider previews apply immediately, with disk writes deferred until dragging finishes. Unreadable settings and save failures have visible explanations.

## Verification
- Final `tools/check.sh --export`: all checks passed, including 89 unit tests, settings scene, art/content/authority/progression checks, three seeded bot scenarios, actual two/four-client processes, six Python storage tests and real service restart/retry recovery. Final log `/tmp/aether-quality-release-check.log` is local evidence, not a shipped artifact.
- New behaviors were observed failing before implementation/fixes: preferences and envelope contracts, strength clamp, settings scene, reduced victory flash, drag-save coalescing and unreadable-file notice.
- Actual `capture_player_settings.gd` Mobile Vulkan outputs inspected: menu and hunt at 1280x720, WSL Mesa llvmpipe. No runtime errors in the capture log. These are software-rendered layout checks.
- Android debug APK: version0.18.0-quality1/code33, 33,301,402 bytes, APK signature v2/v3 verified. SHA-256 `4ca2da08470751e4f45d8e8e59e154628d77c981a737191e69ee1308fbe232df`.
- GLM supplied two modules and reviewed integration; coordinator corrected the strength clamp, accepted two reproducible review findings, and rejected focus advice contradicted by a real Space-key test. No model-serving configuration was changed.

## Limits and next work
Owner-reported POCO F9 Ultra is not connected; no device FPS, thermals or touch acceptance is claimed. No paid assets/services, runtime AI or main merge. This is one quality milestone, not a completed commercial game or a valuation claim. Original monster anatomy/animation, environment craft, first-hunt feel and real-player evidence remain substantial work.
