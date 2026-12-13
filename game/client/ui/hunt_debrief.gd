extends Control
## Read-only presentation of committed hunt data. Transactions stay in the existing progression adapter.
signal replay_requested
signal upgrades_requested
signal next_requested
const ThemeKit := preload("res://client/ui/theme_kit.gd")
const Rows := preload("res://client/ui/reward_rows.gd")
const Names := preload("res://client/ui/upgrade_plan.gd")
const COLOURS := {"card":Color("f2d16b"),"essence":Color("c6a1f2"),"rare":Color("8bbdf5"),"part":Color("e9bb7c"),"common":Color("8fd1bc")}
var replay_button: Button
var upgrades_button: Button
var next_button: Button # (roaming forest: go after the nearest roaming monster)
var reward_grid: GridContainer
var save_label: Label
var title_label: Label
var subtitle_label: Label
var stats_label: Label
var next_label: Label
var empty_label: Label
var panel: PanelContainer
var portrait: TextureRect
var reward_scroll: ScrollContainer
var report := {}
var _last := ""
var _reward_key := ""
var _focus_pending := false
var _layout_pending := false

func _ready() -> void:
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 mouse_filter=MOUSE_FILTER_STOP
 theme=ThemeKit.make()
 z_index=80
 var veil := ColorRect.new()
 veil.color=Color(.012,.026,.035,.88)
 veil.mouse_filter=MOUSE_FILTER_IGNORE
 veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 add_child(veil)
 panel=PanelContainer.new()
 panel.add_theme_stylebox_override("panel",ThemeKit.box(Color("102a36"),20,Color("8e825d"),2,24))
 add_child(panel)
 panel.minimum_size_changed.connect(_queue_layout)
 var page := VBoxContainer.new()
 page.add_theme_constant_override("separation",14)
 panel.add_child(page)
 var header := HBoxContainer.new()
 header.add_theme_constant_override("separation",22)
 page.add_child(header)
 portrait=TextureRect.new()
 portrait.custom_minimum_size=Vector2(136,116)
 portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 portrait.mouse_filter=MOUSE_FILTER_IGNORE
 header.add_child(portrait)
 var heading := VBoxContainer.new()
 heading.size_flags_horizontal=SIZE_EXPAND_FILL
 heading.size_flags_vertical=SIZE_SHRINK_CENTER
 heading.add_theme_constant_override("separation",6)
 header.add_child(heading)
 _label(heading,"AETHERHUNT  /  FIELD REPORT",15,ThemeKit.GOLD)
 title_label=_label(heading,"Hunt complete",40,ThemeKit.TEXT)
 subtitle_label=_label(heading,"",19,ThemeKit.MUTED)
 stats_label=_label(page,"",19,ThemeKit.TEXT)
 var line := HSeparator.new();page.add_child(line)
 _label(page,"HUNT REWARDS",16,ThemeKit.GOLD)
 reward_scroll=ScrollContainer.new()
 reward_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 reward_scroll.size_flags_vertical=SIZE_EXPAND_FILL
 reward_scroll.custom_minimum_size.y=110
 page.add_child(reward_scroll)
 var rewards := VBoxContainer.new()
 rewards.size_flags_horizontal=SIZE_EXPAND_FILL
 reward_scroll.add_child(rewards)
 empty_label=_label(rewards,"",20,ThemeKit.MUTED)
 reward_grid=GridContainer.new()
 reward_grid.columns=3
 reward_grid.add_theme_constant_override("h_separation",10)
 reward_grid.add_theme_constant_override("v_separation",10)
 rewards.add_child(reward_grid)
 save_label=_label(page,"",17,ThemeKit.MUTED)
 next_label=_label(page,"",18,ThemeKit.TEXT)
 var actions := HBoxContainer.new()
 actions.add_theme_constant_override("separation",14)
 page.add_child(actions)
 upgrades_button=_button(actions,"Upgrade gear",func():upgrades_requested.emit())
 upgrades_button.theme_type_variation="PrimaryButton"
 replay_button=_button(actions,"Hunt again",func():replay_requested.emit())
 next_button=_button(actions,"Next monster",func():next_requested.emit())
 next_button.name="NextButton"
 next_button.hide()
 _wire_focus()
 resized.connect(_layout)
 _layout()
 hide()

