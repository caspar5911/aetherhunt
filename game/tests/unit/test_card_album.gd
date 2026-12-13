extends "res://tests/test_case.gd"
## The card album: every card, found or not, with what it does and where it drops.
const Plan := preload("res://client/ui/upgrade_plan.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")

func test_the_album_lists_every_card_in_a_fixed_order() -> void:
	var album:=Plan.card_album(Rules.fresh("a"))
	check_eq(album.map(func(e):return e.id),Content.CARDS.keys(),"every card, in content order")
	check(album.all(func(e):return not e.found and e.owned==0 and e.socketed==0),"a new hunter has found none")
	check(album.all(func(e):return String(e.where)!=""),"each says where it drops")

func test_found_cards_count_owned_and_socketed_copies() -> void:
	var p:=Rules.fresh("b")
	p.inventory={"bogfrog_common":10,"bogfrog_part":5,"bogfrog_card":2,"sporeling_card":0}
	p=Rules.apply(p,"h","craft",{recipe="bogfrog_helm",source=""}).profile
	p=Rules.apply(p,"s","socket",{item="b:h",card="bogfrog_card"}).profile
	var by:={}
	for e in Plan.card_album(p):by[e.id]=e
	check(by.bogfrog_card.found and by.bogfrog_card.owned==1 and by.bogfrog_card.socketed==1,"one in the bag, one in a helm")
	check(by.sporeling_card.found and by.sporeling_card.owned==0,"a card once found stays in the album after use")
	check(not by.gloomling_card.found,"an unfound card is not shown as found")
	check(String(by.gloomling_card.where).contains("Gloomling"),"an unfound card names its monster")
