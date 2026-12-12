# Aetherhunt — Game Design Document

**Current direction, accepted2026-12-12 (ADR0030):** an original Ragnarok-inspired action RPG: town → connected ordinary-monster fields → experience/loot/build growth → party dungeons and occasional bosses. Keep native Android, manual MOBA controls and1–4-player parties initially. The first field slice adds adventurer levels1–10 and two preparation specializations per existing kit; it reuses the current world/art/combat while keeping boss contracts available. Details and limits are in `superpowers/specs/2026-12-12-rpg-field-adventure-design.md`. The v0.2 boss-combat baseline below remains useful for boss contracts; its boss-only/no-character-level assumptions are superseded.

Status: v0.2 proposal, written by the design lead at the owner's request ("decide what is fun: monsters, classes,
everything"). Owner decisions override it. All numbers are starting hypotheses for playtests, not final balance.
All names, creatures and designs are original.

## 1. The fantasy in one line
**You and three friends track a giant beast through a living wilderness, learn its moves, break its tusks, bring it
down, and wear it.** On a phone, with controls as quick as a MOBA.

What makes it fun, in order:
1. **The fight is a dance you learn.** Every big attack is telegraphed; dodging at the last moment feels brilliant;
   the second hunt of a monster feels completely different from the first.
2. **Big, visible progress inside a fight.** A tusk snaps, the monster limps, it flees to its nest. You can see you
   are winning.
3. **Co-op moments, not just co-op damage.** Reviving a friend, freeing someone grabbed by a serpent, four ultimates
   landing together on a toppled monster.
4. **Wear what you hunt.** Every monster becomes a weapon, an armour set and an essence that changes your skills.
5. **Short sessions.** One hunt fits in a bus ride (6–12 minutes).

## 2. Controls and core combat rules
- **MOBA controls** (like the big mobile MOBAs; owner playtest feedback, ADR 0003). **Joystick** (left) to move.
  **Attack** (big button): tap for a swing; hold to keep attacking (a 3-hit chain; each weapon's third hit is its
  strongest). Pressed or held out of reach, the hunter walks in by itself; the stick always takes over.
- **Two skills**: tap for an assisted cast at the target; press and drag to aim (the real hitbox is drawn on the ground
  in blue), release to cast, release over the ✕ to cancel (no cooldown spent). Each has a cooldown. **Ultimate**: charges by landing hits and taking risks (perfect dodges, part breaks), not by waiting.
- **Dodge**: two charges, 1.2 s recharge each (hypothesis); a short invulnerable window at the start. A **perfect dodge**
  (dodging inside the last 0.15 s before a hit lands) gives a flash, slows time briefly and adds ultimate charge.
- **No stamina bar.** Cooldowns and dodge charges do that job and read better on a phone.
- **Auto-target, fixed camera:** the hunted monster is the target automatically (no lock-on button). The camera keeps a
  fixed angle (it never turns, so up on the stick and on a drag is always up on screen) and pulls back to frame big
  monsters. Later, a small target switch may pick a part (head, a breakable part, tail) or another monster.
- **Downed, not dead:** at zero HP you are downed for 15 s; an ally standing next to you for 3 s revives you at 30% HP.
  If nobody comes, you return to camp. The party shares **3 faints** per hunt; the third ends it.
- **Damage (hypothesis):** damage = weapon power × skill multiplier × part multiplier (weak 1.3, normal 1.0, armoured
  0.7) × element factor (weak 1.25, neutral 1.0, resisted 0.75). Numbers on screen are small and quick; part-break and
  weak-point hits get a different colour and sound.

### Monster status effects (built up by hits, shown as a small meter in the monster's health bar)
| Status | Built up by | Effect on the monster |
|---|---|---|
| **Stun** | heavy hits to the head (Hammer, Shield Charge) | dazed for 6 s: free damage, parts break faster |
| **Burn** | fire | damage over time; a burning monster takes extra damage on burned parts |
| **Chill → Freeze** | frost | slows its attacks; at full meter it freezes solid for 4 s |
| **Snare** | traps, roots | held in place 5 s; flying monsters are pulled down |
| **Topple** | repeated staggers on any parts | falls over for 7 s: the big team-damage window |

