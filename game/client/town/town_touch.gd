extends "res://client/ui/touch_controls.gd"
## The town's touch layer: the hunt's joystick (left half of the screen) without any combat buttons.


func action_visible(_action: StringName) -> bool:
	return false
