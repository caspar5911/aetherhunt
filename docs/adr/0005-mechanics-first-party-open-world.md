# ADR 0005 — Mechanics first; four-player party open world

Date: 2026-12-01. Status: **Accepted owner direction; independent bounded implementation authorized.**

## Owner decisions

- Settle core mechanics before substantial graphics, detailed level design and a larger roster of objects.
- Include working online co-op in that mechanical foundation.
- Keep open-world exploration: large freely explorable hunting maps, shared by a party of 1–4. The owner accepted this approach after comparing it with a world shared by many unrelated parties.
- Retain persistent character progression and authoritative online simulation. A shared social town and MMO-scale features remain later work.

This confirms the party-instance direction of ADR 0001; it changes the delivery priority to mechanics first. It does not declare the phone playtest passed or authorize paid infrastructure, opening public ports, automatic merges, store publication or production hosting.

## Alternatives considered

1. Party copies of open maps: chosen. Keeps exploration and hunting with friends while bounding concurrent players and interactions in each simulation.
2. A world shared by many parties: deferred. Adds capacity, visibility, world-state and gameplay problems before the core loop is settled.
3. Solo-only foundation: rejected for this milestone because the owner explicitly included online co-op.

## Consequences

Build and test one complete greybox exploration/hunt/progression/co-op loop before scaling content. Use representative different weapons and monsters to prove reuse. New content using established mechanics should mostly be definitions and assets; novel abilities and animation timing may still need gameplay code and testing.

The bounded implementation and acceptance criteria are in `docs/superpowers/specs/2026-12-01-mechanics-foundation-design.md`. The owner's later instruction “can you do everything on your own first,” followed by “resume,” delegates routine decisions and implementation of that scope. Record choices and verification without repeating approval questions. Public hosting, paid services, production release and merging remain outside this execution.