Each status gets harder to trigger every time it happens in a hunt, so it stays special.

### Team Surge (the signature co-op moment)
When **two or more hunters land their ultimates within 3 seconds of each other**, it becomes a **Team Surge**: a
combined visual and sound, +30% damage for all of them, and a guaranteed stagger. Best on a toppled monster. A party
call-out ("Surge ready!") appears when two or more ultimates are charged. Solo players get a smaller Solo Surge by
landing their ultimate on a toppled or stunned monster.

## 3. Weapons (instead of classes)
One hunter, any weapon, chosen in town. Each weapon is a full kit with a **trait** (its own mechanic), two skills and
an ultimate, plus a natural **role**. Roles are soft: any party works, but a good mix makes hunts smoother.

| Weapon | Role | One-line identity |
|---|---|---|
| **Sword and Shield** (launch) | Vanguard: holds attention, protects | Block at the perfect moment and punish |
| **Aether Staff** (P4) | Controller: elements, freezing, area denial | Shape the battlefield, freeze the monster |
| **Hunter's Bow** (P4) | Marksman: weak points, ranged damage | Charge shots into the weak spot from safety |
| **Great Hammer** (later) | Breaker: stuns and part breaks | Slow, huge, satisfying head smashes |
| **Twin Blades** (later) | Striker: fast damage, mobility | Never stop moving, build the combo |
| **War Horn** (later) | Support: songs that buff and heal the party | Play the party to victory |

### 3.1 Sword and Shield: "Hold the line"
- **Trait, Resolve:** blocking an attack at the last moment (a **perfect guard**) gives Resolve (up to 3). Resolve makes
  your next skill stronger. Teaches timing, rewards bravery.
- **Basic chain:** slash, slash, shield bash (the bash does stun build-up to the head).
- **Skill 1, Cleave:** a wide forward arc; extra damage to the part it hits. Short cooldown (5 s).
- **Skill 2, Shield Charge:** an aimed dash that ends in a bash; stagger build-up; at 3 Resolve it knocks the monster's
  head aside (interrupts many attacks). Cooldown 9 s.
- **Guard (hold the skill-2 button after a charge, or the guard toggle):** blocks frontal attacks at a cooldown cost;
  a perfect guard counters automatically.
- **Ultimate, Bulwark Slam:** leap to a target area, slam: big stagger, and every ally in the circle gets a shield
  for 5 s.
- **Fun check:** the perfect-guard counter must feel like a parry in a fighting game: freeze frame, ring, flash.

### 3.2 Aether Staff: "Shape the field"
- **Trait, Attunement:** basic bolts take the element of your equipped essence (fire, frost or nature); hitting the
  monster's weakness fills Attunement faster, which shortens skill cooldowns.
- **Basic chain:** two bolts and a burst (ranged, homing slightly to the locked target).
- **Skill 1, Frost Field:** place an area that chills the monster while it stands in it (builds Chill → Freeze).
- **Skill 2, Arc Bolt:** an aimed piercing line that hits every part along it; great when the monster is side-on.
- **Dodge replaced by Blink:** a short teleport in the joystick direction (same charges).
- **Ultimate, Starfall:** marks an area; after 1.5 s a meteor of Aether hits it: huge damage, topple build-up. Lining
  it up on a snared or frozen monster is the skill.

### 3.3 Hunter's Bow: "Find the weak spot"
- **Trait, Draw:** holding the basic attack draws the bow (3 levels); releasing at full draw on a weak point does
  critical damage. Moving while drawing is slower.
