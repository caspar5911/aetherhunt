"""Blender5 UV-only operation on a temporary unrigged mesh; no GLB import/export."""
import bpy,json,sys,math,hashlib
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from glb_surface_io import read,accessor
ROOT=Path(__file__).resolve().parents[2]
doc,blob=read(ROOT/'game/assets/models/monster_emberwing.glb')
vertices=[];faces=[];counts=[]
for primitive in doc['meshes'][0]['primitives'][:2]:
 positions=accessor(doc,blob,primitive['attributes']['POSITION']);indices=[r[0] for r in accessor(doc,blob,primitive['indices'])]
 offset=len(vertices);vertices.extend(positions)
 faces.extend(tuple(offset+v for v in indices[i:i+3]) for i in range(0,len(indices),3));counts.append(len(indices)//3)
bpy.ops.wm.read_factory_settings(use_empty=True)
mesh=bpy.data.meshes.new('UVOnly');mesh.from_pydata(vertices,[],faces);mesh.update()
obj=bpy.data.objects.new('UVOnly',mesh);bpy.context.collection.objects.link(obj);obj.select_set(True);bpy.context.view_layer.objects.active=obj
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.0025,area_weight=0,correct_aspect=True,scale_to_bounds=False)
bpy.ops.object.mode_set(mode='OBJECT')
# Retain Smart-UV chart boundaries, then angle-unwrap each chart to remove projection overlaps.
edges={}
for face in mesh.polygons:
 loops=list(face.loop_indices)
 for i,l in enumerate(loops):
  nxt=loops[(i+1)%len(loops)];a=mesh.loops[l].vertex_index;b=mesh.loops[nxt].vertex_index
  uv_a=tuple(mesh.uv_layers.active.data[l].uv);uv_b=tuple(mesh.uv_layers.active.data[nxt].uv)
  edges.setdefault(mesh.loops[l].edge_index,[]).append((uv_a,uv_b) if a<b else (uv_b,uv_a))
for edge in mesh.edges:
 pairs=edges.get(edge.index,[])
 if len(pairs)==2:edge.use_seam=any(abs(pairs[0][k][d]-pairs[1][k][d])>1e-6 for k in range(2) for d in range(2))
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=.0025)
bpy.ops.uv.pack_islands(rotate=True,margin=.004,margin_method='FRACTION',shape_method='CONCAVE')
bpy.ops.object.mode_set(mode='OBJECT')
# Cut any self-overlapping projected faces into separate charts; do not accept a green export alone.
def overlaps():
 size=1024;owners=[-1]*(size*size);bad=set();uv_data=mesh.uv_layers.active.data
 for face in mesh.polygons:
  a,b,c=[tuple(uv_data[l].uv*size) for l in face.loop_indices]
  det=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
  if abs(det)<1e-10:continue
  for y in range(max(0,math.floor(min(a[1],b[1],c[1]))),min(size,math.ceil(max(a[1],b[1],c[1])))):
   for x in range(max(0,math.floor(min(a[0],b[0],c[0]))),min(size,math.ceil(max(a[0],b[0],c[0])))):
    px,py=x+.5,y+.5
    u=((b[1]-c[1])*(px-c[0])+(c[0]-b[0])*(py-c[1]))/det
    v=((c[1]-a[1])*(px-c[0])+(a[0]-c[0])*(py-c[1]))/det
    if min(u,v,1-u-v)<=.001:continue
    at=y*size+x
    if owners[at]>=0:bad.update([face.index,owners[at]])
    owners[at]=face.index
 return bad
for iteration in range(8):
 bad=overlaps();print('UV_OVERLAPPING_FACES',iteration,len(bad))
 if not bad:break
 for face_id in bad:
  for loop in mesh.polygons[face_id].loop_indices:mesh.edges[mesh.loops[loop].edge_index].use_seam=True
 bpy.ops.object.mode_set(mode='EDIT');bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=.0025)
 bpy.ops.uv.pack_islands(rotate=True,margin=.004,margin_method='FRACTION',shape_method='CONCAVE')
 bpy.ops.object.mode_set(mode='OBJECT')
else:raise RuntimeError('UV overlap repair did not converge')
# glTF/image origin is top-left; Blender UV origin is bottom-left.
uvs=[[[float(mesh.uv_layers.active.data[l].uv.x),1-float(mesh.uv_layers.active.data[l].uv.y)] for l in face.loop_indices] for face in mesh.polygons]
out=ROOT/'tools/art/data/emberwing_uv.json';out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps({'source_sha256':hashlib.sha256((ROOT/'game/assets/models/monster_emberwing.glb').read_bytes()).hexdigest(),'counts':counts,'uvs':uvs}))
print('UV_ONLY',len(vertices),len(faces),len(uvs),out)
