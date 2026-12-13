extends "res://tests/test_case.gd"
## A preparation save from another process can land between a hunt authority's profile load and its begin save. The
## service then refuses the begin (stale revision). The owner must still get into the hunt on a later attempt, never be
## stuck behind a retired adapter for the authority's lifetime.
const Session:=preload("res://network/authority_session.gd")
const Rules:=preload("res://simulation/progression_rules.gd")

class RacingStore extends RefCounted:
	var saved:={}
	var race:=true
	func is_asynchronous()->bool:return true
	func load_owner(owner:String)->Dictionary:
		if not saved.has(owner):saved[owner]=Rules.fresh(owner)
		return {ok=true,profile=saved[owner].duplicate(true)}
	func transact(p:Dictionary,op:String,type:String,payload:Dictionary)->Dictionary:
		if race and type=="begin":
			# (another process saves first: the owner equips nothing, which still bumps the revision)
			race=false
			saved[p.owner]=Rules.apply(saved[p.owner],p.owner+":prepare:x","equip",{slot="helm",item=""}).profile
		var result:=Rules.apply(p,op,type,payload)
		if not result.ok:return result
		if int(saved[p.owner].revision)!=int(p.revision):return Rules.fail("trusted_request_rejected")
		saved[p.owner]=result.profile
		return result

func test_a_begin_refused_for_a_stale_revision_does_not_lock_the_owner_out()->void:
	var store:=RacingStore.new()
	var session:=Session.new({mode="field",party_size=1,progression_store=store,hunt_id="race-hunt"})
	var first:Dictionary=session.join("racer")
	check(not first.ok and first.reason=="progression_busy","the refused begin asks the client to retry: "+str(first))
	var second:Dictionary=session.join("racer")
	check(second.ok,"the retry joins with a fresh profile: "+str(second))
	check(store.saved.racer.active=="race-hunt" and store.saved.racer.ledger.has("racer:prepare:x"),"the other save is kept and the visit begun")
