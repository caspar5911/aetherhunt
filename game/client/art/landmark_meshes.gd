extends RefCounted
## Original reusable metre-scale forest kit. Opaque geometry; no collision or gameplay state.
static var _cache := {}

static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
 # Builders use mathematical outward order; Godot front faces are clockwise.
 for item in [[a,ua],[c,uc],[b,ub]]:
  st.set_uv(item[1]);st.add_vertex(item[0])

static func _start(flat: bool=false) -> SurfaceTool:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 if flat:st.set_smooth_group(-1)
 return st

static func _finish(st: SurfaceTool, key: String) -> ArrayMesh:
 st.generate_normals()
 st.generate_tangents()
 var mesh := st.commit()
 _cache[key]=mesh
 return mesh

static func stone(size: Vector3, variant: int=0) -> ArrayMesh:
 var key := "stone"+str(size)+str(variant)
 if _cache.has(key):return _cache[key]
 var st := _start(true)
 var outline := [Vector2(-.38,-.5),Vector2(.38,-.5),Vector2(.5,-.38),Vector2(.5,.38),Vector2(.38,.5),Vector2(-.38,.5),Vector2(-.5,.38),Vector2(-.5,-.38)]
 var rings: Array = []
 for band in range(4):
  var ring: Array[Vector3] = []
  var profile: Vector2=[Vector2(.9,0),Vector2(1,.1),Vector2(.96,.88),Vector2(.8,1)][band]
  for j in range(8):
   var chip := .025*(1+sin(float(j*7+variant*13)))
   var point: Vector2=outline[j]
   ring.append(Vector3(point.x*size.x*(profile.x-chip),size.y*(profile.y-chip if band==3 else profile.y),point.y*size.z*(profile.x-chip)))
  rings.append(ring)
 var distances := [0.0]
 for j in range(8):distances.append(float(distances[-1])+Vector2(outline[j].x*size.x,outline[j].y*size.z).distance_to(Vector2(outline[(j+1)%8].x*size.x,outline[(j+1)%8].y*size.z)))
 var repeats := maxf(1,roundf(float(distances[-1])))
 for band in range(3):
  for j in range(8):
   var k := (j+1)%8
   var a: Vector3=rings[band][j];var b: Vector3=rings[band+1][j];var c: Vector3=rings[band+1][k];var d: Vector3=rings[band][k]
   var u0: float=float(distances[j])/float(distances[-1])*repeats;var u1: float=float(distances[j+1])/float(distances[-1])*repeats
   _triangle(st,a,b,c,Vector2(u0,a.y),Vector2(u0,b.y),Vector2(u1,c.y))
   _triangle(st,a,c,d,Vector2(u0,a.y),Vector2(u1,c.y),Vector2(u1,d.y))
 for j in range(1,7):
  var a: Vector3=rings[3][0];var b: Vector3=rings[3][j+1];var c: Vector3=rings[3][j]
  _triangle(st,a,b,c,Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z))
 return _finish(st,key)

static func timber(length_value: float, bottom: float, top: float, bend: float=0.0) -> ArrayMesh:
 var key := "timber"+str([length_value,bottom,top,bend])
 if _cache.has(key):return _cache[key]
 var st := _start()
 var sides := 12
 var bands := 5
 var repeats := maxf(1,roundf(TAU*bottom))
 for band in range(bands):
  var t0 := float(band)/bands;var t1 := float(band+1)/bands
  for j in range(sides):
   var points: Array[Vector3] = []
   var coords: Array[Vector2] = []
   for spec in [Vector2(j,t0),Vector2(j,t1),Vector2(j+1,t1),Vector2(j+1,t0)]:
    var angle: float=TAU*spec.x/sides;var t: float=spec.y
    var flare := 1.0+.18*pow(1-t,5)
    var radius := lerpf(bottom,top,t)*flare*(1+.055*sin(angle*3+.4)+.025*cos(angle*5))
    points.append(Vector3(cos(angle)*radius+bend*sin(t*PI),t*length_value,sin(angle)*radius))
    coords.append(Vector2(spec.x/sides*repeats,t*length_value))
   # Counterclockwise mathematical order; _triangle converts for Godot.
   _triangle(st,points[0],points[1],points[2],coords[0],coords[1],coords[2])
   _triangle(st,points[0],points[2],points[3],coords[0],coords[2],coords[3])
 # Closed small top; roots/branch joints hide the underside.
 for j in range(sides):
  var a := TAU*j/sides;var b := TAU*(j+1)/sides
  var p := Vector3(0.0,length_value,0)
  var va := p+Vector3(cos(a)*top*(1+.055*sin(a*3+.4)+.025*cos(a*5)),0,sin(a)*top*(1+.055*sin(a*3+.4)+.025*cos(a*5)));var vb := p+Vector3(cos(b)*top*(1+.055*sin(b*3+.4)+.025*cos(b*5)),0,sin(b)*top*(1+.055*sin(b*3+.4)+.025*cos(b*5)))
  _triangle(st,p,vb,va,Vector2(.5,.5),Vector2(cos(b),sin(b))*.5+Vector2.ONE*.5,Vector2(cos(a),sin(a))*.5+Vector2.ONE*.5)
 return _finish(st,key)

