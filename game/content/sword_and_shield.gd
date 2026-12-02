extends RefCounted
## Sword and Shield (Vanguard): the first weapon kit. Data only (docs/GDD.md §3.1). Times in seconds, distances in
## metres. Strikes happen at the end of their wind-up ("the hit frame"); the hunter is rooted during wind-up and
## recovery unless a move says otherwise.

const DATA := {
	id = &"sword_and_shield",
	name = "Sword and Shield", geometry = &"vanguard", basic_label = "Slash", dodge_label = "Dodge",
	hunter_hp = 150,
	# The basic chain: slash, slash, shield bash. Pressing during a step's recovery queues the next one.
	chain = [
		{windup = 0.12, recovery = 0.22, damage = 24, stagger = 10, radius = 2.2, half_angle_deg = 50.0},
		{windup = 0.12, recovery = 0.22, damage = 26, stagger = 10, radius = 2.2, half_angle_deg = 50.0},
		{windup = 0.2, recovery = 0.38, damage = 40, stagger = 34, radius = 1.9, half_angle_deg = 35.0},
	],
	chain_reset = 0.6, # (a pause longer than this after a step starts the chain again)
	chain_buffer = 0.5, # (a press buffered during a swing plays next, but expires after this long)
	cleave = {label="Cleave", cooldown = 5.0, windup = 0.22, recovery = 0.32, damage = 70, stagger = 30, radius = 2.8, half_angle_deg = 65.0},
	shield_charge = {label="Shield Charge", status = &"stun", buildup = 55, cooldown = 9.0, dash = 3.6, dash_time = 0.22, recovery = 0.3, damage = 46, stagger = 70, radius = 1.4},
	guard = {move_scale = 0.35, block_ratio = 0.25, front_dot = 0.25, knockback_scale = 0.3},
	# Perfect guard: the guard started within this window before the hit lands. Perfect dodge likewise. Phones add
	# touch latency: tune these on devices (docs/STATUS.md).
	perfect_window = 0.15,
	# Resolve: +1 per perfect guard (max 3). The next Cleave or Shield Charge spends it all: +20% damage and stagger per
	# point. A Shield Charge at full Resolve that hits the head during a wind-up also interrupts that attack.
	resolve_max = 3,
	resolve_bonus = 0.2,
	dodge = {charges = 2, recharge = 1.2, invulnerable = 0.2},
	# Ultimate, Bulwark Slam. No mana: an Aether gauge (0..100) fills by fighting well: damage dealt, perfect dodges and
	# guards, part breaks (never by waiting). Full: drag to aim a landing spot (tap = at the monster), leap
	# (invulnerable), slam: big damage and stagger in a circle, interrupts any wind-up, and a shield on the hunter.
	ultimate = {label="Bulwark Slam", solo_bonus=0.15, aether_max = 100.0, per_damage = 0.05, per_perfect = 15.0, per_break = 15.0,
		leap_max = 6.0, leap_time = 0.45, recovery = 0.45, radius = 3.4, offset = 0.0, damage = 190, stagger = 170,
		shield = 45.0, shield_time = 5.0},
	downed_time = 15.0,
	faints_allowed = 3,
}
