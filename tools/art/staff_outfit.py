"""Original Aether Staff tailored outfit, measured from staff-body-v1 development target.
Blender metres, +Z up/-Y facing; original head/body/rig retained, lower garments replaced.
"""
import math,bpy,bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import hunter_equipment as E
import vanguard_outfit as V
from garment_weights import garment_weights
LEG_FIELDS={}

def tail(name,angle,side):
 columns=11
 profiles=[(1.075,.164,.136),(1.0,.184,.164),(.89,.219,.182),(.76,.255,.202),(.63,.281,.220),(.49,.306,.237),(.40,.320,.245)]
 half=.64
 def point(row,t,inset=0):
  z,rx,ry=profiles[row];a=angle-half+2*half*t
  # Shorter leading corners and deeper back inset make a layered hem rather than a tube.
  z+=.075*(.5+.5*math.cos(t*math.pi))*pow(row/(len(profiles)-1),3)
  return Vector(((rx-inset)*math.cos(a),-.04+(ry-inset)*math.sin(a),z))
 def weights(v):
  # Transfer actual trouser deformation instead of leaving most of a moving thigh behind a Body-fixed tail.
  return LEG_FIELDS[side](Vector((.09 if side=='L' else -.09,-.075,max(.52,min(1.075,v.z)))))
 vertices=[point(row,col/(columns-1),inset) for inset in [0,.004] for row in range(len(profiles)) for col in range(columns)]
 count=len(profiles)*columns;faces=[]
 for row in range(len(profiles)-1):
  for col in range(columns-1):
   k=row*columns+col;faces.extend([(k,k+1,k+columns+1,k+columns),(k+count,k+columns+count,k+columns+1+count,k+1+count)])
 for row in range(len(profiles)-1):
  for col in [0,columns-1]:
   k=row*columns+col;faces.append((k,k+columns,k+columns+count,k+count))
 for row in [0,len(profiles)-1]:
  for col in range(columns-1):
   k=row*columns+col;faces.append((k,k+count,k+1+count,k+1))
 V.surface(name,vertices,faces,'Body',0,weights)
 # Linen applique follows the exact skinned cloth, with a 1.8mm sewn-on layer.
 stripe=[]
 for row in range(len(profiles)):
  for t in [.13,.26]:
   p=point(row,t);p+=Vector((p.x,p.y+.04,0)).normalized()*.0018;stripe.append(p)
 V.surface(name+'LinenInset',stripe,[(i*2,i*2+1,i*2+3,i*2+2) for i in range(len(profiles)-1)],'Body',7,weights)
 for edge in [0.0,1.0]:
  trim=[]
  for row in range(len(profiles)):
   for t in [edge,edge+(.018 if edge==0 else -.018)]:
    p=point(row,t);p+=Vector((p.x,p.y+.04,0)).normalized()*.0025;trim.append(p)
  V.surface(name+'Edge'+str(edge),trim,[(i*2,i*2+1,i*2+3,i*2+2) for i in range(len(profiles)-1)],'Body',3,weights)
 hem=[]
 for row_delta in [0,.022]:
  for col in range(columns):
   p=point(len(profiles)-1,col/(columns-1));p.z+=row_delta;p+=Vector((p.x,p.y+.04,0)).normalized()*.0025;hem.append(p)
 V.surface(name+'Hem',hem,[(i,i+1,i+1+columns,i+columns) for i in range(columns-1)],'Body',3,weights)

def collar():
 sides=17;vertices=[]
 for inset in [0,.009]:
  for z,rx,ry in [(1.47,.096,.087),(1.53,.101,.091),(1.615,.108,.096)]:
   for j in range(sides):
    a=-math.pi*.25+math.pi*1.5*j/(sides-1)
    vertices.append(((rx-inset)*math.cos(a),-.025+(ry-inset)*math.sin(a),z))
 count=sides*3;faces=[]
 for row in range(2):
  for j in range(sides-1):
   k=row*sides+j;faces.extend([(k,k+1,k+sides+1,k+sides),(k+count,k+sides+count,k+sides+1+count,k+1+count)])
  for j in [0,sides-1]:
   k=row*sides+j;faces.append((k,k+sides,k+sides+count,k+count))
 for row in [0,2]:
  for j in range(sides-1):k=row*sides+j;faces.append((k,k+count,k+1+count,k+1))
 V.surface('StaffOpenHighCollar',vertices,faces,'Neck',0)
 trim=[]
 for height in [1.602,1.615]:
  for j in range(sides):
   a=-math.pi*.25+math.pi*1.5*j/(sides-1)
   trim.append((.109*math.cos(a),-.025+.097*math.sin(a),height))
 V.surface('StaffCollarRim',trim,[(j,j+1,j+1+sides,j+sides) for j in range(sides-1)],'Neck',3)