static func basin() -> ArrayMesh:
 var key := "basin"
 if _cache.has(key):return _cache[key]
 var st := _start(true)
 # An actual annular wall: outer foot, beveled lip, inner lip, recessed inner wall.
 var profile := [Vector2(1.94,.02),Vector2(2,.12),Vector2(1.9,.48),Vector2(1.8,.55),Vector2(1.52,.55),Vector2(1.48,.22)]
 var sides := 24
 for band in range(profile.size()-1):
  for j in range(sides):
   var p: Array[Vector3] = [];var uv: Array[Vector2] = []
   for spec in [Vector2(j,band),Vector2(j,band+1),Vector2(j+1,band+1),Vector2(j+1,band)]:
    var a: float=TAU*spec.x/sides;var r: Vector2=profile[int(spec.y)]
    p.append(Vector3(cos(a)*r.x,r.y,sin(a)*r.x))
    uv.append(Vector2(spec.x/sides*12,float(spec.y)*.16))
   _triangle(st,p[0],p[1],p[2],uv[0],uv[1],uv[2])
   _triangle(st,p[0],p[2],p[3],uv[0],uv[2],uv[3])
 return _finish(st,key)

static func stump() -> ArrayMesh:
 var key := "stump"
 if _cache.has(key):return _cache[key]
 var st := _start()
 var sides := 16
 # Hollow at unreachable height; trunk remains a solid gameplay blocker below it.
 var specs := [Vector2(1.0,0),Vector2(.9,.28),Vector2(.81,2.65),Vector2(.69,3.25),Vector2(.48,3.25),Vector2(.43,2.45)]
 for band in range(specs.size()-1):
  if band==3:continue
  for j in range(sides):
   var p: Array[Vector3] = [];var uv: Array[Vector2] = []
   for spec in [Vector2(j,band),Vector2(j,band+1),Vector2(j+1,band+1),Vector2(j+1,band)]:
    var a: float=TAU*spec.x/sides;var r: Vector2=specs[int(spec.y)]
    var jag := .34*(.5+.5*sin(a*5+.6)) if int(spec.y) in [3,4] else 0.0
    var lean := .22*r.y/3.25
    var radius := r.x*(1+.045*sin(a*3))
    p.append(Vector3(cos(a)*radius+lean,r.y+jag,sin(a)*radius-.15*r.y/3.25))
    uv.append(Vector2(spec.x/sides*5,r.y+jag))
   # Endgrain strip uses planar mapping; outer bark aligns with the vertical grain.
   if band==3:
    for k in range(4):uv[k]=Vector2(p[k].x,p[k].z)
   _triangle(st,p[0],p[1],p[2],uv[0],uv[1],uv[2])
   _triangle(st,p[0],p[2],p[3],uv[0],uv[2],uv[3])
 return _finish(st,key)

static func cloth() -> ArrayMesh:
 var key := "cloth"
 if _cache.has(key):return _cache[key]
 var st := _start()
 for y in range(6):
  for x in range(8):
   var p: Array[Vector3] = [];var uv: Array[Vector2] = []
   for cell in [Vector2(x,y),Vector2(x,y+1),Vector2(x+1,y+1),Vector2(x+1,y)]:
    var u: float=cell.x/8;var v: float=cell.y/6
    var lower := 1.45+.18*(1-absf(u*2-1))
    p.append(Vector3((u-.5)*1.5,-v*lower,.12*sin(u*TAU)*sin(v*PI*.65)))
    uv.append(Vector2(u,v))
   _triangle(st,p[0],p[1],p[2],uv[0],uv[1],uv[2])
   _triangle(st,p[0],p[2],p[3],uv[0],uv[2],uv[3])
 return _finish(st,key)

static func arch_segment(side: float, segment: int) -> ArrayMesh:
 var key := "arch"+str([side,segment])
 if _cache.has(key):return _cache[key]
 var st := _start(true)
 var a := .055+segment*.32;var b := a+.315
 if side<0:a=PI-a;b=PI-b
 var outline: Array[Vector2] = []
 for spec in [Vector2(a,2.12),Vector2(a,2.74),Vector2(b,2.74),Vector2(b,2.12)]:
  outline.append(Vector2(cos(spec.x)*spec.y,2.85+sin(spec.x)*spec.y*.61))
 if side<0:outline.reverse()
 var centre := Vector2.ZERO
 for point in outline:centre+=point/4
 var rings: Array = []
 for spec in [Vector2(.9,-.65),Vector2(1,-.55),Vector2(1,.55),Vector2(.9,.65)]:
  var ring: Array[Vector3] = []
  for point in outline:
   var xy: Vector2=centre+(point-centre)*spec.x
   ring.append(Vector3(xy.x,xy.y,spec.y))
  rings.append(ring)
 for band in range(3):
  for j in range(4):
   var k := (j+1)%4
   var pa: Vector3=rings[band][j];var pb: Vector3=rings[band+1][j];var pc: Vector3=rings[band+1][k];var pd: Vector3=rings[band][k]
   _triangle(st,pa,pc,pb,Vector2(pa.z,0),Vector2(pc.z,.65),Vector2(pb.z,0))
   _triangle(st,pa,pd,pc,Vector2(pa.z,0),Vector2(pd.z,.65),Vector2(pc.z,.65))
 for band in [0,3]:
  var order := [0,1,2,0,2,3] if band==0 else [0,2,1,0,3,2]
  for i in range(0,6,3):
   var pa: Vector3=rings[band][order[i]];var pb: Vector3=rings[band][order[i+1]];var pc: Vector3=rings[band][order[i+2]]
   _triangle(st,pa,pc,pb,Vector2(pa.x,pa.y),Vector2(pc.x,pc.y),Vector2(pb.x,pb.y))
 return _finish(st,key)

