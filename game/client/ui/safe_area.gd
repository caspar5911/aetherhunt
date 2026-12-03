extends RefCounted
## Physical display/window -> logical viewport. Project uses canvas_items + expand, without letterbox bars.
static func map_display_safe(safe: Rect2,window: Rect2,logical_size: Vector2) -> Rect2:
 if not logical_size.is_finite():return Rect2()
 var full := Rect2(Vector2.ZERO,logical_size.max(Vector2.ZERO))
 if logical_size.x<=0 or logical_size.y<=0:return full
 if not safe.position.is_finite() or not safe.size.is_finite() or not window.position.is_finite() or not window.size.is_finite():return full
 if window.size.x<=0 or window.size.y<=0 or safe.size.x<=0 or safe.size.y<=0:return full
 var physical := safe.intersection(window)
 if not physical.has_area():return full
 var scale := logical_size/window.size
 return Rect2((physical.position-window.position)*scale,physical.size*scale).intersection(full)
static func current(view: Viewport) -> Rect2:
 var logical_size := view.get_visible_rect().size
 if not OS.has_feature("mobile"):return Rect2(Vector2.ZERO,logical_size)
 var window := view.get_window()
 var id := window.get_window_id()
 return map_display_safe(Rect2(DisplayServer.get_display_safe_area()),Rect2(Vector2(DisplayServer.window_get_position(id)),Vector2(DisplayServer.window_get_size(id))),logical_size)
static func apply(control: Control,safe: Rect2,viewport_size: Vector2) -> void:
 control.set_anchors_preset(Control.PRESET_FULL_RECT)
 control.offset_left=safe.position.x;control.offset_top=safe.position.y
 control.offset_right=safe.end.x-viewport_size.x;control.offset_bottom=safe.end.y-viewport_size.y
