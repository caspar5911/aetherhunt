# Combat interface craft plan

Goal: readable weapon-specific abilities and visible breakable-part hunt progress, preserving manual controls, simulation and the coach/debrief. Owner continuing redesign delegation applies.

Choice: original compact SVG glyph family plus a restrained encounter header; retain existing touch target geometry and input path. Full menu/gesture rebuild would risk established controls; colour-only changes would leave incorrect sword icons and missing part feedback. Use the existing deep forest/gold/jade language, original icon art and minimum14px ability labels with measured wrapping. Bounded local GLM supplies proposed glyph markup; coordinator validates/reviews/integrates or replaces failures.

- [x] Reproduce scaled-party boss HP denominator and missing part/readability/kit icon cases; define pure combat-status and glyph mapping contracts.
- [x] Integrate authored glyphs for all four kits, plus roll/blink/guard; fit labels without changing touch hitboxes, cast/cancel behavior or kit labels. Add visible charge/ready states only where data is authoritative.
- [x] Rebuild encounter/hunter header: real maxHP, selected-kit identity, shield/Resolve/faints and breakable-part progress/broken/regrowth cues. Snapshot/render key must reflect actual state even when HP is unchanged; no gameplay modifications.
- [ ] Verify full scene input/layout/state and head/coach clearance across aspects/kits/species/tier; actual renders and fresh review before final full check/export and downloaded preview verification.

Header stays above the coach at108px. Return-player head guard must clear the new part row without reducing touch targets or rotating the camera. Retain Home/Settings actions and modal pause/focus behavior. SVG is original vector art; no downloaded game assets, paid services, runtime AI or endpoint changes. Physical POCO/player evidence remains open.
