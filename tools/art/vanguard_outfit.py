"""Original fitted Vanguard outfit; explicit profiles translate the full-body visual target.
Metres / +Z up / -Y forward. Existing body and rig retained; gloves/feet get dedicated atlas regions.
"""
import math,bpy,bmesh,heapq
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import hunter_equipment as E
from profile_sample import sample_profile
from garment_weights import garment_weights
from mesh_audit import audit
FIELDS={}
TORSO_SKIN=None

def surface(name,verts,faces,bone,cell,weights=None,material=None):
 result=audit(verts,faces,epsilon=1e-18)
 assert not(result['invalid_index'] or result['non_finite'] or result['zero_area_triangles']),(name,result)
 return E.mesh(name,verts,faces,bone,cell,weights=weights,mat=material,smooth=True)

def panel(name,outline,bone,cell=2,depth=-.185,camber=.05,thick=.017,trim=True,field=None,clearance=.02):
 centre=Vector((sum(x for x,z in outline)/len(outline),sum(z for x,z in outline)/len(outline)))
 width=max(abs(x) for x,z in outline)+.001;n=len(outline);verts=[]
 def front(x,z):
  if field is not None:
   tree=FIELDS[field]
   for query in [x,x*.6,x*.3]:
    hit,*_=tree.ray_cast(Vector((query,-2,z)),Vector((0,1,0)))
    if hit is not None:return hit.y-clearance+.006*(abs(x)/width)**2
  return depth+camber*(x/width)**2
 for factor,offset in [(1,.008),(.92,0),(1,thick)]:
  for x,z in outline:
   q=centre+(Vector((x,z))-centre)*factor
   verts.append((q.x,front(q.x,q.y)+offset,q.y))
 verts.extend([(centre.x,front(centre.x,centre.y)-.003,centre.y),(centre.x,front(centre.x,centre.y)+thick,centre.y)])
 faces=[]
 for i in range(n):
  j=(i+1)%n;faces.extend([(i,j,n+j,n+i),(n+i,n+j,3*n),(2*n+j,2*n+i,3*n+1),(j,i,2*n+i,2*n+j)])
 skin=(lambda v:TORSO_SKIN(Vector((v.x,-v.y,v.z)))) if field=='back' else TORSO_SKIN if field=='torso' else None
 surface(name,verts,faces,bone,cell,skin)
 if trim:
  strip=[]
  for factor in [.94,1.0]:
   for x,z in outline:
    q=centre+(Vector((x,z))-centre)*factor;strip.append((q.x,front(q.x,q.y)-.001,q.y))
  surface(name+'GoldEdge',strip,[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],bone,3,skin)

def cuff(name,axis0,axis1,rings,bone,cell=2,arc=(-.12*math.pi,1.12*math.pi),sides=16,edge=True):
 a=Vector(axis0);b=Vector(axis1);u=(b-a).normalized();up=Vector((0,0,1));side=u.cross(up).normalized();up=side.cross(u).normalized()
 def point(t,angle,inside=False):
  rx,ry,cy=sample_profile(rings,t);r=.008 if inside else 0
  return a+(b-a)*t+side*((rx-r)*math.cos(angle)+cy)+up*(ry-r)*math.sin(angle)
 verts=[]
 for inside in [False,True]:
  for t,*_ in rings:
   for j in range(sides):verts.append(point(t,arc[0]+(arc[1]-arc[0])*j/(sides-1),inside))
 count=len(rings)*sides;faces=[]
 for row in range(len(rings)-1):
  for j in range(sides-1):
   k=row*sides+j;faces.extend([(k,k+1,k+1+sides,k+sides),(k+count,k+sides+count,k+sides+1+count,k+1+count)])
  for j in [0,sides-1]:
   k=row*sides+j;faces.append((k,k+sides,k+sides+count,k+count))
 for row in [0,len(rings)-1]:
  for j in range(sides-1):k=row*sides+j;faces.append((k,k+count,k+1+count,k+1))
 surface(name,verts,faces,bone,cell)
 if edge:
  for t in [rings[0][0]+.01,rings[-1][0]-.04]:
   vs=[]
   for offset in [0,.025]:
    for j in range(sides):
     angle=arc[0]+(arc[1]-arc[0])*j/(sides-1);v=point(t+offset,angle);v+=(v-(a+(b-a)*(t+offset))).normalized()*.0015;vs.append(v)
   surface(name+'Rim',vs,[(j,j+1,j+1+sides,j+sides) for j in range(sides-1)],bone,3)

