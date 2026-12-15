extends RefCounted
## Pure reducer shared by development solo and trusted headless authority. No IO or scene dependencies.
const Content := preload("res://content/progression_content.gd")
const Registry := preload("res://content/content_registry.gd")
const Trials := preload("res://content/trials.gd")
const Quests := preload("res://content/quests.gd")
const Protocol := preload("res://network/protocol.gd")
const Growth := preload("res://content/adventure_growth.gd")
const Field := preload("res://content/field_content.gd")
const Patrol := preload("res://content/field_patrol.gd")
const Dungeon := preload("res://content/dungeon_content.gd")
const SCHEMA := 5

static func fresh(owner: String) -> Dictionary:
	return {"schema":SCHEMA,"owner":owner,"revision":0,"inventory":{},"items":{},"equipped":{},"essences":[],"essence":"",
		"mastery":{},"book":{},"wins":0,"rank":1,"hunts":{},"active":"","ledger":{},"last_rewards":{},"variant":"","adventure":{"xp":0,"jobs":{}},
		"quests":{"date":"","wins":0,"wins_species":"","parts":0,"parts_species":"","trial":0,"trial_species":"","claimed":[]}}

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}

static func normalized(value: Variant) -> Variant:
	if value is float and is_finite(value) and value == floor(value) and absf(value) <= 2147483647: return int(value)
	if value is Dictionary:
		var out := {}
		for key in value: out[key] = normalized(value[key])
		return out
	if value is Array:
		var out := []
		for entry in value: out.append(normalized(entry))
		return out
	return value

static func canonical(value: Variant) -> String:
	return JSON.stringify(normalized(value),"",true)

const VIEW_FIELDS := ["schema","owner","revision","inventory","items","equipped","essences","essence","mastery","book","wins","rank","last_rewards","variant","adventure"]
static func view(p: Dictionary) -> Dictionary:
	var result := {}
	for field in VIEW_FIELDS: result[field] = normalized(p[field])
	return result

static func valid_view(value: Variant) -> bool:
	if not value is Dictionary or not Protocol.keys_exact(value,VIEW_FIELDS): return false
	var p := fresh("")
	for field in VIEW_FIELDS: p[field] = value[field]
	return valid(p)