def tunic_body(weights):
 rings=[(1.045,.160,.132),(1.12,.156,.129),(1.30,.174,.137),(1.39,.177,.133),(1.45,.142,.113),(1.485,.091,.079)]
 sides=24;vertices=[]
 for z,rx,ry in rings:
  for j in range(sides):
   angle=math.tau*j/sides;cy=-.04 if z<1.13 else -.025;vertices.append((rx*math.cos(angle),cy+ry*math.sin(angle),z))
 faces=[]
 for row in range(len(rings)-1):
  for j in range(sides):faces.append((row*sides+j,row*sides+(j+1)%sides,(row+1)*sides+(j+1)%sides,(row+1)*sides+j))
 # Open neck/waist edges terminate inside the collar and fitted sash; no full dark chest plate remains beneath.
 return V.surface('StaffContinuousTunic',vertices,faces,'Chest',0,weights)

def sleeve(name,a,b,bone,radius):
 a=Vector(a);b=Vector(b);axis=(b-a).normalized();side=axis.cross(Vector((0,0,1))).normalized();up=side.cross(axis).normalized();sides=16
 profiles=[(-.025,radius*.92),(.16,radius),(.68,radius*.90),(1.025,radius*.76)]
 vertices=[]
 for t,r in profiles:
  for j in range(sides):
   angle=math.tau*j/sides;vertices.append(a+(b-a)*t+side*(r*math.cos(angle))+up*(r*math.sin(angle)))
 faces=[]
 for row in range(len(profiles)-1):
  for j in range(sides):faces.append((row*sides+j,row*sides+(j+1)%sides,(row+1)*sides+(j+1)%sides,(row+1)*sides+j))
 faces.extend([tuple(reversed(range(sides))),tuple(3*sides+j for j in range(sides))])
 V.surface(name,vertices,faces,bone,0)

def closed_band(name,z,rx,ry,height,cell):
 sides=20;vertices=[]
 for scale,dz in [(1,-height*.5),(1,height*.5),(.96,height*.5),(.96,-height*.5)]:
  for j in range(sides):
   angle=math.tau*j/sides;vertices.append((rx*scale*math.cos(angle),-.04+ry*scale*math.sin(angle),z+dz))
 faces=[]
 for row in range(4):
  for j in range(sides):faces.append((row*sides+j,row*sides+(j+1)%sides,((row+1)%4)*sides+(j+1)%sides,((row+1)%4)*sides+j))
 V.surface(name,vertices,faces,'Body',cell)