static func stump_rim() -> ArrayMesh:
 var key := "stump_rim"
 if _cache.has(key):return _cache[key]
 var st := _start(true)
 for j in range(16):
  var p: Array[Vector3] = [];var uv: Array[Vector2] = []
  for spec in [Vector2(j,.69),Vector2(j,.48),Vector2(j+1,.48),Vector2(j+1,.69)]:
   var a: float=TAU*spec.x/16
   var jag := .34*(.5+.5*sin(a*5+.6))
   var radius: float=spec.y*(1+.045*sin(a*3))
   var pos := Vector3(cos(a)*radius+.22,3.25+jag,sin(a)*radius-.15)
   p.append(pos);uv.append(Vector2((pos.x-.22)/1.6+.5,(pos.z+.15)/1.6+.5))
  _triangle(st,p[0],p[1],p[2],uv[0],uv[1],uv[2])
  _triangle(st,p[0],p[2],p[3],uv[0],uv[2],uv[3])
 return _finish(st,key)

static func foliage() -> ArrayMesh:
 var key := "foliage"
 if _cache.has(key):return _cache[key]
 var st := _start()
 var specs := [Vector2(.25,-.8),Vector2(.82,-.45),Vector2(1,0),Vector2(.76,.5),Vector2(.24,.83)]
 for band in range(4):
  for j in range(16):
   var p: Array[Vector3] = [];var uv: Array[Vector2] = []
   for spec in [Vector2(j,band),Vector2(j,band+1),Vector2(j+1,band+1),Vector2(j+1,band)]:
    var a: float=TAU*spec.x/16;var profile: Vector2=specs[int(spec.y)]
    var radius := profile.x*(1+.13*sin(a*5+.6)+.07*cos(a*7+float(spec.y)*.3))
    var y := profile.y+.1*sin(a*4+float(spec.y)*1.7)
    p.append(Vector3(cos(a)*radius,y,sin(a)*radius));uv.append(Vector2(spec.x/16*3,spec.y/4*2))
   _triangle(st,p[0],p[1],p[2],uv[0],uv[1],uv[2])
   _triangle(st,p[0],p[2],p[3],uv[0],uv[2],uv[3])
 # Small top/bottom openings covered with non-degenerate planar fans.
 for band in [0,4]:
  for j in range(16):
   var centre := Vector3(0,specs[band].y,0)
   var p: Array[Vector3] = []
   for k in [j,j+1]:
    var a: float=TAU*k/16;var radius: float=specs[band].x*(1+.13*sin(a*5+.6)+.07*cos(a*7+float(band)*.3))
    p.append(Vector3(cos(a)*radius,specs[band].y+.1*sin(a*4+float(band)*1.7),sin(a)*radius))
   if band==0:p.reverse()
   _triangle(st,centre,p[1],p[0],Vector2(.5,.5),Vector2(p[1].x,p[1].z)+Vector2.ONE*.5,Vector2(p[0].x,p[0].z)+Vector2.ONE*.5)
 return _finish(st,key)

static func sigil() -> ArrayMesh:
 var key := "sigil"
 if _cache.has(key):return _cache[key]
 var st := _start(true)
 var outline := [Vector2(0,.5),Vector2(-.18,.04),Vector2(0,-.5),Vector2(.18,.04)]
 for j in range(4):
  var a: Vector2=outline[j];var b: Vector2=outline[(j+1)%4]
  var pa := Vector3(a.x,a.y,0);var pb := Vector3(a.x*.63,a.y*.63,.025);var pc := Vector3(b.x*.63,b.y*.63,.025);var pd := Vector3(b.x,b.y,0)
  _triangle(st,pa,pc,pb,a,b*.63,a*.63);_triangle(st,pa,pd,pc,a,b,b*.63)
 for j in range(4):
  var a: Vector2=outline[j]*.29;var b: Vector2=outline[(j+1)%4]*.29
  _triangle(st,Vector3(0,0,.04),Vector3(a.x,a.y,.025),Vector3(b.x,b.y,.025),Vector2.ZERO,a,b)
 return _finish(st,key)
