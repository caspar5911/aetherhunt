"""Original tapered sword and layered pointed-oval shield, existing wrist rest frames."""
import bpy,bmesh,math
from mathutils import Vector
from mesh_audit import audit
from profile_sample import sample_profile

def build(arm,rest,grips,bind,join_parts,materials):
 right=rest['Wrist.R'].translation+grips['R'];left=rest['Wrist.L'].translation+grips['L']
 pieces=[]
 def mesh(name,vertices,faces,bone,material):
  quality=audit(vertices,faces,epsilon=1e-18);assert not(quality['invalid_index'] or quality['non_finite'] or quality['zero_area_triangles']),(name,quality)
  data=bpy.data.meshes.new(name);data.from_pydata(vertices,[],faces);data.update()
  bm=bmesh.new();bm.from_mesh(data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
  bmesh.ops.split_edges(bm,edges=[e for e in bm.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(48)])
  bm.to_mesh(data);bm.free();o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o)
  bind(o,bone,materials[material]);pieces.append(o);return o
 def blade():
  vertices=[]
  for z,width,depth in [(.15,.06,.025),(.28,.082,.026),(.86,.050,.019),(1.05,.0015,.004)]:
   vertices.extend([right+Vector((x,y,z)) for x,y in [(-width,0),(0,-depth),(width,0),(0,depth)]])
  faces=[]
  for row in range(3):
   for col in range(4):faces.append((row*4+col,row*4+(col+1)%4,(row+1)*4+(col+1)%4,(row+1)*4+col))
  faces.extend([(3,2,1,0),(12,13,14,15)]);mesh('VanguardIvoryBlade',vertices,faces,'Wrist.R','steel')
  # Thin inset aether fuller follows the front ridge and stops short of the tip.
  v=[];rows=[(.22,.010),(.28,.011),(.50,.009),(.77,.006),(.86,.003),(.93,.001)]
  for z,half in rows:
   width,depth,_=sample_profile([(.15,.06,.025,0),(.28,.082,.026,0),(.86,.050,.019,0),(1.05,.0015,.004,0)],z)
   for x in [-half,0,half]:v.append(right+Vector((x,-depth*(1-abs(x)/width)-.0015,z)))
  faces=[]
  for row in range(len(rows)-1):
   for column in range(2):k=row*3+column;faces.append((k,k+1,k+4,k+3))
  mesh('VanguardFuller',v,faces,'Wrist.R','crystal')
 def extrusion(name,outline,depth,thick,bone,material,origin):
  n=len(outline);v=[]
  for y in [depth,depth+thick]:
   for x,z in outline:v.append(origin+Vector((x,y,z)))
  faces=[tuple(reversed(range(n))),tuple(n+i for i in range(n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
  return mesh(name,v,faces,bone,material)
 blade()
 extrusion('VanguardGuard',[(-.18,.13),(-.14,.18),(-.07,.165),(0,.19),(.07,.165),(.14,.18),(.18,.13),(.13,.12),(.07,.13),(0,.145),(-.07,.13),(-.13,.12)],-.045,.09,'Wrist.R','bronze',right)
 sides=12;v=[]
 for z,r in [(-.15,.026),(-.12,.031),(.12,.031),(.15,.026)]:
  for j in range(sides):a=j*math.tau/sides;v.append(right+Vector((r*math.cos(a),r*math.sin(a),z)))
 faces=[]
 for row in range(3):
  for j in range(sides):faces.append((row*sides+j,row*sides+(j+1)%sides,(row+1)*sides+(j+1)%sides,(row+1)*sides+j))
 faces.extend([tuple(reversed(range(sides))),tuple(3*sides+i for i in range(sides))]);mesh('VanguardWrappedGrip',v,faces,'Wrist.R','wood')
 for z in [-.15,.11]:
  extrusion('VanguardGripCollar',[(-.038,z-.015),(.038,z-.015),(.045,z+.015),(-.045,z+.015)],-.037,.074,'Wrist.R','bronze',right)
 q=Vector((0,0,1)).rotation_difference(Vector((0,-1,0)))
 for o in pieces:
  for vertex in o.data.vertices:vertex.co=right+q@(vertex.co-right)
 join_parts(pieces,'Sword');pieces.clear()
 outline=[(0,-.50),(.23,-.25),(.285,.12),(.19,.39),(0,.50),(-.19,.39),(-.285,.12),(-.23,-.25)]
 def shield_ring(name,outer,inner,material,depth):
  n=len(outline);v=[]
  for factor in [outer,inner]:
   for x,z in outline:
    xx=x*factor;zz=z*factor;y=depth+.09*(xx/.285)**2
    v.append(left+Vector((xx,y,zz)))
  mesh(name,v,[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],'Wrist.L',material)
 extrusion('VanguardShieldBack',outline,-.055,.045,'Wrist.L','wood',left)
 shield_ring('VanguardShieldSteelRim',1.0,.88,'steel',-.075)
 shield_ring('VanguardShieldGoldRim',.89,.835,'bronze',-.080)
 n=len(outline);v=[left+Vector((x*.83,-.10+.085*(x/.285)**2,z*.83)) for x,z in outline]+[left+Vector((0,-.155,0))]
 mesh('VanguardShieldFace',v,[(n,i,(i+1)%n) for i in range(n)],'Wrist.L','jade')
 def face_depth(x,z):
  for i in range(n):
   ax,az=outline[i][0]*.83,outline[i][1]*.83;bx,bz=outline[(i+1)%n][0]*.83,outline[(i+1)%n][1]*.83
   determinant=ax*bz-az*bx
   u=(x*bz-z*bx)/determinant;w=(ax*z-az*x)/determinant
   if u>=-1e-6 and w>=-1e-6 and u+w<=1.000001:
    ya=-.10+.085*(outline[i][0]/.285)**2;yb=-.10+.085*(outline[(i+1)%n][0]/.285)**2
    return -.155*(1-u-w)+ya*u+yb*w
  raise ValueError(('Shield inset outside authored face',x,z))
 def clip_polygon(polygon,triangle):
  output=list(polygon)
  for edge in range(3):
   a=triangle[edge];b=triangle[(edge+1)%3];source=output;output=[]
   if not source:break
   def signed(p):return (b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0])
   previous=source[-1];d0=signed(previous)
   for point in source:
    d1=signed(point)
    if (d1>=-1e-10)!=(d0>=-1e-10):
     t=d0/(d0-d1);output.append((previous[0]+t*(point[0]-previous[0]),previous[1]+t*(point[1]-previous[1])))
    if d1>=-1e-10:output.append(point)
    previous=point;d0=d1
  return output
 for sign in [-1,1]:
  shape=[(sign*.015,.055),(sign*.15,.20),(sign*.17,.25),(sign*.020,.095)]
  vertices=[];faces=[]
  for i in range(n):
   triangle=[(0,0),(outline[i][0]*.83,outline[i][1]*.83),(outline[(i+1)%n][0]*.83,outline[(i+1)%n][1]*.83)]
   polygon=clip_polygon(shape,triangle)
   if len(polygon)<3:continue
   area=sum(polygon[j][0]*polygon[(j+1)%len(polygon)][1]-polygon[(j+1)%len(polygon)][0]*polygon[j][1] for j in range(len(polygon)))
   if abs(area)<1e-12:continue
   if area<0:polygon.reverse()
   start=len(vertices);vertices.extend(left+Vector((x,face_depth(x,z)-.002,z)) for x,z in polygon);faces.append(tuple(start+j for j in range(len(polygon))))
  mesh('VanguardShieldChevron',vertices,faces,'Wrist.L','bronze')
 diamond=[(0,.19),(.065,.045),(0,-.10),(-.065,.045)]
 v=[left+Vector((x,face_depth(x,z)-.002,z)) for x,z in diamond]+[left+Vector((0,face_depth(0,.045)-.045,.045))]
 mesh('VanguardShieldCrystal',v,[(4,i,(i+1)%4) for i in range(4)],'Wrist.L','crystal')
 # Move the back plate ahead of the palm and mount a real rear grip.
 # The old plate occupied the palm's rest position. Grip centre transforms
 # exactly to Middle2.L in rest space; posts bridge the plate-to-grip gap.
 for o in pieces:
  for vertex in o.data.vertices:vertex.co.y-=.070
 materials['shield_grip']=materials['wood'].copy();materials['shield_grip'].name='Weapon_ShieldGrip'
 extrusion('VanguardShieldPalmGrip',[(-.065,-.018),(.065,-.018),(.065,.018),(-.065,.018)],-.047,.024,'Wrist.L','shield_grip',left)
 for sign in [-1,1]:
  x=sign*.065
  extrusion('VanguardShieldGripMount',[(x-.014,-.024),(x+.014,-.024),(x+.014,.024),(x-.014,.024)],-.090,.055,'Wrist.L','bronze',left)
 q=Vector((0,-1,0)).rotation_difference(Vector((0,0,1)))
 for o in pieces:
  for vertex in o.data.vertices:vertex.co=left+q@(vertex.co-left)
 join_parts(pieces,'Shield')
