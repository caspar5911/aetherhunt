# Online preparation (RPG-04 slice): use trusted rewards between hunts

Status: proposed 2026-12-13, for review before code.

## Problem

Online rewards (party field, Ember Ridge, the party barrow, cards) are saved in the trusted store, but a player can
only see them in the party screen's progress line, and can never spend them: crafting, equipping and socketing are
preparation actions, and the rules refuse them while a visit is active. An online member's visit is begun at join and
stays active for the whole party session, so a "prepare" message on the hunt connection would always be refused.

## Decision

A separate, ticket-authenticated **preparation connection** to the authority process that never begins a visit.

- **Who serves it:** a separate entry script, `network/prepare_server.gd`, that extends the WSS authority server the way
  `tests/party_barrow_authority.gd` extends the ENet one, never builds a session or a simulation, and leaves the session
  and hunt code untouched (the existing network matrix must pass unchanged). WSS only: preparation is low-rate request
  and response. It uses the same trusted store adapter (`AsyncTrustedStore`) and the service token from the
  environment. Clients never hold the service token. Preparation invitations are issued by the operator, like party
  invitations today.
- **Ticket scope:** the operator sets `AETHERHUNT_PREPARE_SCOPE` (for example `prepare`). A ticket issued for that scope
  admits exactly one connection for its owner; tickets for a hunt scope are refused, and prepare tickets are refused
  by hunt authorities (the scope check already compares exact strings).
- **Messages:**
  - `join {version, content, ticket}` → `prepared {ok, view, saving:false}` with `Rules.view(profile)` (never hunts,
    ledger or salts). Refused with `interrupted_hunt_requires_recovery` when the profile has an active visit.
  - `prepare {op, action, payload}` → `prepared {ok, view}` or `{ok:false, reason}`. `action` is one of `craft`,
    `equip`, `socket`, `essence`, `variant`, `specialize`; anything else is `schema`. `claim` is excluded on purpose:
    its date comes from the client. `op` is a client-chosen id matching `[A-Za-z0-9_-]{1,40}` (no colon, so it can
    never take the shape of a hunt operation); the authority saves it as `owner:prepare:op`, so an exact retry is
    idempotent through the ledger. A join whose `owner:prepare:` + 40 characters would exceed the rules' 100-character
    operation limit is refused, as `scope_fits` does for hunts.
  - Requests are applied in order, one in flight per connection; `progression_busy` while the store is pending.
  - **No cached profile.** Every request loads the owner's profile fresh, applies, and commits against that revision. A
    stale-revision reply (another process wrote first) reloads and reapplies once; that is safe because the operation
    is idempotent through the ledger.
- **Authority:** every change goes through `Rules.apply` in the trusted store; the client only names the action. No
  HP, reward, position or time value comes from the client; preparation actions grant nothing (they only spend owned
  materials and cards), so the slice adds no reward authority.

## Client

- **Online Forge screen** (`client/party/online_forge.gd`), opened from the party screen's "Online hunter" button with a
  preparation invitation. It shows level and XP, materials, the weapon and armor upgrade rows, card sockets and the card
  album, all computed from the view by the existing `upgrade_plan.gd` helpers (they read only `items`, `equipped`,
  `inventory` and `adventure`). Buttons send `prepare`; the screen shows the returned view or the refusal.
- The solo town keeps the local profile. One character across solo and online is the owner's decision (how the two
  progressions merge), not this slice's. RPG-05 stays in progress with its gap narrowed: online rewards become
  spendable from the party screen but still do not show in town.

## Proof

- Unit: message validation (allowed actions, op length, unknown keys), op prefixing, view-only replies.
- Process test `tools/test_online_prepare.py` with the real trusted service. **The real path first:** a real party
  field session through the authority, an explicit leave, then a prepare join that succeeds and a socket that saves
  (if the visit is still active after the leave, that is fixed first). **The cross-process race:** a prepare commit
  lands between a hunt authority's load and its begin; the owner must still be able to join that hunt afterwards (never
  stuck on `progression_pending`). Then: seed a profile with materials and a card;
  connect with a prepare ticket; craft, equip and socket through messages; read the store and check the item, the
  socket and the spent counts; resend the same `op` and check nothing is spent twice; a hunt-scope ticket and a reused
  ticket are refused; an `active` profile is refused; a `finish` or `field_kill` action is refused as `schema`.
- Scene test: the Online Forge's buttons send the right messages and render the returned view.
