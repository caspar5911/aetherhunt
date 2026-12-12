# Core mechanics audit

## RPG direction — 2026-12-12

The owner approved the Ragnarok-inspired proposal in ADR0030. The older inventory below describes the prior boss-hunt direction. Current work adds freely explored ordinary-monster fields, saved character experience/levels and two specializations per existing kit, while retaining town services, equipment/essences and boss contracts. Six simultaneous creatures use shared combat, not cosmetic roamers. Ordinary defeats keep common materials/XP without boss-rank or rare/pity inflation. The first slice is local; integrated party fields, reconnect and a party dungeon remain the next substantial mechanics work. Physical-phone acceptance remains pending. Release/check evidence is recorded in `RPG_FIELD_ADVENTURE_REPORT.md`.

## Current takeover inventory — 2026-12-11

Source: Claude's latest `fae8f2b` plus the reviewed stability patch `42b6c08` on `codex/hunt-loop-stability`. The December 1 audit below is retained as history. It does not describe the current playable build.

| Area | Current implementation | Remaining acceptance |
|---|---|---|
| Combat/content | Four kits, six species, Standard/Alpha/Elder, statuses, breaks, fixed-tick combat and manual touch controls | Human balance/feel and physical-phone checks |
| Preparation/town | Walkable Mossbrook, Hunt Master/Smith/Elder/Trainer, quests, trials, loadout and Forge | A shared online town is not implemented |
| Progression | Saved rewards/carve, gear and rare-fed upgrades, essences/mastery; separate trusted progression and recovery tests | Integrate this boundary into the playable online party client; never import the local development profile as trusted progress |
| Hunting map | Freely traversable Emerald Forest, local roamers, NEXT encounter chaining, low-health last stand | Roamers and chaining currently belong to the local presentation; shared online session lifecycle is unfinished |
| Navigation stability | Single destination on repeated NEXT/Replay/Home; existing failed-write retries remain available | New regression covers all nine ordered action pairs and persisted win/carve ownership |
| Multiplayer components | Dedicated authority, strict intent validation, shared rules, two/four independent process synchronization and transactional reward integration | Playable party admission/readiness, rendered party members, prediction/reconciliation, reconnect reservation and restored progress |
| Transport | Existing WebSocket authority and isolated certificate-verified ENet/DTLS candidate | WebSocket missed impaired-network timing; ENet's prototype pass must be repeated against the integrated current protocol and client |
| Android | Reproducible native arm64 debug exports with signature/package checks | Physical touch/readability, sustained FPS/heat and player feedback remain unverified |

The later owner direction is fight → loot → upgrade → repeat. Tracking, gathering, expedition mode and flee-to-nest healing were dropped; do not restore those historical checklist items when continuing. See ADR0028/0029 and `TAKEOVER_PROGRESS_2026-12-11.md` for takeover evidence and delivery status.

The next development slice should connect two actual rendered clients to one authority with separate trusted profiles, then extend to four, lifecycle/reconnect and impaired-network acceptance. Keep server ownership of position, combat and rewards; clients submit intents. Only after that integrated loop and phone acceptance pass can the mechanics foundation be described as settled. Ordinary additions of supported content can reuse the current rules; new ability families can still need code.

## Historical P1 audit

Date: 2026-12-01. Source inspected: `fc81c98` on `codex/p1-completion`.

**Later implementation:** this table is the historical P1 audit, not the current branch inventory. Through `609779d`, reviewed dedicated authority, mixed kits/species, statuses/party rules and selectable local combat presentation are implemented and tested. See `STATUS.md`, `NETWORK_PROTOCOL.md` and `TEST_REPORT_MF1.md` for actual evidence. Durable progression, open-map loop and the full online client remain pending; the initial WebSocket latency criterion failed under actual impairment.

Owner priority: settle the core mechanics before investing in graphics, detailed world design and more content. The owner confirmed online co-op is included and accepted 1–4-player party copies of freely explorable maps, persistent progression and authoritative co-op; a shared social town is later. This is an inventory of current implementation and gaps, not a claim that those gaps are implemented or that the physical-phone gate has passed.

## Current implementation