## Left/right/tab cycle through the visible action buttons.
func _wire_focus() -> void:
 var shown: Array=[upgrades_button,replay_button,next_button].filter(func(b):return b.visible)
 for i in shown.size():
  var a: Button=shown[i]
  var right: Button=shown[(i+1)%shown.size()]
  var left: Button=shown[(i-1+shown.size())%shown.size()]
  a.focus_neighbor_right=a.get_path_to(right);a.focus_next=a.get_path_to(right)
  a.focus_neighbor_left=a.get_path_to(left);a.focus_previous=a.get_path_to(left)
  a.focus_neighbor_top=a.get_path_to(a);a.focus_neighbor_bottom=a.get_path_to(a)

func _label(parent: Node, text: String, font_size: int, colour: Color) -> Label:
 var label := Label.new()
 label.text=text
 label.add_theme_font_size_override("font_size",font_size)
 label.add_theme_color_override("font_color",colour)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label.mouse_filter=MOUSE_FILTER_IGNORE
 parent.add_child(label)
 return label

func _button(parent: Node, text: String, action: Callable) -> Button:
 var button := Button.new()
 button.text=text
 button.custom_minimum_size=Vector2(0,62)
 button.size_flags_horizontal=SIZE_EXPAND_FILL
 button.add_theme_font_size_override("font_size",23)
 button.pressed.connect(action)
 parent.add_child(button)
 return button

func _queue_layout() -> void:
 if _layout_pending:return
 _layout_pending=true
 _settle_layout.call_deferred()

func _settle_layout() -> void:
 _layout_pending=false
 _layout()

func _layout() -> void:
 if panel==null:return
 panel.size=Vector2(minf(1000,size.x-48),minf(610,size.y-40))
 panel.position=(size-panel.size)*.5
 if reward_grid!=null:reward_grid.columns=3 if panel.size.x>=850 else 2

func present(data: Dictionary) -> void:
 report=data.duplicate(true)
 var key := JSON.stringify(data)
 var opening := not visible
 if key!=_last:
  _last=key
  _refresh()
 show()
 if opening:
  _focus_pending=true
  _layout.call_deferred()
 _restore_focus.call_deferred()

