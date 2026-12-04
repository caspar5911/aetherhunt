"""Original authored head profiles over the existing humanoid Head bone. Metres, +Z up, -Y forward."""
import bpy,bmesh,math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mesh_audit import audit
PARTS=[]
ARM=None
MATS={}
RINGS=[]

def material(name,colour,rough=.72,metal=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*colour,1);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*colour,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 return m

def mesh(name,verts,faces,mat,smooth=False):
 quality=audit(verts,faces,epsilon=1e-18)
 assert quality['invalid_index']==0 and quality['non_finite']==0 and quality['zero_area_triangles']==0,(name,quality)
 data=bpy.data.meshes.new(name);data.from_pydata(verts,[],faces);data.update()
 bm=bmesh.new();bm.from_mesh(data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(data);bm.free()
 o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o);data.materials.append(MATS[mat])
 for face in data.polygons:face.use_smooth=smooth
 g=o.vertex_groups.new(name='Head');g.add(list(range(len(verts))),1,'REPLACE')
 mod=o.modifiers.new('AuthoredHeadRig','ARMATURE');mod.object=ARM
 o.parent=ARM;o.matrix_parent_inverse=ARM.matrix_world.inverted();PARTS.append(o)
 return o

def loft(name,rings,mat,sides=24,smooth=True):
 # rings: (z,rx,ry,cy,cx); explicit profiles determine jaw/cheek/forehead, not a primitive sphere.
 verts=[]
 for z,rx,ry,cy,cx in rings:
  for j in range(sides):
   a=j*math.tau/sides;verts.append((cx+rx*math.cos(a),cy+ry*math.sin(a),z))
 faces=[]
 for i in range(len(rings)-1):
  for j in range(sides):faces.append((i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j))
 faces.extend([tuple(reversed(range(sides))),tuple((len(rings)-1)*sides+j for j in range(sides))])
 return mesh(name,verts,faces,mat,smooth)

def front(x,z):
 index=max(0,min(len(RINGS)-2,next((i for i in range(len(RINGS)-1) if RINGS[i+1][0]>=z),len(RINGS)-2)))
 a,b=RINGS[index:index+2];t=max(0,min(1,(z-a[0])/(b[0]-a[0])))
 rx,ry,cy=[a[i]+(b[i]-a[i])*t for i in [1,2,3]]
 return cy-ry*math.sqrt(max(.02,1-(x/rx)**2))

def face_patch(name,outline,mat,lift=.002,dome=0):
 # XZ counterclockwise outline, front is -Y; curved against the authored face surface.
 cx=sum(x for x,z in outline)/len(outline);cz=sum(z for x,z in outline)/len(outline)
 verts=[(x,front(x,z)-lift,z) for x,z in outline]+[(cx,front(cx,cz)-lift-dome,cz)]
 faces=[(len(outline),i,(i+1)%len(outline)) for i in range(len(outline))]
 return mesh(name,verts,faces,mat)

def ribbon(name,points,width,mat,lift=.003):
 verts=[]
 for i,(x,z) in enumerate(points):
  a=Vector(points[max(0,i-1)]);b=Vector(points[min(len(points)-1,i+1)]);t=(b-a).normalized();side=Vector((-t.y,t.x))*width*.5
  for sign in [-1,1]:
   v=Vector((x,z))+side*sign;verts.append((v.x,front(v.x,v.y)-lift,v.y))
 return mesh(name,verts,[(i*2,i*2+2,i*2+3,i*2+1) for i in range(len(points)-1)],mat)