def coat_panel(name,angle,side):
 columns=9;profiles=[(1.085,.175,.15),(1.0,.185,.16),(.88,.22,.18),(.74,.26,.205),(.61,.29,.225),(.49,.31,.235)]
 verts=[];half=.45
 def vertex(row,col,inside):
  z,rx,ry=profiles[row];t=col/(columns-1);a=angle-half+half*2*t
  z+=.075*(t if angle<0 else 1-t)*(row/(len(profiles)-1))**3
  inset=.004 if inside else 0
  return Vector(((rx-inset)*math.cos(a),-.04+(ry-inset)*math.sin(a),z))
 for inside in [False,True]:
  for row in range(len(profiles)):
   for col in range(columns):verts.append(vertex(row,col,inside))
 count=len(profiles)*columns;faces=[]
 for row in range(len(profiles)-1):
  for col in range(columns-1):
   k=row*columns+col;faces.extend([(k,k+1,k+columns+1,k+columns),(k+count,k+columns+count,k+columns+1+count,k+1+count)])
  for col in [0,columns-1]:k=row*columns+col;faces.append((k,k+columns,k+columns+count,k+count))
 for row in [0,len(profiles)-1]:
  for col in range(columns-1):k=row*columns+col;faces.append((k,k+count,k+count+1,k+1))
 def weights(v):
  root,leg=garment_weights(v.z,profiles[0][0],profiles[-1][0],.58);return {'Body':root,'UpperLeg.'+side:leg}
 surface(name,verts,faces,'Body',0,weights)
 # Edge strips carry the exact same skin field as their coat, including the shaped hem.
 for column in [0,columns-1]:
  vs=[]
  for row in range(len(profiles)):
   for c in [column,column+(.20 if column==0 else -.20)]:
    v=vertex(row,c,False);v+=Vector((v.x,v.y+.04,0)).normalized()*.0015;vs.append(v)
  surface(name+'Edge',vs,[(i*2,i*2+1,i*2+3,i*2+2) for i in range(len(profiles)-1)],'Body',3,weights)
 vs=[]
 for col in range(columns):
  for row in [len(profiles)-1,len(profiles)-1-.17]:
   lo=int(row);hi=min(len(profiles)-1,lo+1);v=vertex(lo,col,False).lerp(vertex(hi,col,False),row-lo)
   v+=Vector((v.x,v.y+.04,0)).normalized()*.0015;vs.append(v)
 surface(name+'Hem',vs,[(i*2,i*2+2,i*2+3,i*2+1) for i in range(columns-1)],'Body',3,weights)