static func valid(p: Variant) -> bool:
	if not p is Dictionary or not Protocol.keys_exact(p,fresh("x").keys()) or p.schema != SCHEMA or not Protocol.text_id(p.owner) or p.owner.is_empty():
		return false
	for key in ["revision","wins","rank"]:
		if not Protocol.integer(p[key]): return false
	if not p.adventure is Dictionary or not Protocol.keys_exact(p.adventure,["xp","jobs"]) or not Protocol.integer(p.adventure.xp) or p.adventure.xp>Growth.MAX_XP or not p.adventure.jobs is Dictionary:return false
	for weapon in p.adventure.jobs:
		if not p.adventure.jobs[weapon] is String or Growth.job(weapon,p.adventure.jobs[weapon]).is_empty() or Growth.level(int(p.adventure.xp))<2:return false
	for key in ["inventory","items","equipped","mastery","book","hunts","ledger","last_rewards","quests"]:
		if not p[key] is Dictionary: return false
	var q: Dictionary = p.quests
	if not Protocol.keys_exact(q, fresh("x").quests.keys()) or not q.date is String or q.date.length() > 10: return false
	for counter in ["wins","parts","trial"]:
		if not Protocol.integer(q[counter]) or q[counter] < 0: return false
		if not q[Quests.COUNTERS[counter]] is String: return false
	for id in q.claimed:
		if id is String and Quests.QUESTS.has(id): continue
		return false
	for key in ["active","essence","variant"]:
		if not p[key] is String: return false
	if not p.essences is Array or (p.essence != "" and p.essence not in p.essences): return false
	if p.essences.size() > Content.ESSENCES.size() or p.rank != (2 if p.wins >= 1 else 1): return false
	for id in p.essences:
		if not Content.ESSENCES.has(id): return false
	for id in p.inventory:
		if not id is String or not Protocol.integer(p.inventory[id]): return false
		if id not in ["bristleback_common","bristleback_part","bristleback_rare","moss_golem_common","moss_golem_part","moss_golem_rare","bogfrog_common","bogfrog_part","bogfrog_rare","gloomling_common","gloomling_part","gloomling_rare","emberwing_common","emberwing_part","emberwing_rare","sporeling_common","sporeling_part","sporeling_rare","herb","ore"] and not Content.CARDS.has(id): return false
	for id in p.last_rewards:
		if not id is String or not Protocol.integer(p.last_rewards[id]) or (not Content.ESSENCES.has(id) and not p.inventory.has(id)): return false
	var recipes := Content.recipes()
	for id in p.items:
		if not id is String or not id.begins_with(p.owner+":"): return false
		var item: Variant = p.items[id]
		if not item is Dictionary or not Protocol.keys_exact(item,["owner","recipe","card"]) or item.owner != p.owner or not recipes.has(item.recipe): return false
		if not item.card is String or (item.card != "" and (not Content.CARDS.has(item.card) or recipes[item.recipe].slot not in Content.CARDS[item.card].slots)): return false
	for slot in p.equipped:
		var id: Variant = p.equipped[slot]
		if not p.items.has(id) or recipes[p.items[id].recipe].slot != slot: return false
	for weapon in p.mastery:
		if Registry.weapon(weapon).is_empty() or not Protocol.integer(p.mastery[weapon]): return false
	for id in p.book:
		var entry: Variant = p.book[id]
		if id not in Content.SPECIES or not entry is Dictionary or not Protocol.keys_exact(entry,["hunts","wins","parts","best_ticks","pity"]) : return false
		for value in entry.values():
			if not Protocol.integer(value): return false
	for id in p.hunts:
		if not id is String or id.is_empty(): return false
		var h: Variant = p.hunts[id]
		if not h is Dictionary or not Protocol.keys_exact(h,["monster","species","weapon","tier","trial","salt","parts","nodes","result","carved"]) or not h.salt is String or h.salt.length() > 64 or h.species not in Content.SPECIES or Registry.weapon(h.weapon).is_empty() or not h.tier is String or Registry.monster(h.species,h.tier).is_empty() or not h.parts is Dictionary or not h.nodes is Dictionary or not h.carved is bool or h.result not in ["","won","failed"]: return false
		if not h.monster is String or h.monster.is_empty(): return false
		for part in h.parts:
			if not h.parts[part] is bool or not Registry.monster(h.species).parts.any(func(definition): return String(definition.id) == part): return false
		for node in h.nodes:
			if h.tier=="field":
				if not String(node).is_valid_int() or Field.spawn(int(node)).is_empty() or not Protocol.integer(h.nodes[node],1):return false
			elif h.tier=="dungeon":
				if not String(node).is_valid_int() or not _dungeon_ordinary(int(node)) or not Protocol.integer(h.nodes[node],1) or int(h.nodes[node])!=1:return false
			elif node not in ["camp-herb","clearing-ore"] or not h.nodes[node] is bool: return false
		if h.tier=="field" and (not h.parts.is_empty() or h.trial!="" or h.species!="bristleback" or h.carved):return false
		if h.tier=="dungeon" and (h.trial!="" or h.species!=Dungeon.BOSS_SPECIES):return false
	if p.active != "" and (not p.hunts.has(p.active) or p.hunts[p.active].result != ""): return false
	for id in p.ledger:
		var entry: Variant = p.ledger[id]
		if not entry is Dictionary or not Protocol.keys_exact(entry,["binding","receipt"]) or not entry.binding is String or not entry.receipt is Dictionary: return false
	return true