def hair(role):
 # The hairline is authored per angle and kit; rear length and sweep create distinct silhouettes.
 sides=24;verts=[]
 for ring in range(4):
  for j in range(sides):
   a=j*math.tau/sides;f=max(0,-math.sin(a));back=max(0,math.sin(a))
   if ring==0:
    z=1.765+.036*f-.080*back
    rx,ry=.109,.094
   elif ring==1:z=1.816;rx,ry=.108,.088
   elif ring==2:z=1.858;rx,ry=.069,.057
   else:z=1.879;rx,ry=.012,.012
   sweep=(.018 if role=='aether_staff' else -.010 if role=='marksman' else .005)*ring/3
   verts.append((rx*math.cos(a)+sweep,-.038+ry*math.sin(a),z))
 faces=[]
 for ring in range(3):
  for j in range(sides):faces.append((ring*sides+j,ring*sides+(j+1)%sides,(ring+1)*sides+(j+1)%sides,(ring+1)*sides+j))
 faces.append(tuple(3*sides+j for j in range(sides)))
 cap=mesh('SculptedHairCap',verts,faces,'Hair_Hero',True)
 # Unequal swept fringe locks; the lower edge follows the brow instead of hiding both eyes.
 for i,(x,z) in enumerate([(-.067,1.787),(-.025,1.795),(.018,1.803),(.058,1.811)]):
  lift=.008
  face_patch('SweptFringe'+str(i),[(x-.025,1.801),(x-.007,z-.025),(x+.030,1.808),(x+.020,1.815)],'Hair_Hero',lift,.003)
 if role=='aether_staff':
  loft('StaffSweptBack',[(1.77,.058,.027,.055,.0),(1.82,.069,.033,.065,.015),(1.88,.035,.025,.07,.045),(1.90,.008,.008,.068,.060)],'Hair_Hero',12)
 if role=='marksman':
  tie=loft('MarksmanTie',[(1.70,.023,.026,.07,.025),(1.76,.040,.033,.08,.035),(1.82,.044,.033,.07,.018),(1.85,.020,.025,.04,0)],'Hair_Hero',12)
  def tree(obj):return BVHTree.FromPolygons([tuple(obj.matrix_world@v.co) for v in obj.data.vertices],[tuple(f.vertices) for f in obj.data.polygons])
  joined=tree(cap).overlap(tree(tie))
  assert joined,'Marksman tied hair root must intersect the actual scalp geometry'
  print('HAIR_ROOT_CONNECTION',len(joined),'intersecting triangle pairs')
  loft('MarksmanTail',[(1.58,.009,.009,.09,.07),(1.63,.025,.027,.12,.06),(1.70,.038,.035,.14,.045),(1.77,.032,.029,.12,.035)],'Hair_Hero',12)
 if role=='crusher':
  # A continuous fitted jaw shell; separate stickers left dark gaps in the first render.
  columns=17;verts=[]
  for row in range(4):
   for col in range(columns):
    angle=-math.pi*.95+math.pi*.90*col/(columns-1)
    side=abs(math.cos(angle));top=1.632+.063*side**3;bottom=1.589+.045*side**2
    z=bottom+(top-bottom)*row/3
    pair=next((RINGS[i:i+2] for i in range(len(RINGS)-1) if RINGS[i+1][0]>=z),RINGS[-2:]);a,b=pair
    t=(z-a[0])/(b[0]-a[0]);rx=a[1]+(b[1]-a[1])*t;ry=a[2]+(b[2]-a[2])*t;cy=a[3]+(b[3]-a[3])*t
    verts.append(((rx+.003)*math.cos(angle),cy+(ry+.004)*math.sin(angle),z))
  faces=[]
  for row in range(3):
   for col in range(columns-1):
    i=row*columns+col;faces.append((i,i+1,i+1+columns,i+columns))
  mesh('FittedJawBeard',verts,faces,'Hair_Hero',True)