- **Skill 1, Snare Trap:** throw a trap; the next time the monster steps on it, it is snared (flyers are pulled down).
- **Skill 2, Piercing Shot:** an aimed shot that passes through the monster, hitting every part in its line.
- **Dodge, Roll Shot:** the dodge ends with a quick arrow (keeps the bow player shooting while dancing).
- **Ultimate, Rain of Arrows:** an area volley for 4 s that **marks weak points**: everyone in the party does extra
  damage to marked parts for 10 s.

### 3.4 Later weapons (sketches)
- **Great Hammer:** hold to charge (3 levels); full charge to the head stuns. Skill: Ground Pound (area, knocks small
  monsters away). Skill: Spinning Smash (a dash that keeps hitting). Ultimate: Earthshaker (a quake that stuns and
  breaks any part it hits). The part-breaking specialist.
- **Twin Blades:** a combo meter that grows while you keep hitting without being hit; at max, attacks become a whirl.
  Skills: Dash Through (go through the monster, cutting every part), Spiral (spin up a leg or tail). Ultimate: Blade
  Storm.
- **War Horn:** each skill is a **song note**; playing two notes in a row performs a **song** (attack up, defence up,
  heal over time, resist element). Ultimate: Grand Finale (all songs at once, revives a downed ally). The support role
  for players who love keeping the team alive.

## 4. Aether Evolution (essences)
Defeating a monster species for the first time gives its **essence**. One slot to start, a second later. Each essence
changes a skill or gives a passive, always with a trade-off. Every big monster has one; variants have their own.

| Monster | Essence | Effect | Trade-off |
|---|---|---|---|
| Bristleback | **Rampage** | your dash becomes a short charge that knocks small creatures back and does stagger damage | dodge recharge +0.4 s |
| Moss Golem | **Mossguard** | after a perfect dodge or guard, gain an armour shell (absorbs one hit) | move speed −8% |
| Ember Drake | **Ember Heart** | your defensive skill (Guard, Blink, Roll Shot) is replaced by a short fire cone | you lose that defence |
| Gloomfang | **Shadowstep** | after a dodge you are hidden for 1 s (the monster loses track of you) | −10% damage for 3 s after |
| Sandcoil | **Burrow** | your dodge goes underground: longer and safer | slower to come back up |
| Frostmane | **Thunderous Roar** | your ultimate also roars: small creatures flee, the monster flinches | ultimate charges 10% slower |
| Rime Drake | **Rime Heart** | like Ember Heart, but a frost cone that chills | you lose that defence |
| Cinderwing | **Skyborne** | basic chain's third hit becomes a leaping strike | landing leaves you briefly open |

Rules: essences never stack the same tag twice; cooldowns have floors; the monster book shows every essence you have
and what it changes for each weapon (an essence can behave a little differently per weapon: that is half the fun).

## 5. Monsters
### 5.1 Design rules for every big monster
- **One memorable hook** (a mechanic only this monster has) and a clear silhouette.
- **4–8 attacks**, each with a readable wind-up (body language + ground telegraph) and a recovery window to punish.
- **2–3 breakable parts**; each break changes the fight a little (an attack gets shorter, a weakness opens).
- **Habits on the map:** territory, a nest, feeding, sleeping, a rival it fights.
- **Rage:** when angry its eyes or body glow, it moves faster and adds one move or combination; it calms after a while.
- **It runs away when weak** (limps, heads to its nest to sleep): a chance to set traps, and a "we've got it" moment.
- **Never unfair:** no instant hits, no unavoidable attacks, no stun-locks; every new attack gets introduced readably.
- **Hunt length targets (solo, P2 gear):** first monster 4–6 min; regular 6–9 min; apex 8–12 min.

### 5.2 Families (one rig each; species reuse it)
| Family | Shape | Species |
|---|---|---|
| **Beast** | heavy quadruped | Bristleback, Ironhide, Magmaback, Starhorn |
| **Drake** | flightless winged lizard | Ember Drake, Rime Drake, Ashcrown (apex) |
| **Colossus** | heavy biped, stone or wood | Moss Golem, Ruin Golem, Hollow King |
| **Prowler** | lean big cat or wolf | Gloomfang, Duskfang |
| **Serpent** | long body, burrows | Sandcoil, Nightcoil |
| **Brute** | huge ape-like biped | Frostmane, Thunderbrow |
| **Wyvern** | flying, two legs and wings | Cinderwing, Seraphwing |

