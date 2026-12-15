extends Control
## Display-only patrol guidance, shared by local saved progress and the online authority's encounter history.
const Patrol:=preload("res://content/field_patrol.gd")
const ThemeKit:=preload("res://client/ui/theme_kit.gd")
var source:Callable
var _box:=ThemeKit.box(Color("112d38"),10,Color("597b78"),1)

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true

func panel_rect()->Rect2:
	var width:=minf(640,maxf(200,size.x-370))
	if size.y<600:return Rect2(Vector2(size.x-width-12,148),Vector2(width,46))
	return Rect2(Vector2(size.x-width-12,164),Vector2(width,92))

func global_panel_rect()->Rect2:return Rect2(global_position+panel_rect().position,panel_rect().size)

func report()->Dictionary:
	if not source.is_valid():return {}
	var data:Dictionary=source.call()
	var progress:=Patrol.progress(StringName(data.get("world","")),data.get("nodes",{}))
	progress.saving=bool(data.get("saving",false))
	progress.online=bool(data.get("online",false))
	progress.hint="Return to Online hunter to craft or upgrade" if progress.online else "Return to the Forge to craft or upgrade"
	var nearest:=INF
	var at:Vector2=data.get("pos",Vector2.ZERO)
	if not progress.complete:
		progress.hint="Find a new encounter; respawns count once"
		for encounter in data.get("encounters",[]):
			if int(encounter.id) in progress.cleared or not bool(encounter.alive):continue
			var delta:Vector2=encounter.pos-at
			if delta.length_squared()>=nearest:continue
			nearest=delta.length_squared()
			# World axes are fixed throughout the adventure. The hint is a bearing, not a path through scenery.
			var directions:=["E","SE","S","SW","W","NW","N","NE"]
			var direction:String=directions[posmod(roundi(delta.angle()/(PI/4.0)),8)]
			progress.hint="Next: %s  /  %dm %s" % [encounter.name,ceili(delta.length()),direction]
	return progress

func _process(_delta:float)->void:queue_redraw()

func _line(text:String,at:Vector2,width:float,font_size:int,color:Color)->void:
	var font:=ThemeDB.fallback_font
	var fitted:=font_size
	while fitted>11 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fitted).x>width:fitted-=1
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,width,fitted,color)

func _draw()->void:
	var progress:=report()
	if progress.is_empty() or int(progress.total)==0:return
	var rect:=panel_rect()
	draw_style_box(_box,rect)
	var compact:=size.y<600
	var at:=rect.position+Vector2(12,14 if compact else 21)
	_line("FIELD PATROL  %d / %d" % [progress.have,progress.total],at,rect.size.x-140,14 if compact else 17,ThemeKit.GOLD)
	for i in int(progress.total):
		draw_circle(rect.position+Vector2(rect.size.x-104+i*16,10 if compact else 16),4 if compact else 5,ThemeKit.GOLD if i<int(progress.have) else Color("375351"))
	var reward:="Bonus: +%d EXP + %d crafting parts" % [progress.xp,progress.rewards.size()]
	if progress.complete:reward="Patrol complete!  +%d EXP + %d parts" % [progress.xp,progress.rewards.size()]
	_line(reward,rect.position+Vector2(12,29 if compact else 43),rect.size.x-24,13 if compact else 16,ThemeKit.TEXT)
	_line(progress.hint,rect.position+Vector2(12,43 if compact else 64),rect.size.x-24,12 if compact else 15,ThemeKit.TEXT)
	if compact:return
	var detail:="Each encounter counts once per visit"
	if progress.online:detail="Party objective / rewards follow online save status"
	if progress.saving:detail="Saving rewards... keep this adventure open"
	_line(detail,rect.position+Vector2(12,83),rect.size.x-24,12,ThemeKit.MUTED)