def atlas_faces(obj,material_name,select,cell_for_face):
 mat=E.ATLAS.copy();mat.name=material_name;obj.data.materials.append(mat);index=len(obj.data.materials)-1
 uv=obj.data.uv_layers.active or obj.data.uv_layers.new(name='UVMap')
 for face in obj.data.polygons:
  if not select(face):continue
  face.material_index=index;cell=cell_for_face(face)
  # Constant inset swatch coordinates retain physically correct leather/ivory without changing geometry.
  for loop in face.loop_indices:uv.data[loop].uv=((cell%4*128+64)/512,1-(cell//4*128+64)/256)

def source_field(obj,sign=0,allowed=None):
 ev=obj.evaluated_get(bpy.context.evaluated_depsgraph_get());data=ev.to_mesh();samples=[]
 for index,vertex in enumerate(data.vertices):
  point=ev.matrix_world@vertex.co
  if sign and point.x*sign<=0:continue
  original=obj.data.vertices[index];weights={obj.vertex_groups[g.group].name:g.weight for g in original.groups if g.weight>0 and (allowed is None or obj.vertex_groups[g.group].name in allowed)}
  if not weights:continue
  total=sum(weights.values());weights={name:value/total for name,value in weights.items()}
  samples.append((point.copy(),weights))
 ev.to_mesh_clear()
 def field(v):
  nearest=heapq.nsmallest(4,samples,key=lambda s:(s[0]-v).length_squared)
  if (nearest[0][0]-v).length_squared<1e-12:return nearest[0][1].copy()
  result={};total=0
  for point,weights in nearest:
   factor=1/max((point-v).length_squared,1e-12);total+=factor
   for name,value in weights.items():result[name]=result.get(name,0)+factor*value
  scale=sum(result.values());return {name:value/scale for name,value in result.items() if value>0}
 return field

def merge(parts,name):
 bpy.ops.object.select_all(action='DESELECT')
 for obj in parts:obj.select_set(True);E.PARTS.remove(obj)
 bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();parts[0].name=name;return parts[0]

def lower_body(arm,prefix="Vanguard",cloth_cell=0,leg_rings=None,centre_taper=0.0,waist_anchor=False):
 old_legs=bpy.data.objects['Medieval_Legs'];old_feet=bpy.data.objects['Medieval_Feet']
 fields={(side,kind):source_field(obj,sign) for side,sign in [('L',1),('R',-1)] for kind,obj in [('leg',old_legs),('foot',old_feet)]}
 old_legs.name='Legacy'+prefix+'Legs';old_feet.name='Legacy'+prefix+'Feet'
 cloth=E.ATLAS.copy();cloth.name='Craft_'+prefix+'ClothAtlas';boots=E.ATLAS.copy();boots.name='Craft_'+prefix+'BootAtlas'
 legs=[];feet=[]
 def loft(name,rings,x,weights,cell,material):
  sides=20;verts=[]
  for z,rx,ry,cy in rings:
   for i in range(sides):
    a=i*math.tau/sides;cx=x
    if material is cloth and centre_taper>0:cx-=math.copysign(centre_taper*max(0,min(1,(z-.7)/.375)),x)
    px=cx+rx*math.cos(a);py=cy+ry*math.sin(a);height=z
    if material is boots:
     # Rounded toe/heel rocker follows the unchanged walking contact arc.
     # Keep the midsole grounded instead of lifting the whole boot.
     toe=max(0,(-py-.17)/.131);heel=max(0,(py-.015)/.046)
     height+=(.028*toe*toe+.012*heel*heel)*max(0,1-z/.12)
    verts.append((px,py,height))
  faces=[]
  for row in range(len(rings)-1):
   for i in range(sides):faces.append((row*sides+i,row*sides+(i+1)%sides,(row+1)*sides+(i+1)%sides,(row+1)*sides+i))
  faces.extend([tuple(reversed(range(sides))),tuple((len(rings)-1)*sides+i for i in range(sides))])
  return surface(name,verts,faces,'Body',cell,weights,material)
 for side,sign in [('L',1),('R',-1)]:
  x=sign*.097
  profile=leg_rings if leg_rings is not None else [(.52,.065,.076,-.085),(.64,.075,.090,-.08),(.82,.084,.100,-.065),(.97,.094,.11,-.045),(1.075,.104,.12,-.04)]
  original_weights=fields[side,'leg']
  def leg_weights(v,field=original_weights):
   weights=field(v)
   if waist_anchor:
    t=max(0,min(1,(v.z-.95)/.105));t=t*t*(3-2*t)
    weights={name:value*(1-t) for name,value in weights.items()}
    weights['Body']=weights.get('Body',0)+t
   return weights
  legs.append(loft(prefix+'FittedLeg'+side,profile,x,leg_weights if waist_anchor else original_weights,cloth_cell,cloth))
  feet.append(loft(prefix+'Sole'+side,[(.006,.067,.174,-.12),(.018,.076,.181,-.12),(.052,.076,.180,-.12),(.066,.068,.171,-.12)],x,fields[side,'foot'],1,boots))
  feet.append(loft(prefix+'Boot'+side,[(.054,.066,.166,-.12),(.105,.070,.165,-.12),(.17,.062,.123,-.09),(.24,.061,.091,-.07),(.42,.060,.080,-.08),(.55,.066,.078,-.085)],x,fields[side,'foot'],1,boots))
 new_legs=merge(legs,'Medieval_Legs');new_feet=merge(feet,'Medieval_Feet')
 bpy.data.objects.remove(old_legs,do_unlink=True);bpy.data.objects.remove(old_feet,do_unlink=True)
 vertices=[];faces=[]
 for obj in [new_legs,new_feet]:
  start=len(vertices);vertices.extend(tuple(v.co) for v in obj.data.vertices);faces.extend(tuple(start+i for i in face.vertices) for face in obj.data.polygons)
 FIELDS['leg']=BVHTree.FromPolygons(vertices,faces)
 return new_legs,new_feet

def build(arm,rest):
 global TORSO_SKIN
 body=bpy.data.objects['Medieval_Body'];ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());data=ev.to_mesh()
 FIELDS['torso']=BVHTree.FromPolygons([tuple(ev.matrix_world@v.co) for v in data.vertices],[tuple(f.vertices) for f in data.polygons])
 FIELDS['back']=BVHTree.FromPolygons([(v.x,-v.y,v.z) for v in [ev.matrix_world@v.co for v in data.vertices]],[tuple(f.vertices) for f in data.polygons]);ev.to_mesh_clear()
 TORSO_SKIN=source_field(body,allowed={'Body','Hips','Abdomen','Torso','Chest','Neck'})
 lower_body(arm)
 panel('VanguardCuirassBase',[(-.10,1.105),(.10,1.105),(.175,1.35),(.14,1.46),(0,1.49),(-.14,1.46),(-.175,1.35)],'Chest',field='torso',clearance=.012)
 for side,sign in [('L',1),('R',-1)]:
  shoulder=rest['UpperArm.'+side].translation
  for layer in range(3 if side=='L' else 2):
   start=.01+layer*.057;end=start+.115
   radius=(.152 if side=='L' else .126)-layer*.013
   a=shoulder+Vector((sign*start,0,0));b=shoulder+Vector((sign*end,0,0))
   cuff('VanguardPauldron'+side+str(layer),a,b,[(0,radius*.77,radius*.77,0),(.15,radius,radius,0),(.78,radius*.96,radius*.96,0),(1,radius*.75,radius*.75,0)],'UpperArm.'+side)
  a=rest['LowerArm.'+side].translation;b=rest['Wrist.'+side].translation
  cuff('VanguardBracer'+side,a,b,[(.15,.070,.074,0),(.35,.077,.081,0),(.84,.061,.065,0),(.96,.052,.057,0)],'LowerArm.'+side,arc=(-.22*math.pi,1.22*math.pi))
  x=sign*.097
  panel('VanguardKnee'+side,[(x-.062,.50),(x+.062,.50),(x+.077,.57),(x,.65),(x-.077,.57)],'LowerLeg.'+side,depth=-.167,camber=.015,field='leg',clearance=.018)
  panel('VanguardGreave'+side,[(x-.047,.13),(x+.047,.13),(x+.065,.44),(x+.047,.50),(x-.060,.47)],'LowerLeg.'+side,depth=-.16,camber=.012,field='leg',clearance=.018)
 for sign in [-1,1]:
  panel('VanguardBreast',[(0,1.295),(sign*.145,1.265),(sign*.19,1.38),(sign*.16,1.46),(sign*.055,1.43)],'Chest',depth=-.19,camber=.055,field='torso',clearance=.032)
  panel('VanguardWaist',[(sign*.014,1.10),(sign*.105,1.11),(sign*.14,1.27),(sign*.025,1.30)],'Chest',depth=-.181,camber=.035,field='torso',clearance=.022)
  panel('VanguardCollar',[(sign*.055,1.46),(sign*.095,1.48),(sign*.100,1.61),(sign*.063,1.62)],'Neck',4,depth=-.058,camber=.015,thick=.012)
 panel('VanguardSternum',[(-.025,1.20),(0,1.17),(.025,1.20),(.033,1.405),(0,1.44),(-.033,1.405)],'Chest',4,depth=-.206,camber=.004,thick=.01,field='torso',clearance=.044)
 # A neutral aether core is set into the armour; the surrounding bezel follows body-family trim.
 diamond=[(0,1.49),(.027,1.445),(0,1.40),(-.027,1.445)];vertices=[]
 for scale,clearance in [(1.3,.032),(1,.048)]:
  for x,z in diamond:
   xx=x*scale;zz=1.445+(z-1.445)*scale;hit,*_=FIELDS['torso'].ray_cast(Vector((xx,-2,zz)),Vector((0,1,0)))
   vertices.append((xx,(hit.y if hit is not None else -.15)-clearance,zz))
 surface('VanguardAetherBezel',vertices,[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],'Chest',3)
 core_material=bpy.data.materials['Weapon_Aether'].copy();core_material.name='Vanguard_AetherCore'
 core_vertices=[vertices[i+4] for i in range(4)];hit,*_=FIELDS['torso'].ray_cast(Vector((0,-2,1.445)),Vector((0,1,0)))
 core_vertices.append((0,hit.y-.075,1.445))
 core=surface('VanguardAetherCore',core_vertices,[(4,i,(i+1)%4) for i in range(4)],'Chest',4,material=core_material);E.PARTS.remove(core)
 before=set(E.PARTS)
 panel('VanguardBackCuirass',[(-.10,1.19),(.10,1.19),(.17,1.39),(.125,1.48),(0,1.46),(-.125,1.48),(-.17,1.39)],'Chest',field='back',clearance=.020,depth=-.12,camber=.035)
 for obj in set(E.PARTS)-before:
  for vertex in obj.data.vertices:vertex.co.y=-vertex.co.y
  bm=bmesh.new();bm.from_mesh(obj.data);bmesh.ops.reverse_faces(bm,faces=list(bm.faces));bm.to_mesh(obj.data);bm.free();obj.data.update()
 E.band('VanguardBelt',1.065,.184,.16,.075,'Body',1)
 for side,angles in [('L',[-.62,.62]),('R',[-math.pi+.62,math.pi-.62])]:
  for index,angle in enumerate(angles):coat_panel('VanguardCoat'+side+str(index),angle,side)
 E.pouch('VanguardPouchL',-.14,1.04);E.pouch('VanguardPouchR',.14,1.04)
 body=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.name=='Medieval_Body')
 hand_prefixes=('Wrist.','Index','Middle','Ring','Pinky','Thumb')
 def gloved(face):
  if body.data.materials[face.material_index].name!='Skin':return False
  for index in face.vertices:
   v=body.data.vertices[index]
   if sum(g.weight for g in v.groups if body.vertex_groups[g.group].name.startswith(hand_prefixes))<.65:return False
  return True
 atlas_faces(body,'Craft_GloveAtlas',gloved,lambda f:1)