| Area | Actual state | Source evidence |
|---|---|---|
| Touch combat | One complete Sword and Shield kit with aim/cancel, chain, cooldowns, guard, dodge and ultimate | `game/simulation/hunter_combat.gd`, `game/content/sword_and_shield.gd`, input and scene tests |
| Monster combat | One Bristleback: attack selection, telegraphs, hit zones, breaks, stagger, rage and death | `game/simulation/monster_sim.gd`, `game/content/bristleback.gd` |
| Hunt outcome | Local win/fail, three faints, return to camp, restart | `game/simulation/hunt_sim.gd`, `game/client/ui/hunt_hud.gd` |
| Reusable rules | Fixed-tick rules separated from views; seeded tests and some data-defined attacks/parts | `game/simulation/` and `game/tests/` |
| Content selection | Boot scene directly preloads Sword and Shield and Bristleback; no catalogue or selection flow | `game/client/main.gd` |
| Hunt rewards | No material grant, reward ledger or claim transaction | Hunt result ends at `hunt_over` in `game/simulation/hunt_sim.gd` |
| Inventory, equipment and crafting | Not implemented | No corresponding runtime files in the tracked game source |
| Essences and persistent progression | Designed in GDD, not implemented | No essence, rank or save/load implementation in tracked game source |
| Online co-op | Not implemented | Controller creates only hunter ID 1; movement is client-body input; no server or transport files |
| Physical-device validation | Still pending | `docs/PLAYTEST_P1.md`, `docs/STATUS.md` |

## What prevents later work being mostly content

1. **Weapon-specific rules and UI.** `HunterCombat._start()` branches on the current kit's named moves, and touch labels/readiness assume Cleave and Shield Charge. Changing damage numbers is content; adding a bow is currently a gameplay-code change.
2. **Monster-specific behavior.** The simulator supports shape data but references `charge`, `tusk_sweep`, `tusks` and triple-charge behavior directly. Another monster cannot yet be assumed to work by supplying a new model and numbers.
3. **Missing persistent hunt loop.** Winning does not yet grant materials that can be crafted, equipped and retained after closing the game. There is no real economy/progression loop to settle yet.
4. **Missing essence effects.** The signature mechanic needs actual modification rules, trade-offs and stacking tests; listing essences in the GDD is not implementation.
5. **Local authority is not online authority.** The hunt accepts supplied positions. Shared rules are useful preparation, but co-op still needs server-owned movement/combat, state replication, party revival, reconnect and reward validation.

## Observable meaning of a mechanics-complete foundation

These are acceptance candidates for the owner's mechanics-first direction, rather than new architectural decisions:

- A greybox playable loop: prepare a loadout, choose a hunt, fight, receive rewards, return, craft/equip, alter a build with an essence, save, close and resume correctly.
- Combat and monster behavior support representative differences. Prove reuse with a second substantially different weapon and monster, not just reskinned Sword and Shield/Bristleback.
- New entries of supported types can be added using validated content definitions and asset references without edits to existing combat resolution or save code. Entirely new mechanics can still require code.
- Skills, modifiers, statuses, hit zones, rewards and recipes have stable IDs and explicit invariants. Tests reject invalid content and catch cooldown, reward and inventory regressions.
- Rewards and crafting survive retry/reload without duplicate grants or lost materials; upgrades and essence trade-offs actually affect the fight.
- If online co-op is included: multiple real clients share the same authoritative hunt, damage, breaks, revives and outcome; reconnect/retry does not duplicate rewards or silently lose progress. Headless multi-hunter tests alone do not meet this requirement.
- Android touch behavior, timing and performance are checked on a real target device before describing the mechanics as settled for phones.

## Boundaries that remain important

- Content quantities and art can stay minimal while the full mechanical loop is proved. Do not implement a huge generic engine or the entire planned monster roster to demonstrate reuse.
- Graphics, animation and gameplay are connected: an animation must communicate the real wind-up, active and recovery windows. Later animation changes still require combat validation.
- A novel weapon or monster ability may need new code. The practical goal is that ordinary additions reuse established rules; it is not a promise that all future features become asset-only changes.
- The published `v0.1.2-p1` APK remains the existing combat playtest. This audit does not change its binaries, release notes or milestone verification.
