extends RefCounted
## Stable authority-owned hunt/event IDs. Failed IO retains an ordered queue for exact retry.
const Rules := preload("res://simulation/progression_rules.gd")
var store: RefCounted
var profile := {}
var hunt := ""
var monster := ""
var training := false
var pending: Array = []
var error := ""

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

func begin(id: String, species: String, weapon: String, is_training: bool = false) -> bool:
	hunt = id
	monster = id+":monster-1"
	training = is_training
	enqueue("begin","begin",{"hunt":hunt,"monster":monster,"species":species,"weapon":weapon})
	return error.is_empty()

func observe(e: Dictionary, tick: int) -> void:
	if e.type == &"part_broken" and e.get("first_break",false):
		enqueue("part:"+String(e.part),"part",{"hunt":hunt,"monster":monster,"part":String(e.part)})
	elif e.type == &"hunt_over":
		enqueue("finish","finish",{"hunt":hunt,"result":String(e.result),"ticks":maxi(1,tick),"roll":posmod(hunt.hash(),10)})

func carve() -> void:
	enqueue("carve","carve",{"hunt":hunt,"monster":monster})

func abandon(tick: int) -> void:
	if profile.active == hunt:
		enqueue("finish","finish",{"hunt":hunt,"result":"failed","ticks":maxi(1,tick),"roll":posmod(hunt.hash(),10)})
