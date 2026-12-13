extends "res://tests/test_case.gd"
## Online preparation messages: only preparation actions, safe op ids, exact keys.
const Prep := preload("res://network/prepare_rules.gd")
const Protocol := preload("res://network/protocol.gd")

func msg(op:Variant="craft-1",action:Variant="craft",payload:Variant={recipe="bogfrog_helm",source=""}) -> Dictionary:
	return {type="prepare",op=op,action=action,payload=payload}

func test_only_preparation_actions_are_accepted() -> void:
	for action in ["craft","equip","socket","essence","variant","specialize"]:
		check(Prep.valid_prepare(msg("a",action,{})),action+" is a preparation action")
	for action in ["claim","finish","field_kill","begin","part","carve","gather",""]:
		check(not Prep.valid_prepare(msg("a",action,{})),action+" is refused")

func test_op_ids_are_short_and_colon_free() -> void:
	check(Prep.valid_op("abc_DEF-123"),"letters, digits, _ and -")
	check(Prep.valid_op("x".repeat(40)),"40 characters")
	for bad in ["","x".repeat(41),"a:b","owner:hunt:kill:1:1","a b","é",12,null]:
		check(not Prep.valid_op(bad),"refused op %s" % str(bad))
	check_eq(Prep.operation("alice","s1"),"alice:prepare:s1","saved under the owner's prepare prefix")

func test_long_owners_cannot_overflow_operation_ids() -> void:
	check(Prep.owner_fits("alice"),"a normal owner fits")
	check(not Prep.owner_fits("o".repeat(60)),"an owner whose prepare ids could pass 100 characters is refused")
	check(not Prep.owner_fits(""),"an empty owner is refused")

func test_messages_have_exact_keys() -> void:
	var extra:=msg();extra["revision"]=3
	check(not Prep.valid_prepare(extra),"no extra keys (e.g. a client revision)")
	check(not Prep.valid_prepare(msg("a","craft","x")),"payload must be an object")
	check(Prep.valid_join({type="join",version=Protocol.VERSION,content=Protocol.CONTENT_VERSION,ticket="t"}),"a join")
	check(not Prep.valid_join({type="join",version=Protocol.VERSION,content=Protocol.CONTENT_VERSION,ticket="t",weapon_id="x"}),"no hunt fields on a prepare join")
	check(not Prep.valid_join({type="join",version="0",content=Protocol.CONTENT_VERSION,ticket="t"}),"old protocol refused")
