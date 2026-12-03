extends Control
## Player-facing comfort settings. Developer tooling remains behind a separate explicit button.
signal developer_requested
const ThemeKit := preload("res://client/ui/theme_kit.gd")
const Store := preload("res://client/settings/preferences_store.gd")
var preference_source: Node
var pause_game := false
var show_developer_tools := false
var volume_slider: HSlider
var shake_slider: HSlider
var flash_toggle: CheckButton
var close_button: Button
var _volume_value: Label
var _shake_value: Label
var _status: Label
var _was_paused := false
var _previous_focus: Control
var _dragging := {}
var _panel: PanelContainer
var _page: VBoxContainer
var _scroll: ScrollContainer
var _layout_queued := false

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	theme=ThemeKit.make()
	if preference_source==null:preference_source=get_node_or_null("/root/PlayerPreferences")
	var veil := ColorRect.new()
	veil.color=Color(.015,.03,.045,.92)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size=Vector2(640,0)
	center.add_child(panel)
	_panel=panel
	_scroll=ScrollContainer.new()
	_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus=true
	panel.add_child(_scroll)
	var page := VBoxContainer.new()
	_page=page;page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",18)
	_scroll.add_child(page)
	var title := Label.new()
	title.text="Settings"
	title.add_theme_font_size_override("font_size",30)
	page.add_child(title)
	var subtitle := Label.new()
	subtitle.text="Make the hunt comfortable for you."
	subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color",ThemeKit.MUTED)
	page.add_child(subtitle)
	var volume := _slider_row(page,"Master volume")
	volume_slider=volume.slider
	_volume_value=volume.value
	var shake := _slider_row(page,"Screen shake")
	shake_slider=shake.slider
	_shake_value=shake.value
	flash_toggle=CheckButton.new()
	flash_toggle.text="Reduce bright screen flashes"
	flash_toggle.custom_minimum_size.y=52
	page.add_child(flash_toggle)
	var hint := Label.new()
	hint.text="Keeps attack warnings and hit indicators visible."
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size",16)
	hint.add_theme_color_override("font_color",ThemeKit.MUTED)
	page.add_child(hint)
	_status=Label.new()
	_status.add_theme_font_size_override("font_size",15)
	_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color",ThemeKit.GOLD)
	page.add_child(_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	page.add_child(row)
	var reset := Button.new()
	reset.text="Reset settings"
	reset.custom_minimum_size=Vector2(180,52)
	reset.pressed.connect(_reset)
	row.add_child(reset)
	var gap := Control.new()
	gap.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	close_button=Button.new()
	close_button.text="Done"
	close_button.theme_type_variation="PrimaryButton"
	close_button.custom_minimum_size=Vector2(180,56)
	close_button.pressed.connect(close_panel)
	row.add_child(close_button)
	var focus_controls: Array[Control]=[volume_slider,shake_slider,flash_toggle,reset,close_button]
	if show_developer_tools:
		var developer := Button.new()
		developer.text="Developer tools"
		developer.custom_minimum_size.y=48
		developer.pressed.connect(func() -> void:
			close_panel()
			developer_requested.emit())
		page.add_child(developer)
		focus_controls.append(developer)
	for i in focus_controls.size():
		var previous: Control=focus_controls[posmod(i-1,focus_controls.size())]
		var next: Control=focus_controls[(i+1)%focus_controls.size()]
		focus_controls[i].focus_previous=previous.get_path();focus_controls[i].focus_next=next.get_path()
		focus_controls[i].focus_neighbor_top=previous.get_path();focus_controls[i].focus_neighbor_bottom=next.get_path()
		focus_controls[i].focus_neighbor_left=focus_controls[i].get_path();focus_controls[i].focus_neighbor_right=focus_controls[i].get_path()
	reset.focus_neighbor_right=close_button.get_path();close_button.focus_neighbor_left=reset.get_path()
	volume_slider.drag_started.connect(func() -> void: _dragging["volume"]=true)
	shake_slider.drag_started.connect(func() -> void: _dragging["shake"]=true)
	volume_slider.drag_ended.connect(func(_changed: bool) -> void: _finish_drag("volume"))
	shake_slider.drag_ended.connect(func(_changed: bool) -> void: _finish_drag("shake"))
	volume_slider.value_changed.connect(func(v: float) -> void: _update("volume",v))
	shake_slider.value_changed.connect(func(v: float) -> void: _update("shake",v))
	flash_toggle.toggled.connect(func(v: bool) -> void: _update("reduce_flashes",v))
	if preference_source!=null:preference_source.changed.connect(_refresh)
	resized.connect(_queue_layout)
	page.minimum_size_changed.connect(_queue_layout)
	_queue_layout()
	visible=false
	_refresh()

func _queue_layout() -> void:
	if _layout_queued:return
	_layout_queued=true
	_settle_layout.call_deferred()
func _settle_layout() -> void:
	_layout_queued=false
	if not is_inside_tree() or _panel==null:return
	var style := _panel.get_theme_stylebox("panel")
	var vertical := style.get_content_margin(SIDE_TOP)+style.get_content_margin(SIDE_BOTTOM)
	var width := minf(640,maxf(1,size.x-32))
	var height := minf(_page.get_combined_minimum_size().y,maxf(80,size.y-32-vertical))
	_panel.custom_minimum_size=Vector2(width,0)
	_scroll.custom_minimum_size=Vector2(0,height)
	_panel.size=_panel.get_combined_minimum_size()

func _slider_row(parent: Node, text: String) -> Dictionary:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation",6)
	parent.add_child(group)
	var row := HBoxContainer.new()
	group.add_child(row)
	var label := Label.new()
	label.text=text
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var value := Label.new()
	row.add_child(value)
	var slider := HSlider.new()
	slider.min_value=0.0
	slider.max_value=1.0
	slider.step=.05
	slider.custom_minimum_size=Vector2(0,48)
	slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	group.add_child(slider)
	return {slider=slider,value=value}

func _refresh(_values: Dictionary={}) -> void:
	if volume_slider==null:return
	var values: Dictionary=preference_source.values if preference_source!=null else Store.DEFAULTS
	volume_slider.set_value_no_signal(float(values.volume))
	shake_slider.set_value_no_signal(float(values.shake))
	flash_toggle.set_pressed_no_signal(bool(values.reduce_flashes))
	_volume_value.text="%d%%" % roundi(float(values.volume)*100.0)
	_shake_value.text="Off" if float(values.shake)==0.0 else "%d%%" % roundi(float(values.shake)*100.0)

func _update(key: String, value: Variant) -> void:
	if preference_source==null:return
	var result: Error=preference_source.set_option(key,value,_dragging.is_empty())
	_status.text="" if result==OK else "Changes apply now, but could not be saved for next time."

func _finish_drag(key: String) -> void:
	_dragging.erase(key)
	if preference_source!=null and _dragging.is_empty():
		var result: Error=preference_source.flush()
		_status.text="" if result==OK else "Changes apply now, but could not be saved for next time."

func _reset() -> void:
	if preference_source==null:return
	var result: Error=preference_source.update_values(Store.DEFAULTS)
	_status.text="" if result==OK else "Changes apply now, but could not be saved for next time."

func open_panel() -> void:
	if visible or not is_inside_tree():return
	_dragging.clear()
	if preference_source!=null:
		if preference_source.has_unsaved_changes() and preference_source.last_error!=OK:
			_status.text="Changes apply now, but could not be saved for next time."
		elif preference_source.load_error!=OK:
			_status.text="Saved settings could not be read. Default settings are in use."
		else:_status.text=""
	_previous_focus=get_viewport().gui_get_focus_owner()
	_was_paused=get_tree().paused
	var controls := get_node_or_null("/root/Controls")
	if controls!=null:controls.release_all()
	if pause_game:get_tree().paused=true
	_refresh()
	visible=true
	volume_slider.grab_focus()

func close_panel() -> void:
	if not visible:return
	_dragging.clear()
	if preference_source!=null:preference_source.flush()
	visible=false
	var controls := get_node_or_null("/root/Controls")
	if controls!=null:controls.release_all()
	if pause_game:get_tree().paused=_was_paused
	if is_instance_valid(_previous_focus):
		if pause_game:_previous_focus.release_focus()
		elif _previous_focus.is_visible_in_tree():_previous_focus.grab_focus()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:
		close_panel()
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if visible and pause_game and is_inside_tree():get_tree().paused=_was_paused
