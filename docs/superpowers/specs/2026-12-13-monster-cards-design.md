# Monster cards (RPG-11)

Date: 2026-12-13. Branch: `codex/protected-party-transport`.

## Why

In Ragnarok Online a rare drop from an ordinary monster, slotted into a piece of gear, is a long-term chase. Aetherhunt
already has boss essences (one passive, chosen at a time) and crafted gear with levels. What it lacks is a reason to
keep hunting ordinary field and barrow monsters once their commons are no longer needed. Cards add that.

## Rules

- **Three cards.** There is one card per species that can be defeated as an ordinary monster: bristleback, bogfrog
  and sporeling, in the fields and the barrow.

  | Card | Slots | Effect when the item is equipped and applies |
  |---|---|---|
  | `bristleback_card` | weapon | +8% damage (added to the gear damage bonus) |
  | `bogfrog_card` | helm, body, boots | +18 max health |
  | `sporeling_card` | helm, body, boots | dodge recharges 0.15 s faster (never below 0.6 s) |

- **Drop.**
  - Every saved ordinary defeat (`field_kill`) drops its species' card when
    `op.sha256_text().left(8).hex_to_int() % 100 < 4` (4%).
  - Not `String.hash()`: it gives near-consecutive values for consecutive respawns (`...kill:1:1`..`:9` gave
    96, 97, 98, 99, 0, 1, 2, 3, 4), so a spawn would drop cards in streaks. The existing `finish` roll keeps
    `hunt.hash()`, because changing it would change the receipts of finish saves whose acks were lost.
  - The roll is deterministic per operation id (owner, visit, spawn, generation), so an exact retry gets the same
    answer. Online, the authority sets the visit id, so a client cannot reroll it; solo play names its own visits.
  - The card counts in `last_rewards`, so the existing reward toasts and the debrief show it.
- **Socket** (new transaction `socket {item, card}`), only in preparation (no active hunt):
  - the item must be owned and empty, and the card owned and allowed in the item's slot;
  - socketing consumes the card by decrementing its count, never by erasing the key: `last_rewards` may still name
    it, and validation requires every `last_rewards` id to be in the inventory;
  - it cannot be undone, as in RO;
  - a card stays in the item when the item is upgraded (`craft` with a source).
- **Profile schema 5.**
  - Every item gains `card` (`""` or a card id valid for its slot).
  - The inventory accepts the three card ids.
  - Migration from 4 fills `card: ""`.
  - The trusted store accepts schema 5.
  - Older clients see `newer_schema`, as designed.

- **Where effects apply.** A card applies when its item applies: an equipped armor piece, or the equipped weapon when
  it matches the weapon in hand.
  - Damage is added to the gear damage bonus before the moves are scaled.
  - Health is added with the gear's health.
  - Dodge is applied after the essences, with a floor of 0.6 s.
  - Cards in several armor pieces stack: three bogfrog cards give +54 health.
- **Known edge.** A `field_kill` receipt includes its rewards. A defeat saved under schema 4 whose ack was lost, and
  retried after the upgrade, can roll a card and get `receipt_mismatch`. It is recorded here and not handled.

## Client

The preparation screen (`client/launcher.gd`):
- lists cards owned, with counts and effects;
- for an owned item with an empty socket, offers "Socket <card>" for each fitting card held;
- shows a socketed item's card in its gear line.

Reward toasts already name inventory rewards; the card gets a readable name.

## Tests

- **Units:**
  - the drop roll (deterministic, about 4% over many op ids, same on retry);
  - socket rules (ownership, slot, empty socket, consumes, preparation only, unknown card);
  - a card kept through an upgrade;
  - resolve applies each effect only when its item applies;
  - schema 4 to 5 migration, with validation refusing a bad card or a card in a wrong slot.
- The trusted store accepts schema 5 (Python store test).
- **Existing suites** (the progression loop, field and barrow adventure, trusted runs) stay green. Content-version
  strings change, so the protocol's content version changes and joins stay matched.

## Additions (2026-12-13, after the first push)

- **Visit salt.** Online, the hunt id is the authority's configured scope, so anyone who knew it could compute which
  defeats drop and farm only those. Each visit's begin now carries a random `salt` (24 hex digits from
  `HuntProgression.begin_payload`, generated wherever the visit is saved: the client solo, the authority online). The
  salt lives in the hunt record, which is not part of the profile view, and the roll is `card_roll(op + salt)`.
  Payloads and records from before salts read as `""` (the unsalted roll).
- **Boss cards.** A won boss hunt (any tier, the Barrow included) drops its species' card 10% of the time, rolled from
  the finish operation id and the visit's salt. One card per species from both sources. New cards: Gloomling (boots,
  +6% move speed), Emberwing (weapon, ultimate charges 20% faster), Moss Golem (body, +36 health).
- **Online.** The authority saves defeats and wins through the same rules, so cards drop online and socketed effects
  apply to the authority's kit. `tools/test_party_barrow.py --trusted` seeds a member with a socketed Bogfrog helm
  (authority max HP = plain + 18) and checks every saved defeat against the salted roll (Python SHA-256, pinned to the
  GDScript roll by fixed vectors in `test_monster_cards.gd`). Socketing against the trusted profile waits for the
  online-preparation slice of RPG-04.
