# Hunt preparation presentation implementation plan

> Execute inline with superpowers:executing-plans; one fresh read-only final review.

**Goal:** make the first screen clearly show the selected hunter and next hunt, with deliberate Loadout/Target/Forge/Quests pages instead of two simultaneous scrolling forms and tiny icons.

**Architecture:** preserve launcher progression/store/actions and all ID dictionaries. Replace only home presentation with shared safe-area frame, fixed header/navigation/footer, independent scrollable pages and an isolated live hunter showcase. Showcase uses the shipped selected kit model/idle in its own World3D, without gameplay authority, collision or save mutations. Remove the menu's continuously rendered/orbiting full forest backdrop; use original static vector colour/leaf/ring backdrop and one bounded hero viewport. Keep honest progression gates, recovery/developer settings, trial/quest actions and direct upgrade focus.

**Design:** jade/ink panels, ivory text and gold action/selection, actual model artwork, larger card images; HUNT/Practice always available in the footer. Selected weapon/monster/difficulty summary remains visible across pages. Safe bounds apply to home, settings and developer overlay. Narrow layouts fold the preview away and reduce grid columns; page content can scroll without moving navigation/actions. First impression must be judged in actual renders.

- [x] Baseline menu capture and source/progression/focus audit. Bounded local GLM pure responsive-layout policy proposal, review/RED-GREEN tests. Create actual launcher regressions for named pages, direct Forge focus, truthful selection/gates and bounded safe geometry.
- [x] Author static backdrop and isolated selected-kit 3D showcase; implement home pages/navigation/larger cards/footer and mobile safe bounds. Preserve existing actions/profile/IDs; preview loading only on kit change, independent world and no authority/input.
- [x] Check all four kits, pages, unlock/save-failure/recovery/active-hunt states, resize/cutout/portrait layouts and focus. Inspect same-renderer normal/wide/cutout/Forge/Quests/selected-kit captures; source-level cost and no native-FPS inference. Fresh review and fix important issues.
- [ ] Full checks/export/signature/published preview/download verification; source/provenance/layout limits documented. No main merge, paid service, runtime AI, model endpoint or live deployment changes.

Native POCO unavailable; phone/gamepad feel, FPS/heat, player acceptance and final original-art quality remain open.
