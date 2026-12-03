"""Hand-authored polygon armour and split garments over the recorded humanoid rig.
Explicit profiles define kit identity; shared surface/skin utilities keep variants coherent.
Blender metres, facing -Y, Z up. No runtime cloth or unlicensed source artwork.
"""
import math,bpy,bmesh
from pathlib import Path
from mathutils import Vector
from garment_weights import garment_weights
ROOT=Path(__file__).resolve().parents[2]
ARM=None
REST={}
PARTS=[]
ATLAS=None
GEM=None
ROLE=''

def atlas_material():
 m=bpy.data.materials.new('Craft_EquipmentAtlas');m.use_nodes=True
 nodes=m.node_tree.nodes;p=nodes.get('Principled BSDF')
 colour=nodes.new('ShaderNodeTexImage');colour.image=bpy.data.images.load(str(ROOT/'game/assets/textures/equipment/equipment_albedo.png'),check_existing=True)
 orm=nodes.new('ShaderNodeTexImage');orm.image=bpy.data.images.load(str(ROOT/'game/assets/textures/equipment/equipment_orm.png'),check_existing=True);orm.image.colorspace_settings.name='Non-Color'
 separate=nodes.new('ShaderNodeSeparateColor');m.node_tree.links.new(orm.outputs['Color'],separate.inputs['Color'])
 m.node_tree.links.new(colour.outputs['Color'],p.inputs['Base Color'])
 m.node_tree.links.new(separate.outputs['Green'],p.inputs['Roughness'])
 m.node_tree.links.new(separate.outputs['Blue'],p.inputs['Metallic'])
 p.inputs['Metallic'].default_value=1;p.inputs['Roughness'].default_value=1
 return m

