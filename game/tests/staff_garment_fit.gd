extends SceneTree
## Actual skinned trouser/coat fit in selected cross-sections. No-hit slits are excluded.
## A radial envelope is not a universal intersection test for folded/vented tails:
## a grazing Run_Back ray can hit a cloth edge before entering a separate leg.
## Additional such cases require actual surface intersection/render inspection.
const Geometry := preload("res://tests/posed_geometry.gd")
var failed := 0
func check(ok: bool,label: String) -> void:
 if not ok:failed+=1;push_error(label)
func _initialize() -> void:run.call_deferred()
func posed(mesh: MeshInstance3D, arrays: Array) -> PackedVector3Array:
 var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var bones: PackedInt32Array=arrays[Mesh.ARRAY_BONES];var weights: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
 var count := bones.size()/points.size();var matrices := {};var result := PackedVector3Array()
 for slot in bones:
  if not matrices.has(slot):matrices[slot]=Geometry.bind_transform(mesh,slot)
 for i in points.size():
  var point := Vector3.ZERO
  for j in count:
   var at := i*count+j
   if weights[at]>0:point+=(matrices[bones[at]] as Transform3D)*points[i]*weights[at]
  result.append(point)
 return result
func outer_hit(origin: Vector3, direction: Vector3, triangles: Array) -> float:
 var outer := -1.0
 for tri in triangles:
  var hit: Variant=Geometry3D.ray_intersects_triangle(origin,direction,tri[0],tri[1],tri[2])
  if hit!=null:outer=maxf(outer,origin.distance_to(hit))
 return outer
func run() -> void:
 var source := ""
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):source=arg.trim_prefix("--source=")
 var model: Node3D
 if source=="":model=load("res://assets/models/aether/hunter_aether_staff.glb").instantiate()
 else:
  var document := GLTFDocument.new();var state := GLTFState.new()
  if document.append_from_file(source,state)!=OK:push_error("Fit source import failed");quit(1);return
  model=document.generate_scene(state)
 model.scale=Vector3.ONE*1.4;root.add_child(model)
 var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var clips := {}
 for full in player.get_animation_list():clips[String(full).get_slice("|",String(full).get_slice_count("|")-1)]=full
 var records := []
 for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  if String(mesh.name) not in ["Medieval_Legs","Craft_Equipment_aether_staff"]:continue
  for surface in mesh.mesh.get_surface_count():
   var a: Array=mesh.mesh.surface_get_arrays(surface);var indices: PackedInt32Array=a[Mesh.ARRAY_INDEX]
   var points: PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv: PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var selected := [];var tops := []
   for k in range(0,indices.size(),3):
    var ids := [indices[k],indices[k+1],indices[k+2]]
    if String(mesh.name)=="Medieval_Legs":selected.append(ids);continue
    var hi := maxf(points[ids[0]].y,maxf(points[ids[1]].y,points[ids[2]].y))
    var lo := minf(points[ids[0]].y,minf(points[ids[1]].y,points[ids[2]].y))
    var centre_uv := (uv[ids[0]]+uv[ids[1]]+uv[ids[2]])/3
    if hi>1.076 or lo<.399 or centre_uv.x>=.25 or centre_uv.y>=.5:continue
    selected.append(ids)
    for id: int in ids:
     if absf(points[id].y-1.075)<.0001:tops.append(id)
   if not selected.is_empty():records.append({mesh=mesh,arrays=a,selected=selected,tops=tops,legs=String(mesh.name)=="Medieval_Legs"})
 var cases := [{clip="Aether_Ready",t=0.0},{clip="Aether_Run",t=0.0},{clip="Aether_Run",t=.25},{clip="Aether_Run",t=.5},{clip="Aether_Run",t=.75},{clip="Aether_Walk",t=.25},{clip="Aether_Walk",t=.75},{clip="Aether_Bolt",t=.4},{clip="Aether_Field",t=.4},{clip="Aether_Pierce",t=.4},{clip="Aether_Channel",t=.4},{clip="Aether_Blink",t=.4}]
 if source!="":cases=[cases[0]] # bounded negative control uses the same Ready-pose gate
 var all_covered := 0;var worst := 0.0
 for fixture in cases:
  player.play(clips[fixture.clip]);var length_value := player.get_animation(clips[fixture.clip]).length
  player.seek(float(fixture.t)*length_value,true)
  var legs := [];var coat := [];var centre := Vector3.ZERO;var top_count := 0
  for record in records:
   var points := posed(record.mesh,record.arrays)
   for ids in record.selected:
    var tri := [points[ids[0]],points[ids[1]],points[ids[2]]]
    if record.legs:legs.append(tri)
    else:coat.append(tri)
   for id: int in record.tops:centre+=points[id];top_count+=1
  check(coat.size()>=1000 and top_count>20,"Measured main tailored cloth exists, including its waist ring")
  if top_count==0:continue
  centre/=top_count
  var covered := 0;var misses := 0;var fixture_worst := 0.0
  for offset in [-.45,-.35,-.25,-.15,-.05,-.015]:
   var origin := centre+Vector3(0,offset,0)
   for step in 120:
    var angle := TAU*step/120;var direction := Vector3(cos(angle),0,sin(angle))
    var leg_radius := outer_hit(origin,direction,legs);var coat_radius := outer_hit(origin,direction,coat)
    if leg_radius<0 or coat_radius<0:continue # intended open slit, not a covered-surface test
    covered+=1;var outside := leg_radius-coat_radius
    fixture_worst=maxf(fixture_worst,outside)
    if outside>.003:misses+=1
  check(covered>=180,"Fit test covers substantial cloth, not empty openings")
  check(misses==0,"Covered coat contains trousers in "+String(fixture.clip)+" at "+str(fixture.t)+": "+str(misses)+" protrusions, worst="+str(fixture_worst))
  all_covered+=covered;worst=maxf(worst,fixture_worst)
  print("STAFF_GARMENT_FIT ",fixture.clip," t=",fixture.t," covered=",covered," misses=",misses," max_outside=",fixture_worst)
 model.free();print("Staff garment fit: ",failed," failed / covered=",all_covered," worst=",worst);quit(1 if failed else 0)
