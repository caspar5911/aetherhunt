extends PanelContainer
## Online Forge (docs/superpowers/specs/2026-12-13-online-preparation-design.md): spend online rewards between hunts.
## Paste a preparation invitation; the screen shows the trusted view it is sent (level, materials, gear, card sockets,
## the album) and every button only names an action for the preparation server to check and save.
const Invite := preload("res://client/party/party_invite.gd")
const Plan := preload("res://client/ui/upgrade_plan.gd")
const Content := preload("res://content/progression_content.gd")
const Growth := preload("res://content/adventure_growth.gd")
const ThemeKit := preload("res://client/ui/theme_kit.gd")
const Client := preload("res://network/prepare_client.gd")
signal closed
var client: RefCounted = Client.new()
var weapon_id := "sword_and_shield"
var invite_input: LineEdit
var status: Label
var summary: Label
var actions: VBoxContainer
var _equip_after_craft := false

func _ready() -> void:
	name = "OnlineForge"
	theme = ThemeKit.make()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for edge in ["left","top","right","bottom"]: margin.add_theme_constant_override("margin_" + edge, 20)
	add_child(margin)
	var scroll := ScrollContainer.new();scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;margin.add_child(scroll)
	var column := VBoxContainer.new();column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10);scroll.add_child(column)
	_label(column, "ONLINE HUNTER", 30)
	_label(column, "Your online hunter is a separate character from your solo adventure. Spend its online rewards between hunts: paste a fresh preparation invitation.", 17)
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 12);column.add_child(row)
	invite_input = LineEdit.new();invite_input.name = "PrepareInviteInput";invite_input.secret = true;invite_input.max_length = 2048
	invite_input.placeholder_text = "Preparation invitation";invite_input.custom_minimum_size.y = 52
	invite_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL;row.add_child(invite_input)
	_button(row, "Connect", "PrepareConnect", connect_invite)
	_button(row, "Back", "PrepareBack", func() -> void: client.close();closed.emit();queue_free())
	status = _label(column, "Not connected.", 16)
	status.add_theme_color_override("font_color", ThemeKit.GOLD)
	summary = _label(column, "", 18)
	actions = VBoxContainer.new();actions.name = "PrepareActions";actions.add_theme_constant_override("separation", 8);column.add_child(actions)
	client.replied.connect(_replied)

func connect_invite() -> void:
	var invite := Invite.parse(invite_input.text.strip_edges())
	invite_input.text = "" # (the single-use ticket is kept only by the connecting client)
	if not invite.ok or client.open(String(invite.endpoint), String(invite.ticket)) != OK:
		status.text = "That invitation is not valid for online preparation."
		return
	status.text = "Connecting..."

func _process(_delta: float) -> void:
	client.poll()
	if client.last_error in ["connection_lost", "connection_failed"] and not client.view.is_empty():
		status.text = "Connection closed. Paste a fresh invitation to continue."

func _replied(message: Dictionary) -> void:
	if message.get("ok") != true:
		var reasons := {invalid_ticket = "That invitation expired or was already used.", interrupted_hunt_requires_recovery = "Your online hunter is still in a hunt. Finish or leave it first.",
			card_slot = "That card does not fit there.", socket_full = "That item already holds a card.", card_missing = "You do not own that card.",
			progression_busy = "The save service is busy. Try again.", schema = "That action is not allowed here."}
		status.text = reasons.get(String(message.get("reason", "")), "Refused: " + String(message.get("reason", "")))
		return
	status.text = "Saved."
	if _equip_after_craft:
		_equip_after_craft = false
		for e in Plan.best_equips(client.view, weapon_id): client.prepare(Client.new_op(), "equip", e)
	refresh()

## Rebuilds the view: level, upgrades, card sockets and the album, all from the trusted view.
func refresh() -> void:
	for c in actions.get_children(): actions.remove_child(c);c.queue_free()
	var v: Dictionary = client.view
	if v.is_empty(): summary.text = "";return
	summary.text = "Level %d · %d EXP · %d wins\nMaterials: %s" % [Growth.level(int(v.adventure.xp)), int(v.adventure.xp), int(v.wins),
		", ".join(v.inventory.keys().filter(func(id): return int(v.inventory[id]) > 0).map(func(id): return "%s ×%d" % [Plan.material_name(id), int(v.inventory[id])])) if not v.inventory.is_empty() else "none"]
	for track in ["weapon", "armor"]:
		var step: Dictionary = Plan.next_weapon(v, weapon_id) if track == "weapon" else Plan.next_armor(v)
		if step.is_empty(): continue
		var go := _button(actions, "Upgrade %s: %s (%s)" % [track, step.gain, Plan.cost_text(v, step.cost)], "PrepareUpgrade_" + track, func() -> void:
			_equip_after_craft = true
			client.prepare(Client.new_op(), "craft", {recipe = step.recipe, source = step.source}))
		go.disabled = not Plan.can_pay(v, step.cost)
	for entry in Plan.card_slots(v):
		var held: String = entry.card
		_label(actions, "%s: %s" % [String(entry.slot).capitalize(), Content.CARDS[held].name if held != "" else "empty socket"], 16)
		for card in entry.fits:
			_button(actions, "Socket " + String(Content.CARDS[card].name), "PrepareSocket_%s_%s" % [entry.slot, card],
				func() -> void: client.prepare(Client.new_op(), "socket", {item = entry.item, card = card}))
	var found := Plan.card_album(v).filter(func(e): return e.found).size()
	_label(actions, "Card album: %d of %d found" % [found, Content.CARDS.size()], 16)

func _label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new();l.text = text;l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size);parent.add_child(l);return l

func _button(parent: Node, text: String, id: String, action: Callable) -> Button:
	var b := Button.new();b.text = text;b.name = id;b.custom_minimum_size = Vector2(160, 52);b.pressed.connect(action)
	parent.add_child(b);return b
