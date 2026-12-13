extends RefCounted
## Stable authority-owned hunt/event IDs. Failed IO retains an ordered queue for exact retry.
const Rules := preload("res://simulation/progression_rules.gd")
const Registry := preload("res://content/content_registry.gd")
const Content := preload("res://content/progression_content.gd")
const OP_LIMIT := 100 # (the ledger's operation and field length limit, progression_rules.gd)
const FIXED_SUFFIXES := ["begin", "finish", "carve"]
var store: RefCounted
var profile := {}
var hunt := ""
var monster := ""
var training := false
var pending: Array = []
var error := ""
var terminal := {}

func _init(storage: RefCounted, p: Dictionary) -> void:
	store = storage
	profile = p.duplicate(true)

func enqueue(suffix: String, type: String, payload: Dictionary) -> void:
	if training: return
	pending.append({"op":profile.owner+":"+hunt+":"+suffix,"type":type,"payload":payload})
	retry()

func retry() -> bool:
	while not pending.is_empty():
		var action: Dictionary = pending[0]
		var r: Dictionary = store.transact(profile,action.op,action.type,action.payload)
		if not r.ok:
			error = r.reason
			return false
		profile = r.profile
		pending.pop_front()
	error = ""
	return true

## The longest operation suffix any hunt can create: the fixed ones and a first break of every part of every species.
## (New operation kinds, such as gathering in the open map, must be added here.)
static func longest_suffix() -> String:
	var longest := ""
	var all: Array = FIXED_SUFFIXES.duplicate()
	for species in Content.SPECIES:
		for part in Registry.monster(species).get("parts", []):
			all.append("part:" + String(part.id))
	for s in all:
		if String(s).length() > longest.length():
			longest = s
	if "kill:6:2147483647".length()>longest.length():longest="kill:6:2147483647"
	return longest


## Can this hunt save every operation it may create? Checked before the hunt begins, so an admitted hunt can always
## save its finish (otherwise it would begin, fail to finish and stay open).
static func scope_fits(owner: String, hunt_id: String) -> bool:
	if owner.is_empty() or hunt_id.is_empty():
		return false
	return (owner + ":" + hunt_id + ":" + longest_suffix()).length() <= OP_LIMIT \
		and (hunt_id + ":monster-1").length() <= OP_LIMIT


## A new visit's begin payload, with a fresh random card salt (see Rules.card_roll).
static func begin_payload(id: String, species: String, weapon: String, tier: String, trial: String) -> Dictionary:
	return {"hunt":id,"monster":id+":monster-1","species":species,"weapon":weapon,"tier":tier,"trial":trial,"salt":Crypto.new().generate_random_bytes(12).hex_encode()}

func begin(id: String, species: String, weapon: String, is_training: bool = false, tier: String = "", trial: String = "") -> bool:
	if not is_training and not scope_fits(String(profile.owner), id):
		error = "invalid_scope"
		return false
	hunt = id
	monster = id+":monster-1"
	training = is_training
	terminal = {}
	enqueue("begin","begin",begin_payload(hunt,species,weapon,tier,trial))
	return error.is_empty()

func observe(e: Dictionary, tick: int) -> void:
	if e.type==&"field_kill":
		enqueue("kill:%d:%d" % [int(e.spawn),int(e.generation)],"field_kill",{hunt=hunt,spawn=int(e.spawn),generation=int(e.generation),species=String(e.species)})
	elif e.type == &"part_broken" and e.get("first_break",false) and profile.hunts.get(hunt,{}).get("tier","")!="field":
		enqueue("part:"+String(e.part),"part",{"hunt":hunt,"monster":monster,"part":String(e.part)})
	elif e.type == &"hunt_over":
		finish(String(e.result),tick)

func finish(result: String, tick: int) -> void:
	# A terminal event has one immutable payload, including after a lost/failed acknowledgment.
	if not terminal.is_empty():
		retry()
		return
	terminal = {"hunt":hunt,"result":result,"ticks":maxi(1,tick),"roll":posmod(hunt.hash(),10),"date":Time.get_date_string_from_system()}
	enqueue("finish","finish",terminal.duplicate(true))

func carve() -> void:
	enqueue("carve","carve",{"hunt":hunt,"monster":monster})

## Claims a daily quest's reward (content/quests.gd); the launcher shows the button.
func claim_quest(id: String) -> void:
	var day: String = Time.get_date_string_from_system()
	enqueue("quest:" + day + ":" + id,"claim",{"quest":id,"date":day})

func abandon(tick: int) -> void:
	# A pending victory must commit before deciding whether the hunt is still active.
	if not retry(): return
	if profile.active == hunt:
		finish("failed",tick)
