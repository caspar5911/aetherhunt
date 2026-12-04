"""Original connected crescent staff, wrapped shaft and physically mounted crystal."""
import math,bpy,bmesh
from mathutils import Vector
from mesh_audit import audit
from crescent_outline import sample_crescent

def build(arm,rest,grips,bind,join_parts,materials):
 origin=rest['Wrist.R'].translation+grips['R'];parts=[]
 def mesh(name,vertices,faces,material):
  data=bpy.data.meshes.new(name);data.from_pydata([origin+Vector(v) for v in vertices],[],faces);data.update()
  bm=bmesh.new();bm.from_mesh(data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
  bmesh.ops.split_edges(bm,edges=[e for e in bm.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(50)])
  bm.to_mesh(data);bm.free()
  result=audit([tuple(v.co) for v in data.vertices],[tuple(f.vertices) for f in data.polygons],epsilon=1e-18);assert not(result['invalid_index'] or result['non_finite'] or result['zero_area_triangles']),(name,result)
  o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o);bind(o,'Wrist.R',materials[material]);parts.append(o);return o
 def loft(name,rings,material,sides=12):
  vertices=[]
  for z,rx,ry in rings:
   for j in range(sides):a=math.tau*j/sides;vertices.append((rx*math.cos(a),ry*math.sin(a),z))
  faces=[]
  for row in range(len(rings)-1):
   for j in range(sides):faces.append((row*sides+j,row*sides+(j+1)%sides,(row+1)*sides+(j+1)%sides,(row+1)*sides+j))
  faces.extend([tuple(reversed(range(sides))),tuple((len(rings)-1)*sides+j for j in range(sides))]);return mesh(name,vertices,faces,material)
 def extrude(name,outline,depth,material):
  centre=Vector((sum(p[0] for p in outline)/len(outline),sum(p[1] for p in outline)/len(outline)));n=len(outline);vertices=[]
  for scale,y in [(.91,-depth/2),(1,-depth*.32),(1,depth*.32),(.91,depth/2)]:
   for x,z in outline:
    p=centre+(Vector((x,z))-centre)*scale;vertices.append((p.x,y,p.y))
  faces=[]
  for row in range(3):
   for j in range(n):faces.append((row*n+j,row*n+(j+1)%n,(row+1)*n+(j+1)%n,(row+1)*n+j))
  faces.extend([tuple(reversed(range(n))),tuple(3*n+j for j in range(n))]);return mesh(name,vertices,faces,material)
 materials['staff_grip']=materials['wood'].copy();materials['staff_grip'].name='Weapon_StaffHandGrip'
 loft('StaffPhysicalHandGrip',[(-.085,.032,.032),(.085,.032,.032)],'staff_grip')
 loft('StaffWrappedShaft',[(-.72,.018,.018),(-.68,.028,.028),(-.35,.030,.030),(.32,.030,.030),(.59,.026,.026),(.66,.025,.025)],'wood')
 # Raised spiral leather wrap shares the original shaft and is bounded to two narrow hand regions.
 vertices=[];rows=121
 for i in range(rows):
  t=i/(rows-1);a=math.tau*11*t
  for dz in [-.004,.004]:vertices.append((.0315*math.cos(a),.0315*math.sin(a),-.64+1.20*t+dz))
 mesh('StaffSpiralBinding',vertices,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(rows-1)],'wood')
 for z in [-.69,.57]:loft('StaffGoldCollar',[(z-.022,.03,.03),(z-.012,.039,.039),(z+.012,.039,.039),(z+.023,.03,.03)],'bronze')
 loft('StaffTaperedFerrule',[(-.83,.004,.004),(-.75,.027,.027),(-.69,.034,.034),(-.67,.028,.028)],'bronze')
 for side,end,radius,width,material in [(-1,math.pi*2.5,.225,.09,'steel'),(1,math.pi*2.28,.218,.072,'bronze')]:
  outline=sample_crescent(17,math.pi*1.5,end,radius,width)
  outline=[(x*side,.90+z) for x,z in outline]
  extrude('StaffCrescent'+str(side),outline,.065,material)
 # Main arms meet a solid forked socket; crystal base embeds in the socket crown.
 extrude('StaffCrownSocket',[(-.045,.615),(.045,.615),(.078,.69),(.052,.74),(0,.705),(-.052,.74),(-.078,.69)],.084,'bronze')
 loft('StaffCrystalPedestal',[(.69,.032,.028),(.735,.044,.035),(.76,.037,.030)],'bronze',8)
 loft('StaffMountedCrystal',[(.742,.029,.025),(.79,.057,.041),(.88,.045,.034),(.955,.0015,.0015)],'crystal',6)
 q=Vector((0,0,1)).rotation_difference(Vector((0,-1,0)))
 for part in parts:
  for vertex in part.data.vertices:vertex.co=origin+q@(vertex.co-origin)
 join_parts(parts,'Sword')
