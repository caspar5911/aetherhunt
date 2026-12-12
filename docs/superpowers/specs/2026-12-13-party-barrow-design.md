# Party Thornveil Barrow through the authority (RPG-05, step 2)

Status: engineering design under the owner's approved RPG direction, 2026-12-13. Builds on the local barrow
(`2026-12-13-thornveil-barrow-dungeon-design.md`) and the protected party transport (ADR0031).

## Goal
Two to four hunters clear Thornveil Barrow together through the existing authority: the same rooms, nine Barrow
monsters, the Warden waking on clear, and each member's rewards saved through the trusted progression store.

## Authority
- Session config `mode="field"` with `world_id="thornveil_barrow"` builds `DungeonSim` on the barrow world
  instead of `FieldSim` on the Emerald Forest. `--world=thornveil_barrow` selects it on the command line.
  Any other `world_id` is still refused.
- Begin: each member's visit uses tier `dungeon`, species `moss_golem` and the session's hunt scope, so the
  existing rules apply unchanged: level-3 gate, ordinary kills saved exactly once at 20 XP, Warden win
  (+40 XP, plus 60 XP and a guaranteed rare), no gathering.
- A member below adventurer level 3 is refused at join with `level_gate` before taking a slot. Fixture runs
  without a store skip progression as today.
- Snapshot: `world_id` is the barrow. Creatures include the Warden (spawn 100) once awake.
  `boss_awakened` is visible to clients as the creature's appearance, not as a new message type.

## Client
- `party_state` builds its world from the snapshot's `world_id`, accepting only registered worlds; today it is
  fixed to the forest. The party screen rebuilds the scenery when the world changes.
- Creature views follow the snapshot species (the Warden shows as a Moss Golem).
- Banner on the Warden's first appearance and on a won result, as in the local barrow.

## Tests
- Session unit: barrow session builds `DungeonSim`; unknown worlds refused; a level-2 member refused with
  `level_gate`; the Warden spawns only after nine kills.
- Party state unit: the barrow `world_id` makes the barrow world; an unknown id is refused.
- Real-process: a two-client trusted DTLS barrow run clears the chambers, sees the Warden, wins, and both
  profiles gain 9×20 + 40 + 60 XP and a rare exactly once (exact retry returns the original receipt).

## Out of scope
Public hosting, matchmaking, party creation from town (the operator still provides the endpoint),
refusal feedback for party clients, and new art.