def build(role,arm,rest):
 global ARM,PARTS,MATS,RINGS
 ARM=arm;PARTS=[]
 for o in list(bpy.context.scene.objects):
  if o.type=='MESH' and (o.name in ['Medieval_Head','Casual_Head'] or o.name.startswith('Aether_Head_')):bpy.data.objects.remove(o,do_unlink=True)
 broad=1.11 if role=='crusher' else .94 if role in ['marksman','aether_staff'] else 1
 RINGS=[(1.525,.053,.050,-.043,0),(1.595,.059*broad,.060,-.038,0),(1.625,.086*broad,.070,-.038,0),(1.675,.108*broad,.083,-.040,0),(1.725,.106*broad,.082,-.040,0),(1.775,.103*broad,.084,-.038,0),(1.82,.087*broad,.074,-.035,0),(1.85,.050*broad,.044,-.035,0),(1.859,.012,.012,-.035,0)]
 skin=tuple(next(m for m in bpy.data.materials if m.name=='Skin').node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value[:3])
 hair_colour={'sword_and_shield':(.065,.044,.035),'aether_staff':(.035,.05,.06),'crusher':(.15,.060,.027),'marksman':(.40,.23,.065)}[role]
 MATS={name:material(name,colour,rough,metal) for name,colour,rough,metal in [
  ('Skin_Authored',skin,.82,0),('Face_Lip',tuple(v*.68 for v in skin),.9,0),('Face_Shadow',tuple(v*.42 for v in skin),.9,0),
  ('Eye_White',(.76,.79,.74),.56,0),('Eye_Iris',(.065,.24,.23),.48,0),('Eye_Pupil',(.012,.018,.023),.55,0),('Hair_Hero',hair_colour,.86,0),
  ('Head_Ivory',(.64,.69,.59),.5,.3),('Head_Bronze',(.50,.31,.11),.5,.4)]}
 loft('AuthoredFace',RINGS,'Skin_Authored')
 for sign in [-1,1]:
  # Lens-shaped white, inset coloured iris, dark pupil and upper lid; no glowing eyes.
  cx=sign*.043*broad;z=1.724
  outline=[(cx-.022,z),(cx-.011,z-.006),(cx+.009,z-.006),(cx+.022,z+.001),(cx+.010,z+.009),(cx-.010,z+.009)]
  face_patch('EyeWhite',outline,'Eye_White',.003,.001)
  for name,rx,rz,lift in [('Eye_Iris',.007,.007,.005),('Eye_Pupil',.0031,.0048,.006)]:
   points=[(cx+rx*math.cos(j*math.tau/12),z+.001+rz*math.sin(j*math.tau/12)) for j in range(12)]
   face_patch(name,points,name,lift)
  ribbon('UpperLid',[(cx-.022,z),(cx-.010,z+.009),(cx+.010,z+.009),(cx+.022,z+.001)],.0028,'Face_Shadow',.005)
  ribbon('Brow',[(cx-sign*.022,1.747),(cx-sign*.005,1.755),(cx+sign*.025,1.751)],{'crusher':.008,'sword_and_shield':.006,'aether_staff':.0045,'marksman':.0035}[role],'Hair_Hero',.005)
  # Ear shape is a shallow closed shell, sculpted in the side plane.
  verts=[(sign*.100,-.028,1.663),(sign*.121,-.022,1.675),(sign*.130,-.025,1.718),(sign*.115,-.031,1.737),(sign*.100,-.025,1.726),(sign*.116,-.042,1.700),(sign*.110,-.010,1.70)]
  faces=[(5,i,(i+1)%5) for i in range(5)]+[(6,(i+1)%5,i) for i in range(5)]
  mesh('Ear',verts,faces,'Skin_Authored',True)
 # Nose ridge/tip wings form a real projecting wedge with small nostril shadows.
 verts=[(-.008,front(-.008,1.742)-.001,1.742),(.008,front(.008,1.742)-.001,1.742),(-.014,front(-.014,1.685)-.001,1.685),(.014,front(.014,1.685)-.001,1.685),(0,-.146,1.697),(0,-.137,1.683)]
 mesh('Nose',verts,[(0,2,4),(0,4,1),(1,4,3),(2,5,4),(3,4,5),(2,3,5)],'Skin_Authored',True)
 for sign in [-1,1]:face_patch('Nostril',[(sign*.008,1.686),(sign*.012,1.686),(sign*.010,1.688)],'Face_Shadow',.013)
 ribbon('Mouth',[(-.027,1.653),(-.010,1.649),(.011,1.649),(.027,1.653)],.0032,'Face_Lip',.004)
 ribbon('LowerLip',[(-.018,1.645),(0,1.642),(.018,1.645)],.002,'Skin_Authored',.004)
 hair(role)
 if role in ['sword_and_shield','aether_staff']:
  ribbon('Diadem',[(-.092,1.789),(-.05,1.797),(0,1.782),(.05,1.797),(.092,1.789)],.014 if role=='sword_and_shield' else .009,'Head_Ivory',.010)
  face_patch('DiademJewel',[(-.010,1.784),(0,1.775),(.010,1.784),(0,1.797)],'Head_Bronze',.015)
 elif role=='crusher':ribbon('IronBrow',[(-.095,1.790),(-.04,1.802),(.04,1.802),(.095,1.790)],.021,'Head_Ivory',.010)
 bpy.ops.object.select_all(action='DESELECT')
 for o in PARTS:o.select_set(True)
 bpy.context.view_layer.objects.active=PARTS[0];bpy.ops.object.join();joined=PARTS[0];joined.name='Aether_Head_'+role
 # Bake the authored landmark palette to corner colours and batch the entire head in one draw surface.
 # Runtime already uses matte skin/hair; avoid nine tiny face-material draws per hunter on mobile.
 colours=joined.data.color_attributes.new(name='HeadColour',type='FLOAT_COLOR',domain='CORNER')
 for face in joined.data.polygons:
  colour=joined.data.materials[face.material_index].diffuse_color
  for loop in face.loop_indices:colours.data[loop].color=colour
 head_material=material('Head_Authored',(1,1,1),.82)
 nodes=head_material.node_tree.nodes;colour_node=nodes.new('ShaderNodeVertexColor');colour_node.layer_name='HeadColour'
 head_material.node_tree.links.new(colour_node.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
 joined.data.materials.clear();joined.data.materials.append(head_material)
 for face in joined.data.polygons:face.material_index=0
 print('HUNTER_HEAD',role,'vertices',len(joined.data.vertices),'triangles',sum(len(f.vertices)-2 for f in joined.data.polygons),'materials',len(joined.data.materials))
 return {'head':'Aether_Head_'+role,'triangles':sum(len(f.vertices)-2 for f in joined.data.polygons),'source':'tools/art/hunter_head.py'}
