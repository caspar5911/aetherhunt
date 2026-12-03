# Hunt debrief implementation plan

Owner delegated continuous quality work and GLM-worker/fallback implementation. Coordinator implements inline with fresh final review.

Goal: make hunt/loot/upgrade/replay legible and safe. Existing end screen is drawn text with raw reward IDs, no upgrade destination, overlapping long reward strings, no pointer-accessible real buttons, and no focus ownership. Early Home navigation can leave the automatic carve bonus unclaimed.

Design: retain the living world and loot-flight delay, then show a deep-teal/ivory/gold debrief with monster portrait, outcome/time/parts, separate material/essence cards, truthful saving/collection status and two real buttons. Wins lead with Upgrade gear; practice/loss leads with Try again. Secondary action preserves repeat-hunt behavior. Existing Home remains accessible through its existing save guard; all navigation after a real win must commit the once-per-hunt carve before changing scenes. No reward-rule/schema changes.

- [x] GLM bounded reward-row formatting helper; RED/green tests for types/order/positive counts and unchanged source dictionaries.
- [x] New container-based HuntDebrief Control with scrollable reward region, anchored dimensions, initial/trapped focus, touch/mouse/keyboard activation; retain HUD compatibility signals/delay.
- [x] Main integration with actual saved profile rewards, pending-save/loot state, live update after retry and safe navigation bonus. Preserve weapon/species/world/tier on replay and return-to-upgrades context.
- [x] Actual scene tests: real victory and carve, failed writes/retry, training/loss, no stale rewards, mouse/touch/focus, navigation and all four kits. Actual size/render inspection at 16:9 and wide phone landscape. Existing gameplay check/export and independent review before preview publication.

Review focus: do not show previous-hunt/stale rewards as newly earned; no fake saved state; no repeated carve; no inherited held attack activating focused buttons; modal blocks hidden touch controls; no lost tier/trial/weapon selection or save path. POCO device evidence remains pending and broader quality/art goal stays active.
