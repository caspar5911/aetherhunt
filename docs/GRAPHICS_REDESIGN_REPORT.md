# Graphics redesign verification - 2026-12-03

Version **0.17.0-art1**, Android code32. Branch codex/forest-art-pass, integrated with **87385d4 / v0.16.1-mf30** from claude/feel-study. The first checked art checkpoint bd9148c was based on e35595f; the newer gameplay was discovered during release audit and merged before this preview. No simulation/content/network/service differences against 87385d4.

## Visible changes
- Original hunter armor/cloak, shield ornament, crystal staff and proportionate chiseled Crusher hammer; coordinated character materials and working source-scale ink outlines. Marksman retains her separate licensed character/rifle and uses the shared material treatment.
- Reworked Bristleback muzzle/tusks/crest and original stone/crystal Golem body over verified CC0 rigs. Tusks/crest, all three Golem plates and exposed heart remain separate animated pieces with real break/regrowth visibility. Four additional species from the newer release are retained, with shared presentation and actual model portraits.
- World-space moss/earth paths and blended mud, authored camp/nest/waystones, layered forest canopy and ferns; newer licensed nature assets and living menu diorama retained.
- Teal/ivory/gold menu/HUD, original ability symbols, portraits for all six species/four kits, pinned title/HUNT footer around scrolling selection/quest content. Existing tiers/Trials/quests preserved.
- Crescent attack trails and translucent animated rune spell areas; newer impact/meteor/audio/victory/cooldown feedback preserved.

## Evidence
- **tools/check.sh --export: exit0**, 81 unit tests, smoke/P1/content/authority/playable/progression/open-world, art import/animation/break/regrow/source-unit checks, clearing/forest bots, rewards, real two/four-client networking, six persistence tests and restart/retry integration all passed.
- Latest final resource exports: Web and Android exit0 with no script/shader/error diagnostics. APK signature verifies v2/v3. Binary APK manifest independently parsed: org.aetherhunt.game, versionCode32, versionName0.17.0-art1.
- Actual Compatibility and **Mobile Vulkan1.4** captures inspected. Desktop Mesa llvmpipe in both cases: **not physical-phone performance evidence**. Capture helpers pin viewport size and stop Dummy audio playback to avoid misleading window resizing or teardown leaks.
- Menu inspected at1280x720 and1920x864 with all selections and HUNT retained. Ten portraits pass asset_report.py:384x320,RGBA,real transparent pixels; contact sheet inspected. GLB model imports and changing leg poses checked. A real source-unit staff regression was observed RED then GREEN; four-kit dimensions independently reviewed. Independent merged-code review found no remaining Important issues.
- Evidence files under build/verification: redesign-overview.png, portrait-sheet.png, forest-*.png, mobile/mf1-*.png, menu*.png, graphics-check.log and portrait-qa.json.

## Limits
Physical Android playtest remains pending. This is an original stylized indie redesign, not a claim of matching Mobile Legends production asset detail. Existing animation rigs/base meshes and four newer species are reused; those four were not newly sculpted. No paid assets or image-generation service used. No gameplay-branch/main merge or public game server deployment.

APK SHA-256: a99cb795f348116a037c445b3122f2c64dc521f00d248d829fd55822d6756a3a

Published preview: https://github.com/caspar5911/aetherhunt/releases/tag/v0.17.0-art1 (source75db188). Downloaded GitHub APK matched the local checksum above. Draft PR: https://github.com/caspar5911/aetherhunt/pull/6; confirmed mergeable, no required checks reported by GitHub. No gameplay-branch/main merge performed.