def mesh(name,verts,faces,bone,cell,weights=None,mat=None):
 data=bpy.data.meshes.new(name);data.from_pydata(verts,[],faces);data.update()
 bm=bmesh.new();bm.from_mesh(data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(data);bm.free()
 o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o)
 data.materials.append(mat or ATLAS)
 # Face-local planar projection in real metre coordinates. 4-pixel inset avoids neighbour bleed.
 uv=data.uv_layers.new(name='UVMap')
 lo=Vector(tuple(min(v.co[i] for v in data.vertices) for i in range(3)))
 hi=Vector(tuple(max(v.co[i] for v in data.vertices) for i in range(3)))
 for face in data.polygons:
  axis=max(range(3),key=lambda i:abs(face.normal[i]));axes=[i for i in range(3) if i!=axis]
  for li in face.loop_indices:
   v=data.vertices[data.loops[li].vertex_index].co
   uvs=[max(0,min(1,(v[i]-lo[i])/max(.0001,hi[i]-lo[i]))) for i in axes]
   # Image top-to-bottom cell coordinates mapped to glTF bottom-to-top UV convention.
   uv.data[li].uv=((cell%4*128+5+uvs[0]*118)/512,1-(cell//4*128+5+uvs[1]*118)/256)
 groups={}
 for i,v in enumerate(data.vertices):
  distribution=weights(v.co) if weights else {bone:1.0}
  for joint,value in distribution.items():
   if value<=0:continue
   if joint not in groups:groups[joint]=o.vertex_groups.new(name=joint)
   groups[joint].add([i],float(value),'REPLACE')
 mod=o.modifiers.new('EquipmentRig','ARMATURE');mod.object=ARM
 o.parent=ARM;o.matrix_parent_inverse=ARM.matrix_world.inverted()
 PARTS.append(o)
 return o

def plate(name,outline,y,bone,cell=2,camber=.018,thickness=.022):
 # A chamfered outline, inset front ring and broad centre plane: no sphere/box stand-ins.
 c=Vector((sum(p[0] for p in outline)/len(outline),sum(p[1] for p in outline)/len(outline)))
 n=len(outline);verts=[]
 for factor,depth in [(1,y+.008),(.89,y),(1,y+thickness)]:
  for x,z in outline:
   q=c+(Vector((x,z))-c)*factor
   verts.append((q.x,depth+camber*((q.x-c.x)/max(.01,max(abs(p[0]-c.x) for p in outline)))**2,q.y))
 verts.extend([(c.x,y-.004,c.y),(c.x,y+thickness,c.y)])
 faces=[]
 for i in range(n):
  j=(i+1)%n
  faces.extend([(i,j,n+j,n+i),(n+i,n+j,3*n),(2*n+j,2*n+i,3*n+1),(j,i,2*n+i,2*n+j)])
 return mesh(name,verts,faces,bone,cell)

def strip(name,points,width,bone,cell=3):
 # Narrow raised trim following an explicitly authored curve in XZ.
 verts=[]
 for i,p in enumerate(points):
  p=Vector(p);t=Vector(points[min(i+1,len(points)-1)])-Vector(points[max(i-1,0)])
  side=Vector((-t.z,0,t.x)).normalized()*width*.5
  verts.extend([p-side,p+side])
 faces=[(i*2+2,i*2+3,i*2+1,i*2) for i in range(len(points)-1)]
 return mesh(name,verts,faces,bone,cell)

def band(name,z,rx,ry,height,bone,cell=1,center=(0,-.04)):
 verts=[];sides=20
 for dz,scale in [(-height*.5,1),(height*.5,1)]:
  for i in range(sides):
   a=i*math.tau/sides;verts.append((center[0]+rx*math.cos(a),center[1]+ry*math.sin(a),z+dz))
 faces=[(i,(i+1)%sides,(i+1)%sides+sides,i+sides) for i in range(sides)]
 return mesh(name,verts,faces,bone,cell)

def garment(name,angle,half_angle,rings,side,cell,leg_max=.65):
 # Open, split coat panel with interior faces, enough horizontal rings to blend over the hips.
 # Each profile ring is (z, elliptical_radius_x, elliptical_radius_y).
 columns=7;verts=[]
 for inside in [False,True]:
  for z,rx,ry in rings:
   for col in range(columns):
    a=angle-half_angle+half_angle*2*col/(columns-1)
    inset=.004 if inside else 0
    pleat=1+.028*math.cos(col/(columns-1)*math.tau*2)
    verts.append(((rx-inset)*math.cos(a)*pleat,-.04+(ry-inset)*math.sin(a)*pleat,z))
 count=len(rings)*columns;faces=[]
 for row in range(len(rings)-1):
  for col in range(columns-1):
   a=row*columns+col;b=a+columns
   faces.extend([(a,a+1,b+1,b),(a+count,b+count,b+1+count,a+1+count)])
 for row in range(len(rings)-1):
  for col in [0,columns-1]:
   a=row*columns+col;b=a+columns;faces.append((a,b,b+count,a+count))
 for row in [0,len(rings)-1]:
  for col in range(columns-1):
   a=row*columns+col;faces.append((a,a+count,a+1+count,a+1))
 def weights(v):
  root,leg=garment_weights(v.z,rings[0][0],rings[-1][0],leg_max)
  return {'Body':root,'UpperLeg.'+side:leg}
 return mesh(name,verts,faces,'Body',cell,weights)

def pouch(name,x,z,side=1):
 plate(name,[(x-.055,z-.07),(x+.055,z-.07),(x+.06,z+.04),(x+.035,z+.075),(x-.055,z+.06)],-.205,'Body',1,0,.065)
 strip(name+'Stitch',[(x-.04,-.21,z+.035),(x+.025,-.21,z+.035),(x+.04,-.21,z+.015)],.008,'Body',7)
 plate(name+'Buckle',[(x-.012,z-.005),(x+.012,z-.005),(x+.012,z+.022),(x-.012,z+.022)],-.216,'Body',3,0,.006)

def shoulder(side,heavy=False):
 # Rings follow the T-pose arm axis; the cap wraps over the joint instead of turning into a flat wing.
 sign=1 if side=='L' else -1
 layers=3 if heavy else 2
 for layer in range(layers):
  start=.075+layer*.052
  radius=(.137 if heavy else .112)-layer*.012
  profiles=[(start,.70),(start+.025,1),(start+.065,.94),(start+.088,.76)]
  columns=11;verts=[]
  for inside in [False,True]:
   for x,scale in profiles:
    for col in range(columns):
     angle=-.12*math.pi+1.24*math.pi*col/(columns-1)
     r=radius*scale-(.012 if inside else 0)
     verts.append((sign*x,-.06+r*math.cos(angle),1.4432+r*math.sin(angle)))
  count=len(profiles)*columns;faces=[]
  for row in range(len(profiles)-1):
   for col in range(columns-1):
    a=row*columns+col;b=a+columns
    faces.extend([(a,a+1,b+1,b),(a+count,b+count,b+1+count,a+1+count)])
  for row in range(len(profiles)-1):
   for col in [0,columns-1]:
    a=row*columns+col;b=a+columns;faces.append((a,b,b+count,a+count))
  for row in [0,len(profiles)-1]:
   for col in range(columns-1):
    a=row*columns+col;faces.append((a,a+count,a+1+count,a+1))
  mesh('WrappedPauldron_'+side+str(layer),verts,faces,'UpperArm.'+side,2 if layer%2==0 else 4)

def build(role,arm,rest):
 global ARM,REST,PARTS,ATLAS,GEM,ROLE
 ARM=arm;REST=rest;PARTS=[];ROLE=role
 for o in list(bpy.context.scene.objects):
  if o.type=='MESH' and (o.name in ['Aether_hunter','Aether_Marksman_Costume'] or o.name.startswith('Craft_Equipment_')):bpy.data.objects.remove(o,do_unlink=True)
 ATLAS=atlas_material()
 # Fitted torso plate and belt share one texture/material despite different material families.
 if role=='sword_and_shield':
  shoulder('L',True);shoulder('R',False)
  plate('VanguardCuirass',[(-.105,1.09),(.105,1.09),(.175,1.34),(.15,1.45),(0,1.49),(-.15,1.45),(-.175,1.34)],-.177,'Chest',2,.025,.025)
  strip('CuirassKeel',[(0,-.195,1.10),(0,-.197,1.31),(0,-.186,1.46)],.026,'Chest')
  strip('CuirassChevron',[(-.13,-.184,1.40),(0,-.201,1.31),(.13,-.184,1.40)],.015,'Chest')
  band('VanguardBelt',1.065,.18,.155,.085,'Body',1)
  for side,angle in [('L',.72),('R',math.pi-.72)]:garment('VanguardShortTail_'+side,angle,.5,[(1.08,.18,.16),(.96,.21,.17),(.82,.23,.19),(.65,.25,.20)],side,0,.45)
  for x in [-.085,.085]:
   plate('HipTasset',[(x-.065,.86),(x+.065,.86),(x+.085,1.035),(x-.075,1.035)],-.192,'UpperLeg.L' if x>0 else 'UpperLeg.R',4,.015,.018)
  strip('VanguardBrow',[(-.12,-.19,1.82),(0,-.21,1.86),(.12,-.19,1.82)],.025,'Head')
 elif role=='aether_staff':
  plate('StaffWaistcoat',[(-.10,1.055),(.10,1.055),(.135,1.39),(.08,1.46),(-.08,1.46),(-.135,1.39)],-.167,'Chest',6,.012,.012)
  for sign in [-1,1]:
   plate('StaffMantle',[(sign*.08,1.39),(sign*.22,1.37),(sign*.255,1.46),(sign*.14,1.54),(sign*.07,1.52)],-.137,'Chest',0,.006,.015)
   strip('StaffMantleTrim',[(sign*.08,-.153,1.40),(sign*.20,-.153,1.39),(sign*.24,-.153,1.46)],.014,'Chest')
   plate('HighCollar',[(sign*.055,1.45),(sign*.12,1.47),(sign*.12,1.62),(sign*.075,1.65)],-.045,'Neck',6,0,.03)
  for side,angles in [('L',[-math.pi*.25,math.pi*.25]),('R',[-math.pi*.75,math.pi*.75])]:
   for i,angle in enumerate(angles):garment('StaffSplitCoat_'+side+str(i),angle,.64,[(1.08,.149,.125),(.98,.193,.16),(.85,.23,.18),(.70,.258,.20),(.53,.29,.22),(.40,.32,.23)],side,6 if i==0 else 0,.70)
  band('StaffSash',1.08,.151,.127,.055,'Body',7)
  pouch('StaffCharmPouch',-.16,1.04)
  plate('StaffHoodCrest',[(-.035,1.85),(.035,1.85),(.055,1.91),(0,1.99),(-.055,1.91)],.025,'Head',3,0,.015)
 elif role=='crusher':
  shoulder('L',True);shoulder('R',True)
  plate('CrusherHarness',[(-.14,1.10),(.14,1.10),(.16,1.39),(.10,1.46),(-.10,1.46),(-.16,1.39)],-.17,'Chest',1,.012,.025)
  for sign in [-1,1]:strip('HarnessBand',[(sign*.11,-.195,1.12),(sign*.09,-.195,1.35),(sign*.14,-.185,1.46)],.035,'Chest',3)
  band('CrusherBelt',1.06,.205,.17,.11,'Body',5)
  for side,angle in [('L',-math.pi*.33),('R',-math.pi*.67)]:garment('CrusherWorkApron_'+side,angle,.47,[(1.075,.20,.18),(.98,.21,.19),(.86,.23,.20),(.73,.25,.21),(.58,.27,.22)],side,1,.55)
  for x in [-.17,.17]:pouch('CrusherToolPouch',x,1.01)
  for side,sign in [('L',1),('R',-1)]:
   x=sign*.097
   plate('CrusherGreave',[(x-.065,.27),(x+.065,.27),(x+.08,.56),(x,.63),(x-.08,.56)],-.15,'LowerLeg.'+side,5,.012,.025)
 else:
  # Keep the original Marksman body palette; replace only its old round accessory shell.
  plate('MarksmanVest',[(-.09,1.08),(.09,1.08),(.13,1.38),(.08,1.44),(-.08,1.44),(-.13,1.38)],-.155,'Chest',0,.012,.018)
  shoulder('R',False)
  strip('MarksmanBandolier',[(-.13,-.18,1.40),(-.06,-.182,1.30),(.015,-.18,1.19),(.12,-.18,1.09)],.045,'Chest',1)
  band('MarksmanBelt',1.06,.172,.15,.075,'Body',1)
  for side,angle in [('L',.70),('R',math.pi-.70)]:garment('MarksmanCoattail_'+side,angle,.60,[(1.08,.17,.15),(.96,.195,.17),(.83,.22,.18),(.70,.245,.19),(.59,.26,.20)],side,0,.60)
  for x in [-.15,.14]:pouch('MarksmanAmmoPouch',x,1.04)
  for i in range(4):
   x=-.08+i*.055;plate('AetherCartridge',[(x-.012,.975),(x+.012,.975),(x+.012,1.055),(x,1.07),(x-.012,1.055)],-.211,'Body',3,0,.016)
 # Shared small wrist/knee trim puts skinning seams under fitted edges rather than huge round shells.
 for side,sign in [('L',1),('R',-1)]:
  x=sign*.097
  plate('KneePlate_'+side,[(x-.055,.49),(x+.055,.49),(x+.07,.575),(x,.62),(x-.07,.575)],-.16,'LowerLeg.'+side,2,.012,.018)
 bpy.ops.object.select_all(action='DESELECT')
 for o in PARTS:o.select_set(True)
 bpy.context.view_layer.objects.active=PARTS[0];bpy.ops.object.join();joined=PARTS[0];joined.name='Craft_Equipment_'+role
 # UVs retain swatch placement; all additions consolidate to one shared PBR material/surface.
 # Blender join may retain duplicate material slots even with the same datablock; remap them.
 for face in joined.data.polygons:face.material_index=0
 joined.data.materials.clear();joined.data.materials.append(ATLAS)
 triangles=sum(len(poly.vertices)-2 for poly in joined.data.polygons)
 print('EQUIPMENT_CRAFT',role,len(joined.data.vertices),triangles,'materials',len(joined.data.materials))
 return {'vertices':len(joined.data.vertices),'triangles':triangles,'materials':len(joined.data.materials)}