def build(arm,rest):
 body=bpy.data.objects['Medieval_Body'];ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());data=ev.to_mesh()
 points=[ev.matrix_world@v.co for v in data.vertices];faces=[tuple(f.vertices) for f in data.polygons]
 V.FIELDS['torso']=BVHTree.FromPolygons(points,faces)
 V.FIELDS['back']=BVHTree.FromPolygons([(p.x,-p.y,p.z) for p in points],faces);ev.to_mesh_clear()
 V.TORSO_SKIN=V.source_field(body,allowed={'Body','Hips','Abdomen','Torso','Chest','Neck'})
 # Retain only the original exposed hand/skin faces; the legacy angular torso/arm armour is deliberately replaced.
 bm=bmesh.new();bm.from_mesh(body.data)
 remove=[f for f in bm.faces if body.data.materials[f.material_index].name!='Skin']
 bmesh.ops.delete(bm,geom=remove,context='FACES');loose=[v for v in bm.verts if not v.link_faces]
 if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
 bm.to_mesh(body.data);bm.free();body.data.update()
 tunic=tunic_body(V.TORSO_SKIN)
 V.FIELDS['torso']=BVHTree.FromPolygons([tuple(v.co) for v in tunic.data.vertices],[tuple(f.vertices) for f in tunic.data.polygons])
 V.FIELDS['back']=BVHTree.FromPolygons([(v.co.x,-v.co.y,v.co.z) for v in tunic.data.vertices],[tuple(f.vertices) for f in tunic.data.polygons])
 legs,_=V.lower_body(arm,prefix='Staff',cloth_cell=5,leg_rings=[(.52,.065,.076,-.085),(.64,.068,.080,-.08),(.82,.068,.083,-.065),(.97,.072,.095,-.045),(1.075,.076,.100,-.04)],centre_taper=.018,waist_anchor=True)
 for side,sign in [('L',1),('R',-1)]:LEG_FIELDS[side]=V.source_field(legs,sign)
 V.panel('StaffCrossedPlacket',[(-.11,1.16),(.11,1.32),(.125,1.43),(.05,1.46),(-.135,1.30)],'Chest',0,field='torso',clearance=.025,thick=.01)
 before=set(E.PARTS)
 V.panel('StaffBackYoke',[(-.14,1.39),(0,1.34),(.14,1.39),(.13,1.47),(0,1.45),(-.13,1.47)],'Chest',2,field='back',clearance=.029,thick=.012)
 V.panel('StaffBackSpine',[(-.006,1.13),(.006,1.13),(.008,1.37),(-.008,1.37)],'Chest',3,field='back',clearance=.026,thick=.004,trim=False)
 for obj in set(E.PARTS)-before:
  for v in obj.data.vertices:v.co.y=-v.co.y
  bm=bmesh.new();bm.from_mesh(obj.data);bmesh.ops.reverse_faces(bm,faces=list(bm.faces));bm.to_mesh(obj.data);bm.free();obj.data.update()
 for side,sign in [('L',1),('R',-1)]:
  shoulder=rest['UpperArm.'+side].translation;elbow=rest['LowerArm.'+side].translation;wrist=rest['Wrist.'+side].translation
  sleeve('StaffUpperSleeve'+side,shoulder,elbow,'UpperArm.'+side,.090)
  sleeve('StaffForeSleeve'+side,elbow,wrist,'LowerArm.'+side,.070)
  for layer in range(2):
   a=shoulder+Vector((sign*(.005+layer*.075),0,0));b=shoulder+Vector((sign*(.15+layer*.065),0,0));radius=.151-layer*.019
   V.cuff('StaffLayeredMantle'+side+str(layer),a,b,[(0,radius*.75,radius*.8,0),(.2,radius,radius,0),(.72,radius*.78,radius*.80,0),(1,radius*.22,radius*.25,0)],'UpperArm.'+side,2,arc=(-.16*math.pi,1.16*math.pi),sides=15)
  V.cuff('StaffLeatherBracer'+side,elbow,wrist,[(.45,.072,.076,0),(.7,.066,.071,0),(.96,.054,.060,0)],'LowerArm.'+side,1,arc=(-.2*math.pi,1.2*math.pi),sides=14)
  x=sign*.097
  V.panel('StaffBootIvoryInsert'+side,[(x-.039,.26),(x+.039,.26),(x+.055,.48),(x,.53),(x-.049,.48)],'LowerLeg.'+side,2,field='leg',clearance=.014,thick=.01)
 for side,angles in [('L',[-.72,.72]),('R',[-math.pi+.72,math.pi-.72])]:
  for i,angle in enumerate(angles):tail('StaffTail'+side+str(i),angle,side)
 closed_band('StaffLeatherSash',1.065,.168,.140,.075,1)
 closed_band('StaffLinenSash',1.095,.169,.141,.032,7)
 E.pouch('StaffPracticalPouch',-.15,1.04)
 collar()
 def glove(face):
  return body.data.materials[face.material_index].name=='Skin' and all(sum(g.weight for g in body.data.vertices[v].groups if body.vertex_groups[g.group].name.startswith(('Wrist.','Index','Middle','Ring','Pinky','Thumb')))>=.65 for v in face.vertices)
 V.atlas_faces(body,'Craft_GloveAtlas',glove,lambda face:1)
