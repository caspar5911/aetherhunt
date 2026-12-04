# ADR 0001 — Direction for plan v0.2
Status: **Accepted** | Date: 2026-12-01 | The owner approved the direction and asked the design lead to start building
("please start to build it… if you think something is better, please go ahead"), delegating design and development
decisions. Later changes are recorded as new ADRs.

## Context
Plan v0.1 described an Android open-world action MMORPG with MOBA-style combat, monster hunting, gear and essence
evolution, later adding ranked 5v5 and battle royale. The plan itself noted that a solo developer with agents may take
many months for a small alpha, and that a commercial MMO is a much larger undertaking. This ADR records the choices
v0.2 makes to keep the game's identity while making it finishable. Each decision can be reversed by the owner.

## Decision 1 — First shippable game: co-op big-monster hunting with a shared town (MMO as gated later stages)
**Options considered**
1. *MMO first* (v0.1): a persistent open world with many players per region from the start.
   - For: matches the original pitch; social scale from day one.
   - Against: needs zone servers, interest management, a large content volume to fill shared space, 24/7 operations,
     moderation and higher hosting costs before anyone knows the combat is fun. High risk of never shipping.
2. *Co-op first* (chosen): parties of 1–4, each in its own copy of a large open hunting map, a town hub, then MMO
   features in stages. The owner's reference point is the big-monster hunting genre (large open maps, huge monsters,
   gear crafted from them) with MOBA-style touch controls.
   - For: everything that makes the idea special (huge monsters, touch MOBA combat, Aether Evolution, gear, friends)
     is there in the first version; servers run small sessions with few entities; content is focused; a proven genre;
     each MMO stage can be added on top when evidence supports it.
   - Against: less "massive" at launch; the town needs to feel alive before it is shared.
3. *Single-player only*: cheapest, but drops "better together", a core pillar.

**Decision:** option 2. MMO stages (social town → shared zones and events, guilds → trading, optional arena) are kept
in the roadmap behind evidence gates. Ranked 5v5 and battle royale are removed from the plan, to be revisited only with
strong evidence.

## Decision 2 — Weapon kits instead of separate classes
**Options:** fixed classes (Warrior, Mage, Ranger as in v0.1) vs one character with switchable weapon kits.
**Decision:** weapon kits. Each weapon is a full kit (3 skills + ultimate) with its own mastery. One character's progress
always matters, players can try roles without starting over, and each addition costs one kit and one animation set.
The v0.1 class abilities carry over: Sword and Shield = the Warrior kit, Staff = the Mage kit, Bow = the Ranger kit.

## Decision 3 — Big monsters are the core; families share skeletons; gear is crafted from them; no stat levels
- Every hunt is about one large monster (2–6× the hunter's height) with telegraphed attacks, breakable parts, staggers,
  rage, a territory and a nest. Small creatures are wildlife, never the main event. (v0.1 led with wolves, goblins and
  golems as mobs plus a Goblin King boss.)
- Large-monster families (heavy beast, drake, colossus; later wyvern, serpent) share one rig and core animations;
  species, elemental variants and ranks reuse them. This is the biggest lever on animation and modelling cost. The
  first monster is the Bristleback (a giant boar).
- Gear is crafted from each monster's materials ("wear what you hunt"); part breaks give rarer materials; random rare
  materials have a pity counter. Players can always work towards a goal.
- Power comes from gear, essences and weapon mastery, not character stat levels; hunter rank unlocks tougher monsters
  and regions. (v0.1 had an XP level curve.) This avoids stat inflation and keeps every hunt meaningful.

## Decision 4 — No trading at launch; server-held progress from P3
Account-bound items remove duping, real-money trading and bot incentives. Co-op hunts run on an authoritative headless
Godot server. Solo hunts may run on the phone with server-side plausibility checks for rewards, because cheating then
mostly harms only the cheater; move them to the server if abuse appears. Trading is a late gated stage.

## Decision 5 — Transport chosen by a measured test, starting with WebSocket over TLS
v0.1 proposed ENet (UDP) for the world server. For co-op against monsters, WebSocket over TLS is simpler to host,
encrypted by default and passes mobile networks and proxies, but TCP can stall under packet loss. v0.2 makes WebSocket
the *default first candidate* in the P3 spike with explicit exit criteria (MASTER_PLAN section 9); if it fails them,
UDP (ENet with DTLS, or WebRTC data channels) is tested next. Nothing is locked before measurement.

## Decision 6 — Engine: Godot 4 (unchanged)
Godot is MIT-licensed, has no royalties, exports to Android, runs headless for servers and tests, and suits a small
team. Unreal (heavier on mobile, royalties above a revenue threshold) and Unity (licence and runtime terms) were not
preferred. The exact Godot stable version and renderer are verified and pinned at P0.

## Decision 7 — Art direction and AI-assisted tools
Low-poly stylised art with a limited palette, chosen for production cost, readability and mid-range performance.
AI tools are for development only, never at runtime: Godot MCP (evaluate at P0), MotionBricks (evaluate at P1; models
under the NVIDIA Open Model Agreement, which must be read first; sample motions never ship), ACE-Step 1.5 for music
(MIT; P2 onwards, with originality checks). Every generated asset is reviewed by a person and recorded in
`docs/ASSET_LICENSES.md`.

## Consequences
- The P1 slice is the Sword and Shield kit against one big monster (the Bristleback), not "a Warrior class" against
  a wolf.
- P0 writes its own engine and toolchain ADR as **ADR 0002**; this record stays as 0001.
- Backlog items for ranked 5v5, battle royale and open-world streaming are dropped; MMO features appear only as P6/P7.
- If the owner rejects Decision 1, revert MASTER_PLAN sections 2, 9 and 12 to MMO-first and record the change in a new ADR.
