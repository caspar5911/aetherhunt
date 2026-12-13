extends "res://tests/test_case.gd"
const Rows := preload("res://client/ui/reward_rows.gd")
func test_reward_types_counts_and_source_are_preserved() -> void:
 var source := {"bristleback_common":3,"bristleback_rare":1,&"rampage":1,"bool":true,"float":2.5,"negative":-2,"zero":0,7:4}
 var before := source.duplicate(true)
 var rows := Rows.reward_rows(source)
 check_eq(rows.size(),3,"only positive integer known/string IDs form rows")
 check_eq(source,before,"formatting never mutates saved rewards")
 check_eq(rows,[{id="rampage",count=1,kind="essence"},{id="bristleback_rare",count=1,kind="rare"},{id="bristleback_common",count=3,kind="common"}],"essences/rare/materials are identified and counted")
func test_order_is_independent_of_dictionary_insertion() -> void:
 var a := {"z_part":2,"a_common":1,"a_part":4,"rot":1,"a_rare":1}
 var b := {}
 var keys := a.keys();keys.reverse()
 for key in keys:b[key]=a[key]
 check_eq(Rows.reward_rows(a),Rows.reward_rows(b),"insertion order cannot reshuffle loot cards")
 check_eq(Rows.reward_rows(a).map(func(row):return row.id),["rot","a_rare","a_part","z_part","a_common"],"kind and lexical ordering")
func test_empty_and_invalid_rewards() -> void:
 check_eq(Rows.reward_rows({}),[],"no phantom loot")
 check_eq(Rows.reward_rows({"wrong":"5","nothing":null,"fraction":1.0}),[],"malformed entries do not invent amounts")
func test_a_monster_card_leads_the_rewards() -> void:
 var rows := Rows.reward_rows({"gloomling_common":3,"gloomling_rare":1,"gloomling_card":1,"rot":1})
 check_eq(rows.map(func(row):return row.kind),["card","essence","rare","common"],"a card is listed first, before an essence")