Seven rigs cover the first six regions. Variants and ranks (tougher versions with new moves and elements) multiply
content cheaply.

### 5.3 Emerald Forest monsters (fully designed: built in P1–P2)

#### Bristleback, the giant boar (Beast; no element; first monster)
*A boar the size of a truck with a mane of iron-hard bristles. Wallows in mud to cool off. Grumpy, not evil.*
- **Hook:** the **charge**. It scrapes its hoof twice (sound + dust), then charges in a straight line. Dodging sideways
  at the last moment is the first big "I did it" lesson. In rage it chains two or three charges.
- **Attacks:** Charge (scrape → straight line → skids to stop, open for 2 s); Tusk Sweep (lowers head, swipes a wide
  front arc); Stomp (rears up, slams: small ring around it); Mud Fling (kicks mud backwards at anyone behind: slows);
  Rage only: Triple Charge, then exhausted (pants for 4 s: free damage).
- **Parts:** tusks (break → Tusk Sweep gets shorter; rare tusk material); bristle mane (break → it takes more damage
  on its back); tail (weak point, small).
- **Map habits:** roots for food in clearings; wallows in the mud pool (healing slowly; hitting it there makes it slip);
  sleeps in a hollow under a fallen tree. Rival: Moss Golem (they shove each other if they meet).
- **Weak to:** fire on its muddy back after it dries; neutral otherwise. **Essence:** Rampage.
- **Gear:** Bristle armour (tough, small knockback resistance); Tuskcleaver weapons.

#### Moss Golem (Colossus; nature; second monster)
*A walking hill of mossy stone with a glowing Aether core in its chest, older than the forest.*
- **Hook:** **armour you peel off**. Its arms and chest are covered in moss-stone plates. Break the plates to expose
  the glowing core (weak point). The plates slowly regrow, so the party must press the advantage.
- **Attacks:** Hammer Fist (raises an arm high, slams: area under the fist); Root Line (punches the ground: a line of
  roots erupts towards a hunter, telegraphed by cracking earth); Boulder Toss (rips a rock from the ground, throws it
  at the farthest hunter); Regrowth (kneels, moss spreads back over broken plates: interrupt it with staggers);
  Rage: Root Line becomes a cross of four lines.
- **Parts:** left arm plate, right arm plate, chest plate (all three expose the core); the core (weak point, only when
  exposed).
- **Map habits:** stands still among trees and looks like a hill until disturbed (a "wait, that hill moved" moment);
  absorbs sunlight in a clearing to heal. Rival: Bristleback.
- **Weak to:** fire on moss plates (burn spreads across moss), frost on the core. **Essence:** Mossguard.
- **Gear:** Mossheart armour (defence, slow regeneration out of combat); Stonegrove weapons.

#### Ember Drake (Drake; fire; Emerald Forest apex)
*A flightless lizard-dragon whose scales smoulder. It nests in the burnt heart of the forest.*
- **Hook:** **heat**. Its scales glow brighter as it fights. At full heat it is faster and its fire spreads, **but its
  glowing scales take extra damage**. Freezing or breaking its crest cools it down. Risk and reward in one meter.
- **Attacks:** Fire Breath (rears its neck, then a cone; leaves burning grass for a few seconds); Tail Lash (spins
  half-around, tail sweeps behind it); Ember Spit (three fireballs at different hunters, each marked on the ground);
  Pounce (crouches, leaps onto a target area); Heat Burst (at full heat: an explosion around it, telegraphed by
  scales flashing white, then it cools and is exhausted).
- **Parts:** head crest (break → shorter breath, heat builds slower); tail (break → Tail Lash shorter; rare material);
  wing stubs (break → Pounce shorter).
