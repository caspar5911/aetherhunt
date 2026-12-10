# ADR 0028: Mossbrook, a walkable town hub

Status: accepted on owner request ("create a small town with npc ... like open world and monster around roaming"), 2026-12-10.

The game now boots into Mossbrook, a small walkable town, instead of the menu. The hunter walks it with the hunt's joystick (no combat buttons). Four NPCs run the existing preparation pages: Captain Reyna, the Hunt Master, by the forest gate (Target + HUNT), Brann the Smith (Forge), Elder Wynn (Quests and Today's Trial) and Tomas the Trainer (Loadout + Practice). Walking up to one shows a thumb-sized TALK button where ATTACK sits in a hunt. TALK opens that page of the unchanged launcher over the town, and its Town button closes it. Four villagers walk loops and chatter. A gold "!" marks the Smith when an upgrade is affordable and the Elder when a daily quest can be claimed.

Kept fast, per the owner's earlier "less walking before fights" direction. The hunter arrives at the gate, already in talking range of the Hunt Master. A debrief's Hunt again still restarts directly, Home returns to the town gate, and Upgrade gear arrives beside the Smith with the Forge open. The overlay keeps every launcher path: a broken save or an unfinished hunt opens it straight away, so Recover backup and Close unfinished hunt stay reachable, and Settings and developer tools stay inside it.

The town is presentation only. Progression, rewards, gates, hunts and authority all still go through the launcher and hunt code, unchanged. The NPCs are not hunters, so they don't join the "hunters" group. The art is original primitive geometry with the shared ink outline. NPCs and trees reuse CC0 models already listed in ASSET_LICENSES.md (Quaternius Hooded Adventurer, Animated Woman and nature pack), recoloured in code. No new downloaded assets.

The layout is data (client/town/town_layout.gd) with checked rules: spawns open, NPCs clear, villager routes clear, every page reachable, and the Hunt Master in range of arrival. tests/town_scene.gd drives the real scene end to end.

Not done yet (phase 2): several monsters roaming the forest at once, engaged by walking up to them. The simulation, authority and reward ledger are built around one monster per hunt. Phase 2 should keep that: one engaged monster per hunt record, with others roaming visibly and engaging in turn. Only species and tiers the profile has unlocked may roam.