static func migrate(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not Protocol.integer(raw.get("schema"),1): return fail("corrupt_save")
	if raw.schema > SCHEMA: return fail("newer_schema")
	var p: Dictionary = raw.duplicate(true)
	if p.schema == 1:
		# v1 is this same primitive profile before skill-variant selection (and before quests).
		if p.has("variant"): return fail("migration_error")
		p.erase("quests")
		p.variant = ""
		p.schema = 2
	if p.schema == 2:
		# v2 is this profile before daily quests.
		if p.has("quests"): return fail("migration_error")
		p.quests = fresh("").quests
		p.schema = 3
	if p.schema==3:
		if p.has("adventure"):return fail("migration_error")
		p.adventure={"xp":0,"jobs":{}}
		p.schema=4
	if p.schema==4:
		# v4 is this profile before monster cards: every item gains an empty socket.
		if not p.get("items") is Dictionary:return fail("migration_error")
		for id in p.items:
			if not p.items[id] is Dictionary:return fail("migration_error")
			if not p.items[id].has("card"):p.items[id]["card"]=""
		p.schema=5
	# progression-2: hunts record their tier; every save from before the Alpha tier hunted the standard monster.
	for id in p.hunts:
		if not (p.hunts[id] as Dictionary).has("tier"):
			p.hunts[id]["tier"] = ""
		if not (p.hunts[id] as Dictionary).has("trial"):
			p.hunts[id]["trial"] = ""
		if not (p.hunts[id] as Dictionary).has("salt"):
			p.hunts[id]["salt"] = ""
	if not valid(p): return fail("migration_error" if raw.schema < SCHEMA else "corrupt_save")
	return {"ok":true,"profile":p}

static func apply(profile: Dictionary, op: String, type: String, payload: Dictionary) -> Dictionary:
	if not valid(profile) or op.is_empty() or op.length() > 100: return fail("invalid_profile_or_operation")
	var binding := canonical({"owner":profile.owner,"type":type,"payload":payload})
	if profile.ledger.has(op):
		if profile.ledger[op].binding != binding: return fail("operation_conflict")
		return {"ok":true,"profile":profile.duplicate(true),"receipt":profile.ledger[op].receipt.duplicate(true),"retry":true}
	var p := profile.duplicate(true)
	var reward := {}
	var result := _mutate(p,op,type,payload,reward)
	if not result.ok: return result
	p.revision += 1
	var receipt := {"type":type,"operation":op,"revision":p.revision,"rewards":reward}
	p.ledger[op] = {"binding":binding,"receipt":receipt}
	return {"ok":true,"profile":p,"receipt":receipt,"retry":false}

## 0-99 from an operation id and its visit's salt. The salt is random per visit and never leaves the saving side
## (hunt records are not in the profile view), so knowing a hunt's name does not reveal which defeats drop. SHA-256, not String.hash(): that gives near-consecutive values for consecutive
## respawns ("...kill:1:1".."...kill:1:9"), so a spawn would drop cards in streaks.
static func card_roll(op: String) -> int:
	return op.sha256_text().left(8).hex_to_int() % 100

static func _grant(p: Dictionary, reward: Dictionary, id: String, count: int) -> void:
	p.inventory[id] = int(p.inventory.get(id,0)) + count
	reward[id] = int(reward.get(id,0)) + count

static func _mutate(p: Dictionary, op: String, type: String, d: Dictionary, reward: Dictionary) -> Dictionary:
	var fields: Array = {"begin":["hunt","monster","species","weapon","tier","trial","salt"],"part":["hunt","monster","part"],"gather":["hunt","node"],
		"finish":["hunt","result","ticks","roll","date"],"field_kill":["hunt","spawn","generation","species"],"specialize":["weapon","id"],"claim":["quest","date"],"carve":["hunt","monster"],"craft":["recipe","source"],"equip":["slot","item"],"essence":["id"],"variant":["id","weapon"],"socket":["item","card"]}.get(type,[])
	if type == "begin" and not d.has("tier"):
		# (payloads from before the Alpha tier had no tier field: a standard hunt)
		d = d.duplicate()
		d["tier"] = ""
	if type == "begin" and not d.has("trial"):
		# (payloads from before the trials had no trial field: no trial)
		d = d.duplicate()
		d["trial"] = ""
	if type == "begin" and not d.has("salt"):
		# (payloads from before card salts: the card roll uses the operation id alone)
		d = d.duplicate()
		d["salt"] = ""
	if type == "finish" and not d.has("date"):
		# (payloads from before the quests had no date field: no day is rolled)
		d = d.duplicate()
		d["date"] = ""
	if fields.is_empty() or not Protocol.keys_exact(d,fields): return fail("schema")
	for key in d:
		if key in ["ticks","roll","spawn","generation"]:
			if not Protocol.integer(d[key]): return fail("schema")
		elif not d[key] is String or d[key].length() > 100: return fail("schema")
	if type == "begin":
		if p.active != "" or p.hunts.has(d.hunt) or d.hunt.is_empty() or d.monster.is_empty() or d.species not in Content.SPECIES or Registry.weapon(d.weapon).is_empty(): return fail("invalid_hunt")
		if d.tier=="dungeon":
			# (the barrow is gated by adventurer level, not boss wins)
			if d.species!=Dungeon.BOSS_SPECIES or d.trial!="":return fail("invalid_dungeon")
			if Growth.level(int(p.adventure.xp))<Dungeon.MIN_LEVEL:return fail("level_gate")
		elif d.species == "moss_golem" and p.wins < 1: return fail("rank_gate")
		if d.tier!="dungeon" and p.wins < int(Content.RANK_GATES.get(d.species,0)): return fail("rank_gate")
		if Registry.monster(d.species, d.tier).is_empty(): return fail("unknown_tier")
		if p.wins < int(Registry.TIER_GATES.get(d.tier, 0)): return fail("rank_gate")
		if not d.trial.is_empty() and not Trials.MODIFIERS.has(d.trial): return fail("unknown_trial")
		if d.salt.length() > 64: return fail("schema")
		if d.tier=="field" and (d.species!="bristleback" or d.trial!=""):return fail("invalid_field")
		p.hunts[d.hunt] = {"monster":d.monster,"species":d.species,"weapon":d.weapon,"tier":d.tier,"trial":d.trial,"salt":d.salt,"parts":{},"nodes":{},"result":"","carved":false}
		p.active = d.hunt
		p.last_rewards = {}
	elif type=="field_kill":
		if not p.hunts.has(d.hunt) or p.active!=d.hunt:return fail("unknown_field")
		var h:Dictionary=p.hunts[d.hunt]
		var spawn:=Field.spawn(int(d.spawn)) if h.tier=="field" else (Dungeon.spawn(int(d.spawn)) if h.tier=="dungeon" and _dungeon_ordinary(int(d.spawn)) else {})
		if h.tier not in ["field","dungeon"] or h.result!="" or spawn.is_empty() or spawn.species!=d.species:return fail("invalid_field_kill")
		if h.tier=="dungeon" and int(d.generation)!=1:return fail("invalid_generation")
		if op!="%s:%s:kill:%d:%d" % [p.owner,d.hunt,int(d.spawn),int(d.generation)]:return fail("invalid_kill_identity")
		var key:=str(int(d.spawn))
		if int(d.generation)!=int(h.nodes.get(key,0))+1:return fail("invalid_generation")
		if Growth.level(int(p.adventure.xp))<int(spawn.get("min_level",0)):return fail("level_gate")
		var patrol_world:=Patrol.world_for_spawn(int(d.spawn)) if h.tier=="field" else &""
		var patrol_was_complete:=bool(Patrol.progress(patrol_world,h.nodes).complete)
		h.nodes[key]=int(d.generation)
		_grant(p,reward,d.species+"_common",1)
		var card:=Content.card_for(d.species)
		if card!="" and card_roll(op+String(p.hunts[d.hunt].salt))<Content.CARD_PERCENT:_grant(p,reward,card,1)
		var xp:=int(spawn.get("xp",20))
		var patrol:=Patrol.progress(patrol_world,h.nodes)
		if patrol.complete and not patrol_was_complete:
			xp+=int(patrol.xp)
			for material in patrol.rewards:_grant(p,reward,material,int(patrol.rewards[material]))
		p.adventure.xp=mini(Growth.MAX_XP,int(p.adventure.xp)+xp)
		p.last_rewards=reward.duplicate()
	elif type in ["part","gather","finish","carve"]:
		if not p.hunts.has(d.hunt): return fail("unknown_hunt")
		var h: Dictionary = p.hunts[d.hunt]
		var species: String = h.species
		if h.tier=="field":
			if type!="finish" or h.result!="" or p.active!=d.hunt or d.result!="failed" or d.ticks<1 or d.roll>9:return fail("field_scope_only")
			h.result="failed"
			p.active=""
			return {"ok":true}
		if type != "carve" and (p.active != d.hunt or h.result != ""): return fail("hunt_closed")
		if h.tier=="dungeon" and type=="gather":return fail("node_unavailable") # (dungeon nodes record spawn defeats)
		if type in ["part","carve"] and h.monster != d.monster: return fail("monster_mismatch")
		if type == "part":
			if h.parts.has(d.part): return fail("part_already_claimed")
			if not Registry.monster(species).parts.any(func(part): return String(part.id) == d.part and part.break_damage > 0): return fail("unknown_part")
			h.parts[d.part] = true
			_grant(p,reward,species+"_part",1)
		elif type == "gather":
			if d.node not in ["camp-herb","clearing-ore"] or h.nodes.has(d.node): return fail("node_unavailable")
			h.nodes[d.node] = true
			_grant(p,reward,"herb" if d.node == "camp-herb" else "ore",1)
		elif type == "carve":
			if h.result != "won" or h.carved: return fail("carve_unavailable")
			h.carved = true
			_grant(p,reward,species+"_common",1)
		else:
			if d.result not in ["won","failed"] or d.ticks < 1 or d.roll > 9: return fail("invalid_result")
			h.result = d.result
			p.active = ""
			var b: Dictionary = p.book.get(species,{"hunts":0,"wins":0,"parts":0,"best_ticks":0,"pity":0})
			b.hunts += 1
			b.parts += h.parts.size()
			if d.result == "won":
				b.wins += 1
				b.best_ticks = d.ticks if b.best_ticks == 0 else mini(b.best_ticks,d.ticks)
				_grant(p,reward,species+"_common",3)
				_grant(p,reward,species+"_part",1)
				b.pity += 1
				if d.roll == 0 or b.pity >= 5:
					_grant(p,reward,species+"_rare",1)
					b.pity = 0
				if h.get("tier","") == "alpha":
					# (an Alpha hunt is longer and harder: it pays double commons and a guaranteed rare)
					_grant(p,reward,species+"_common",3)
					_grant(p,reward,species+"_rare",1)
				if h.get("tier","") == "dungeon":
					# (clearing the barrow: a guaranteed rare and the dungeon experience bonus)
					_grant(p,reward,species+"_rare",1)
					p.adventure.xp=mini(Growth.MAX_XP,int(p.adventure.xp)+Dungeon.CLEAR_XP)
				if h.get("tier","") == "elder":
					# (an Elder hunt is the long grind: triple commons and two rares)
					_grant(p,reward,species+"_common",6)
					_grant(p,reward,species+"_rare",2)
				if h.get("trial","") != "":
					# (a Trial hunt is fiercer than written: it pays its bonus on a win)
					var t: Dictionary = Trials.MODIFIERS[h.trial]
					if t.loot.has("commons"): _grant(p,reward,species+"_common",int(t.loot.commons))
					if t.loot.has("rares"): _grant(p,reward,species+"_rare",int(t.loot.rares))
					if t.loot.has("parts"): _grant(p,reward,species+"_part",int(t.loot.parts))
				var card:=Content.card_for(species)
				if card!="" and card_roll(op+String(h.salt))<Content.BOSS_CARD_PERCENT:_grant(p,reward,card,1)
				for essence in Content.ESSENCES:
					if Content.ESSENCES[essence].species == species and essence not in p.essences:
						p.essences.append(essence)
						reward[essence] = 1
				p.wins += 1
				p.adventure.xp=mini(Growth.MAX_XP,int(p.adventure.xp)+40)
				p.rank = 2 if p.wins >= 1 else 1
				p.mastery[h.weapon] = int(p.mastery.get(h.weapon,0)) + 1
			# (daily quests: the finish rolls the day when the client dates it, then counts)
			if not d.date.is_empty():
				var q: Dictionary = p.quests
				if q.date != d.date:
					p.quests = fresh("").quests
					p.quests.date = d.date
					q = p.quests
				if d.result == "won":
					q.wins = int(q.wins) + 1
					q.wins_species = species
					if h.get("trial","") != "":
						q.trial = int(q.trial) + 1
						q.trial_species = species
				q.parts = int(q.parts) + h.parts.size()
				if h.parts.size() > 0:
					q.parts_species = species
			p.book[species] = b
		for id in reward:
			p.last_rewards[id] = int(p.last_rewards.get(id,0)) + int(reward[id])
	elif type == "claim":
		# (a daily quest's reward: paid once per day, in materials of the species that earned it)
		if not Quests.QUESTS.has(d.quest): return fail("unknown_quest")
		if p.quests.date != d.date: return fail("stale_day")
		if d.quest in p.quests.claimed: return fail("already_claimed")
		if int(p.quests[d.quest]) < int(Quests.QUESTS[d.quest].goal): return fail("not_complete")
		var species: String = p.quests[Quests.COUNTERS[d.quest]]
		if species.is_empty(): return fail("no_species")
		var q: Dictionary = Quests.QUESTS[d.quest]
		if q.has("commons"): _grant(p,reward,species+"_common",int(q.commons))
		if q.has("parts"): _grant(p,reward,species+"_part",int(q.parts))
		if q.has("rares"): _grant(p,reward,species+"_rare",int(q.rares))
		p.quests.claimed.append(d.quest)
		for id in reward:
			p.last_rewards[id] = int(p.last_rewards.get(id,0)) + int(reward[id])
	else:
		if p.active != "": return fail("preparation_only")
		var recipes := Content.recipes()
		if type == "craft":
			if not recipes.has(d.recipe): return fail("unknown_recipe")
			var recipe: Dictionary = recipes[d.recipe]
			if recipe.upgrade_from != "" and (not p.items.has(d.source) or p.items[d.source].recipe != recipe.upgrade_from): return fail("upgrade_ownership")
			if recipe.upgrade_from == "" and d.source != "": return fail("unexpected_source")
			for id in recipe.cost:
				if p.inventory.get(id,0) < recipe.cost[id]: return fail("materials")
			for id in recipe.cost: p.inventory[id] -= recipe.cost[id]
			var item_id: String = p.owner+":"+op
			p.items[item_id] = {"owner":p.owner,"recipe":d.recipe,"card":String(p.items[d.source].card) if d.source != "" else ""}
			if d.source != "":
				for slot in p.equipped:
					if p.equipped[slot] == d.source: p.equipped[slot] = item_id
				p.items.erase(d.source)
		elif type == "equip":
			if d.slot not in ["weapon","helm","body","boots"]: return fail("slot")
			if d.item == "": p.equipped.erase(d.slot)
			elif not p.items.has(d.item) or recipes[p.items[d.item].recipe].slot != d.slot: return fail("ownership_or_slot")
			else: p.equipped[d.slot] = d.item
		elif type == "socket":
			if not p.items.has(d.item): return fail("ownership")
			if not Content.CARDS.has(d.card) or int(p.inventory.get(d.card,0)) < 1: return fail("card_missing")
			if p.items[d.item].card != "": return fail("socket_full")
			if recipes[p.items[d.item].recipe].slot not in Content.CARDS[d.card].slots: return fail("card_slot")
			p.inventory[d.card] -= 1 # (never erased: last_rewards may still name it)
			p.items[d.item].card = d.card
		elif type == "essence":
			if d.id != "" and d.id not in p.essences: return fail("essence_locked")
			p.essence = d.id
		elif type == "variant":
			if Registry.weapon(d.weapon).is_empty() or (d.id != "" and (d.id != "focused" or p.mastery.get(d.weapon,0) < 3)): return fail("mastery_gate")
			p.variant = d.id
		elif type=="specialize":
			if Growth.level(int(p.adventure.xp))<2 or Growth.job(d.weapon,d.id).is_empty():return fail("specialization_locked")
			p.adventure.jobs[d.weapon]=d.id
	return {"ok":true}

static func resolve(p: Dictionary, weapon: String) -> Dictionary:
	var kit := Registry.weapon(weapon)
	if kit.is_empty(): return {}
	var bonus := 0.0
	var card_dodge := 0.0
	var card_speed := 0.0
	var card_ultimate := 0.0
	var recipes := Content.recipes()
	for id in p.equipped.values():
		var recipe: Dictionary = recipes[p.items[id].recipe]
		if recipe.slot != "weapon" or recipe.weapon == weapon:
			kit.hunter_hp += recipe.hp
			bonus += float(recipe.damage)
			var card: Dictionary = Content.CARDS.get(p.items[id].card, {})
			kit.hunter_hp += int(card.get("hp", 0))
			bonus += float(card.get("damage", 0.0))
			card_dodge += float(card.get("dodge", 0.0))
			card_speed += float(card.get("speed", 0.0))
			card_ultimate += float(card.get("ultimate", 0.0))
	for move in kit.chain + [kit.cleave,kit.shield_charge,kit.ultimate]: move.damage *= 1.0+bonus
	kit["gear"] = preload("res://simulation/gear_identity.gd").from_profile(p,weapon,recipes)
	kit["essence"] = p.essence
	kit["speed_scale"] = 0.92 if p.essence == "mossguard" else 1.0
	if p.essence == "rampage":
		kit.dodge.recharge += 0.4
		kit.shield_charge.stagger += 18.0
	if p.essence == "bounce":
		kit.dodge.recharge = maxf(0.6, float(kit.dodge.recharge) - 0.2)
	if p.essence == "spite":
		kit.ultimate.per_perfect = float(kit.ultimate.per_perfect) * 1.5
	if p.essence == "kindle":
		kit.ultimate.per_damage = float(kit.ultimate.per_damage) * 1.25
	if p.essence == "rot":
		kit.cleave.cooldown = float(kit.cleave.cooldown) * 0.8
	kit.speed_scale = float(kit.speed_scale) * (1.0 + card_speed)
	kit.ultimate.per_damage = float(kit.ultimate.per_damage) * (1.0 + card_ultimate)
	if card_dodge > 0.0:
		kit.dodge.recharge = maxf(minf(0.6, float(kit.dodge.recharge)), float(kit.dodge.recharge) - card_dodge)
	# Mastery sidegrade: longer skill commitment for more stagger; no raw stat levels.
	if p.variant == "focused" and p.mastery.get(weapon,0) >= 3:
		kit.cleave.stagger *= 1.5
		kit.cleave.recovery += 0.2
	Growth.apply(kit,p.adventure,weapon)
	return kit

static func _dungeon_ordinary(spawn:int) -> bool:
	return spawn!=Dungeon.BOSS_SPAWN and not Dungeon.spawn(spawn).is_empty()