- **Map habits:** basks on sun rocks; hunts Bristlebacks (a scripted turf war if both meet: the Drake usually wins
  and you can use the distraction); nests in a burnt clearing full of ember pools.
- **Weak to:** frost. **Essence:** Ember Heart.
- **Gear:** Ember armour (fire resist, more damage while burning enemies); Drakefang weapons.

#### Forest wildlife (small rig, never the main event)
Forest wolves (packs; they flee when a big monster roars), goblin scavengers (steal your dropped materials if you
leave them: chase them!), mossbugs (gathered for potions), glowfrogs (light up dark paths).

### 5.4 Later regions (hooks to build when their turn comes)
- **Forgotten Ruins (hunter rank 3–4):** **Ruin Golem** (Colossus, earth: rune beam from the core sweeps the arena;
  activates ancient pillars you can topple onto it). **Gloomfang** (Prowler, shadow: vanishes in dark areas, only its
  glowing eyes and footprints show; light it up with flares or fire). **Sandcoil** (Serpent, earth: burrows and
  surfaces under hunters, telegraphed by a ring of moving sand; it can **grab a hunter**: friends free them by hitting
  its head, the classic co-op rescue).
- **Frostpeak (5–6):** **Frostmane** (Brute, frost: throws snow boulders, chest-pounds to buff itself; break its horns
  to stop the buff). **Rime Drake** (frost variant of the Drake: icy breath freezes the ground into slippery ice).
  **Ironhide** (armoured Bristleback: only the Great Hammer or stuns crack its plates easily).
- **Dragonlands (7–8):** **Cinderwing** (Wyvern, fire: flies and dive-bombs; ground it with snares, flares or wing
  breaks). **Magmaback** (lava Beast that leaves magma trails). **Ashcrown** (apex Drake, bigger, multi-phase).
- **Shadowlands (9–10):** **Nightcoil** (shadow Serpent that hides in fog), **Duskfang** (Prowler pack-leader that
  summons shadow wolves), **Hollow King** (an armoured Colossus that duels: it challenges one hunter at a time).
- **Celestial Realm (11–12):** **Seraphwing** (light Wyvern: reflects projectiles while its wings are open),
  **Starhorn** (Beast whose horn calls down falling stars), **Thunderbrow** (Brute that charges itself with lightning).
- **The Void (endgame):** **Void-touched** versions of earlier monsters (new move, new weakness, better materials),
  and **The Unmade**, a colossal shapeshifting monster planned as the first world monster for MMO stage 2.

## 6. Hunts and the map
- **A hunt:** accept at the quest board → arrive at the camp → the **Aether sprite** (a small glowing companion) points
  towards fresh tracks; collecting 3 tracks reveals the monster on the map → fight → it moves between areas, enrages,
  flees when weak → defeat → carve (tap the body) and collect broken parts → return.
- **Map events:** turf wars between big monsters (stay back or exploit them), environmental traps (falling logs, rocks
  over a ledge, a dam you can break), weather (rain puts out fire, helping against the Ember Drake).
- **Expeditions:** a free roam with no target and no timer: gather, find hidden caves, watch monsters, fight what you
  like. Calm sessions are good for retention.
- **Hunt variety:** the same monster in a different map area, at night, in rage from the start, or as a pair.
- **Time limit:** 20 minutes (generous; the target is 6–12).

