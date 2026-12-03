# Crafted gear identity implementation plan

> Execute inline; parent sole writer, local GLM bounded pure helper, one fresh read-only final review.

**Goal:** make equipped crafted gear visibly affect the shipped hunter in preparation and hunts, with authority-derived identity available in validated party snapshots.

**Architecture:** shared pure gear descriptor of four recipe IDs (weapon/helm/body/boots) derives only from equipped owned items and known recipes; wrong-kit weapon ignored. Rules.resolve exposes it without altering stats/economy. Protocol version5 adds validated server-owned gear metadata, derived from admitted profiles, not client commands. No production server restart; matching v5 clients/servers required. Asset postprocessor splits the authored equipment triangle index stream by dominant skinned bone into body/helm/boots materials, keeping geometry/attributes/rig/animation bytes exact. Appearance instances preserve source maps/skin/eyes, tint only appropriate equipment/weapon regions, and add small original species trophy crests to the head. Visible style uses selected recipes and weapon level, never inferred HP.

**Scope/limits:** all six existing material families/four kits and equipped slots. This is material identity plus original bounded trophy crests, not a claim of full bespoke armour anatomy. Preserve animation/contact/break/collision/progression rules, instance isolation and feedback restoration. New crest bounds join camera framing. No runtime AI, paid assets, live deployment, main merge or model endpoint change.

- [x] Inspect actual source slots/weights/materials/protocol. Local GLM pure descriptor proposal; RED/GREEN tests for ownership/slot/kit validation, invalid IDs, exact keys and immutability. Authority snapshot v5 and malformed-field/forgery checks with two/four-client coverage.
- [x] Preserve baseline model copies, postprocess material-slot triangle split and integrate production builder. Verify exact original triangle-corner non-UV attributes, skin/nodes/curves/BIN prefix, triangle counts and idempotent rebuild; regenerate framing hashes with equivalent geometry.
- [x] Author six original palette/crest identities, safe rig attachment, source-preserving material instances and feedback restoration. Integrate in hunter, preparation refresh and snapshot-to-view API. All four kits/all slots/families, clear/default/wrong-kit/isolation/hidden-preview checks and actual pose/framing evidence.
- [x] Inspect same-renderer starter/crafted/mixed/weapon2/calm-hit-rage? hunter feedback/normal-wide-preparation/hunt captures. Fresh review, fix Important findings. Keep network schema/metadata valid and disclose v5 compatibility.
- [x] Full checks/export/signature and published preview/download verification; source/provenance/costs and unresolved native/player/art gates recorded. POCO unavailable; no native performance or commercial-quality completion claim.

Current public co-op UI remains a separate foundation task; validated snapshots carrying gear identity are not proof that full party presentation/gameplay is complete.

Completed preview milestone: full check/export exit0, signatures and downloaded APK SHA verified; source cda9860, draft PR22, prerelease v0.28.0-quality16. Broader objective remains active; native phone/player/bespoke art/co-op UI gates remain.
