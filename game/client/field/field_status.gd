extends Control
const Growth:=preload("res://content/adventure_growth.gd")
const ThemeKit:=preload("res://client/ui/theme_kit.gd")
var progression:RefCounted
var weapon:="sword_and_shield"
var entry_level:=1
var ground_name:="Emerald Forest"
## Optional live line (a dungeon shows what is left to clear).
var objective:Callable
var _box:=ThemeKit.box(Color("112d38"),10,Color("597b78"),1)
func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(_delta:float)->void:queue_redraw()
func _draw()->void:
	if progression==null:return
	var growth:=Growth.progress(int(progression.profile.adventure.xp))
	var width:=minf(640,maxf(240,size.x-370))
	var compact:=size.y<600
	var rect:=Rect2(Vector2(size.x-width-12,100),Vector2(width,44 if compact else 58))
	draw_style_box(_box,rect)
	var font:=ThemeDB.fallback_font
	var job:=Growth.job(weapon,String(progression.profile.adventure.jobs.get(weapon,"")))
	var title:="%s / Level %d / %s" % [ground_name,growth.level,job.get("name","Adventurer")]
	draw_string(font,rect.position+Vector2(12,17 if compact else 21),title,HORIZONTAL_ALIGNMENT_LEFT,width-24,15 if compact else 17,ThemeKit.TEXT)
	var bar:=Rect2(rect.position+Vector2(12,23 if compact else 30),Vector2(width-24,4))
	draw_rect(bar,Color("07171f"))
	var fraction:=float(growth.have)/maxf(1,float(growth.need)) if growth.need>0 else 1.0
	draw_rect(Rect2(bar.position,Vector2(bar.size.x*fraction,4)),ThemeKit.GOLD)
	var text:="EXP %d / %d  •  Specializations at Lv2 in town" % [growth.have,growth.need] if growth.need>0 else "Maximum adventurer level"
	if objective.is_valid():text=String(objective.call())+"  •  "+text
	if int(growth.level)>entry_level:text="Level up! Return to town to train and apply your growth."
	if not progression.pending.is_empty():text="Saving progress... stay here to retry"
	draw_string(font,rect.position+Vector2(12,39 if compact else 50),text,HORIZONTAL_ALIGNMENT_LEFT,width-24,11 if compact else 13,ThemeKit.MUTED)