## 7. Progression
- **Hunter rank (HR):** goes up by completing hunts. Each HR band ends with an **apex hunt** (the region's apex) that
  unlocks the next region. HR 1–2 Emerald Forest, 3–4 Forgotten Ruins, 5–6 Frostpeak, 7–8 Dragonlands, 9–10 Shadowlands,
  11–12 Celestial Realm, then the Void.
- **Gear:** a weapon and an armour set from each monster. Armour slots at launch: helm, body, boots; a **3-piece set
  bonus** that is a sidegrade (e.g. Bristle set: knockback resistance). Weapons upgrade along trees using monster
  materials. Charms and rings later.
- **Weapon mastery:** using a weapon unlocks skill variants (e.g. Cleave → Rising Cleave that launches small creatures),
  outfits and titles. Never raw stats.
- **Monster book:** every species with its weaknesses (revealed after your first hunt of it), parts, habits, essence,
  and your record (hunts, fastest time, parts broken). Completing entries gives cosmetic rewards.
- **Items you bring (light):** potions (heal), flares (ground flyers, blind for 3 s), cooling or warming drinks for
  Frostpeak and Dragonlands. No item micromanagement.

## 8. Aetherhaven (the town)
- **The Hunters' Lodge:** the quest board, your hunter rank, party gathering (later the shared social space).
- **The Forge:** craft and upgrade weapons and armour; shows what each monster's materials make.
- **The Aether Shrine:** equip essences; preview how each essence changes your current weapon.
- **The Cookhouse:** a meal before a hunt gives a small buff (more health, faster ultimate). Warm, funny cooks; a place
  for personality.
- **The Training Yard:** a straw dummy and a wooden Bristleback to practise each weapon's moves and perfect dodges.
- **Your room:** outfits, trophies (a broken tusk on the wall), cosmetics.

## 9. A light story
Aether storms have been waking the old monsters of the land. Aetherhaven's Hunters' Lodge keeps the balance: hunters
learn each beast, take only what they need, and carry the monsters' Aether with them. Each region's apex is restless
because something is draining the Aether towards the Void. Short scenes after each apex hunt; no long cutscenes;
the world is told through the monster book, the Cookhouse cooks and the Lodge.

## 10. The first hour
1. **0–2 min:** wake up in Aetherhaven; the Lodge master hands you a Sword and Shield; the Training Yard teaches move,
   attack, dodge and the perfect dodge on the wooden Bristleback.
2. **2–10 min:** first hunt: a young Bristleback in a small part of the forest. The Aether sprite teaches tracking; the
   fight teaches the charge, the tusk break and the flee. Victory, first carve.
3. **10–15 min:** back in town: craft the first Bristle helm (an instant visible upgrade); the Shrine gives the
   Rampage essence; try it on the wooden Bristleback.
4. **15–30 min:** hunt the Moss Golem: the "hill that moves" reveal, breaking plates to reach the core. Invite a
   friend at any time (from P3).
5. **30–60 min:** hunter rank 2, the full forest map, the Ember Drake apex hunt: the first real wall, and the first
   Team Surge with friends.

## 11. Balance guardrails
- Monsters scale with party size through health (+70% per extra hunter, hypothesis) and stagger thresholds, never by
  one-shot damage.
- No attack should take more than 60% of a fresh hunter's health (hypothesis), except a clearly telegraphed apex
  move that can be avoided.
- Every weapon should beat every monster solo with fitting gear; some weapons are better against some monsters, never
  required.
- Track in playtests and bots: hunt length per weapon, faints per hunt, which attack downs people most (too many
  means the telegraph is unclear), essence pick rates, parts broken per hunt.

## 12. Scope for each phase (what to build, what to leave)
- **P1:** Sword and Shield (full kit: basic chain, Cleave, Shield Charge, guard, perfect guard, dodge; the ultimate can
  wait for P1's end), the Bristleback (Charge, Tusk Sweep, Stomp first; tusk break; rage with Triple Charge), auto-target and the
  fixed MOBA camera, downed and revive (solo: back to camp). One clearing.
- **P2:** the forest map, tracking with the Aether sprite, the Moss Golem and the Ember Drake, wildlife, statuses Stun
  and Burn and Chill, the Training Yard, Forge, Shrine, Lodge, the first three essences, the monster book.
- **P3–P4:** co-op (revive, Team Surge, Sandcoil-style grabs later), the Aether Staff and Hunter's Bow, the full Emerald
  Forest roster including variants, the Cookhouse and your room.
- **Later:** the other regions in order, the Great Hammer, Twin Blades and War Horn, expeditions with hidden caves, then
  the MMO stages from MASTER_PLAN section 12.
