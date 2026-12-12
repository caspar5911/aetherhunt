extends "res://client/hunter/hunter.gd"
## Network pose is set by the presenter; this body never reads input or moves itself.
func _physics_process(delta:float)->void:
	var lift:=_leap_arc(delta)
	if combat==null:return
	_shield_bubble.visible=combat.shield_hp>0 and controller!=null and controller.sim.tick<combat.shield_until
	_shield.position.y=(1.15 if combat.guarding else 1.05)+lift

func _start_dodge()->void:
	_model_oneshot(&"dodge",0)
	dodged.emit()