func _refresh() -> void:
 var won: bool=report.get("outcome","")=="won"
 var practice: bool=report.get("practice",false)
 title_label.text="Hunt complete" if won else "Hunt ended"
 title_label.add_theme_color_override("font_color",ThemeKit.GOLD if won else ThemeKit.TEXT)
 subtitle_label.text=String(report.get("monster_name","Monster"))+"  /  "+String(report.get("ground_name","Hunting grounds"))
 var seconds := int(report.get("ticks",0))/60
 var parts: Array=report.get("parts",[])
 stats_label.text="%d:%02d  Time     /     %d parts broken     /     %d faints" % [seconds/60,seconds%60,parts.size(),int(report.get("faints",0))]
 var path := "res://assets/ui/portraits/"+String(report.get("species","bristleback"))+".png"
 if ResourceLoader.exists(path):portrait.texture=load(path)
 var rewards: Dictionary=report.get("rewards",{}) if not practice else {}
 var reward_key := JSON.stringify(rewards)
 if reward_key!=_reward_key:
  _reward_key=reward_key
  for child in reward_grid.get_children():reward_grid.remove_child(child);child.queue_free()
  for row in Rows.reward_rows(rewards):_reward_card(row)
 var rows := Rows.reward_rows(rewards)
 empty_label.visible=rows.is_empty()
 empty_label.text="Practice builds your skill. Materials are earned in HUNT." if practice else ("Saving your hunt rewards..." if report.get("saving",false) else "No materials earned this hunt. Break a part to bring something home.")
 var saving: bool=report.get("saving",false)
 var collecting: bool=report.get("collecting",false)
 save_label.text="Practice hunt / no progression saved" if practice else ("Saving rewards / stay here while we retry" if saving else ("Collecting the final carve bonus..." if collecting else "Rewards saved to your bag"))
 if not saving and not collecting and not practice and rewards.is_empty():save_label.text="Hunt result saved"
 save_label.add_theme_color_override("font_color",ThemeKit.GOLD if saving else ThemeKit.MUTED)
 next_label.text=String(report.get("next_text","Spend materials on your weapon or armor, then head out again."))
 upgrades_button.text="Return home" if practice or not won else "Upgrade gear"
 upgrades_button.theme_type_variation="PrimaryButton" if won and not practice else "Button"
 replay_button.text="Practice again" if practice else ("Hunt again" if won else "Try again")
 replay_button.theme_type_variation="Button" if won and not practice else "PrimaryButton"
 var next_name := String(report.get("next_name",""))
 var chained := next_name!="" and won and not practice
 next_button.visible=chained
 if chained:
  next_button.text="NEXT: "+next_name
  next_button.theme_type_variation="PrimaryButton"
  upgrades_button.theme_type_variation="Button"
  if int(report.get("chain",0))>0:title_label.text="Hunt complete  x%d" % (int(report.get("chain",0))+1)
 _wire_focus()
 for button in [upgrades_button,replay_button,next_button]:
  var colour: Color=Color("2a1a05") if button.theme_type_variation=="PrimaryButton" else ThemeKit.TEXT
  for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:button.add_theme_color_override(state,colour)
 upgrades_button.disabled=saving or collecting
 replay_button.disabled=saving or collecting
 next_button.disabled=saving or collecting

func _reward_card(row: Dictionary) -> void:
 var card := PanelContainer.new()
 card.size_flags_horizontal=SIZE_EXPAND_FILL
 var tint: Color=COLOURS[row.kind]
 card.add_theme_stylebox_override("panel",ThemeKit.box(Color("193947"),10,Color(tint,.45),1,12))
 reward_grid.add_child(card)
 var line := HBoxContainer.new();line.add_theme_constant_override("separation",10);card.add_child(line)
 var glyph := preload("res://client/ui/reward_glyph.gd").new()
 glyph.kind=row.kind;glyph.tint=tint;line.add_child(glyph)
 var words := VBoxContainer.new();words.size_flags_horizontal=SIZE_EXPAND_FILL;line.add_child(words)
 _label(words,String(row.kind).to_upper(),12,tint)
 _label(words,Names.material_name(row.id),17,ThemeKit.TEXT)
 var count := _label(line,"x%d"%int(row.count),25,tint)
 count.autowrap_mode=TextServer.AUTOWRAP_OFF
 count.size_flags_vertical=SIZE_SHRINK_CENTER
 card.tooltip_text=Names.material_name(row.id)+" x"+str(row.count)

func _restore_focus() -> void:
 if not visible:return
 if upgrades_button.disabled and replay_button.disabled and (not next_button.visible or next_button.disabled):
  focus_mode=FOCUS_ALL
  for edge in ["left","right","top","bottom"]:set("focus_neighbor_"+edge,NodePath("."))
  focus_next=NodePath(".");focus_previous=NodePath(".")
  grab_focus()
  _focus_pending=true
  return
 var focus := get_viewport().gui_get_focus_owner()
 if _focus_pending or focus==null or not is_ancestor_of(focus):
  var first: Button=next_button if next_button.visible else (upgrades_button if report.get("outcome","")=="won" and not report.get("practice",false) else replay_button)
  first.grab_focus()
  _focus_pending=false

func _input(event: InputEvent) -> void:
 if not visible:return
 if event is InputEventKey and event.echo:get_viewport().set_input_as_handled()
