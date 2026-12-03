"""Bake original Emberwing surfaces and remap only UV seams; source rig/animation binary stays intact.
Run unwrap_emberwing.py with Blender first, then python3 this file. No model exporter roundtrip.
"""
import copy,json,math,struct,hashlib
from collections import deque
from pathlib import Path
from PIL import Image
from glb_surface_io import read,accessor,append,write
from scale_groove import scale_groove
ROOT=Path(__file__).resolve().parents[2];SIZE=1024
SOURCE=ROOT/'game/assets/models/monster_emberwing.glb'
OUT=ROOT/'game/assets/models/aether/emberwing.glb'
TEXTURES=ROOT/'game/assets/textures/monsters'
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def paint(point,material):
 x,y,z=[v*100 for v in point] # original mesh's centimetre armature space, +Z up, -Y front
 if material==0:
  groove=scale_groove(x+.45*y,z+.3*y,.20)
  crest=smooth(-.1,.5,y);shade=.93-.16*crest+.10*smooth(.4,3.0,z)
  # Broad original gold chevrons on the dorsal neck, with narrow dark separation.
  band=1-smooth(.025,.065,abs(math.sin((z+.25*abs(x))*7)))
  marking=band*crest*.50
  base=[163,74,46];gold=[214,151,67]
  colour=[(c*(1-marking)+g*marking)*shade*(1-.24*groove) for c,g in zip(base,gold)]
  rough=.59+.14*groove+.04*math.sin(x*2+y*3+z*2)
 else:
  wing=smooth(.55,.9,abs(x))
  vein=1-smooth(.025,.085,abs(math.sin((z-.18*abs(x)+.06*math.sin(abs(x)*5))*14)))
  scute=1-smooth(.04,.13,abs(math.sin(z*14)))
  line=wing*vein+(1-wing)*scute
  edge=smooth(.7,2.1,abs(x))*.22
  colour=[v*(1-.34*line-edge) for v in [217,163,101]]
  rough=.76+.10*line-.06*wing
 return tuple(round(max(2,min(250,v))) for v in colour),(255,round(max(.35,min(.9,rough))*255),0)
def build():
 doc,blob=read(SOURCE);source=copy.deepcopy(doc);uvdoc=json.loads((ROOT/'tools/art/data/emberwing_uv.json').read_text())
 assert uvdoc['source_sha256']==hashlib.sha256(SOURCE.read_bytes()).hexdigest(),'stale source UVs'
 albedo=bytearray(SIZE*SIZE*3);orm=bytearray(SIZE*SIZE*3);occupied=bytearray(SIZE*SIZE);covered=bytearray(SIZE*SIZE);distance=[math.inf]*(SIZE*SIZE)
 corners=iter(uvdoc['uvs']);overlap=0;stats=[]
 for material,primitive in enumerate(doc['meshes'][0]['primitives'][:2]):
  original_attributes={k:accessor(source,blob,v) for k,v in primitive['attributes'].items()}
  indices=[r[0] for r in accessor(source,blob,primitive['indices'])]
  new_rows={k:[] for k in original_attributes};new_indices=[];remap={}
  for start in range(0,len(indices),3):
   uv=next(corners);ids=indices[start:start+3]
   for vertex,coord in zip(ids,uv):
    key=(vertex,*coord)
    if key not in remap:
     remap[key]=len(remap)
     for attr,rows in original_attributes.items():new_rows[attr].append(tuple(coord) if attr=='TEXCOORD_0' else rows[vertex])
    new_indices.append((remap[key],))
   a,b,c=[(u*SIZE,v*SIZE) for u,v in uv]
   determinant=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
   if abs(determinant)<1e-10:continue
   positions=[original_attributes['POSITION'][i] for i in ids]
   for py in range(max(0,math.floor(min(a[1],b[1],c[1]))-4),min(SIZE,math.ceil(max(a[1],b[1],c[1]))+4)):
    for px in range(max(0,math.floor(min(a[0],b[0],c[0]))-4),min(SIZE,math.ceil(max(a[0],b[0],c[0]))+4)):
     x,y=px+.5,py+.5
     w0=((b[1]-c[1])*(x-c[0])+(c[0]-b[0])*(y-c[1]))/determinant
     w1=((c[1]-a[1])*(x-c[0])+(a[0]-c[0])*(y-c[1]))/determinant;weights=(w0,w1,1-w0-w1)
     inside=min(weights)>=-1e-8;dist=0.0;at=py*SIZE+px
     if inside:
      if covered[at] and min(weights)>.001:overlap+=1
      covered[at]=1
     else:
      # Conservative 4px chart dilation, evaluating the actual closest point on this triangle.
      choices=[]
      for i,j in [(0,1),(1,2),(2,0)]:
       q,r=[a,b,c][i],[a,b,c][j];dx=r[0]-q[0];dy=r[1]-q[1]
       t=max(0,min(1,((x-q[0])*dx+(y-q[1])*dy)/max(1e-20,dx*dx+dy*dy)))
       d=(x-q[0]-t*dx)**2+(y-q[1]-t*dy)**2
       values=[0.,0.,0.];values[i]=1-t;values[j]=t;choices.append((d,tuple(values)))
      dist,weights=min(choices)
      if dist>16:continue
     if dist>=distance[at]:continue
     point=[sum(weights[k]*positions[k][d] for k in range(3)) for d in range(3)]
     colour,channels=paint(point,material);albedo[at*3:at*3+3]=bytes(colour);orm[at*3:at*3+3]=bytes(channels);occupied[at]=1;distance[at]=dist
  for attr,rows in new_rows.items():
   primitive['attributes'][attr]=append(doc,blob,rows,source['accessors'][primitive['attributes'][attr]])
  primitive['indices']=append(doc,blob,new_indices,{'componentType':5123,'type':'SCALAR'},34963)
  stats.append({'material':material,'source_vertices':len(original_attributes['POSITION']),'vertices':len(remap),'triangles':len(indices)//3})
 coverage=sum(covered)/(SIZE*SIZE)
 # Nearest-covered multi-source dilation fills gutters and unused atlas area; no black mip seams.
 queue=deque()
 for at,filled in enumerate(occupied):
  if filled and ((at%SIZE>0 and not occupied[at-1]) or (at%SIZE<SIZE-1 and not occupied[at+1]) or (at>=SIZE and not occupied[at-SIZE]) or (at<SIZE*(SIZE-1) and not occupied[at+SIZE])):queue.append(at)
 while queue:
  at=queue.popleft();x=at%SIZE;y=at//SIZE
  for other in ([at-1] if x else [])+([at+1] if x<SIZE-1 else [])+([at-SIZE] if y else [])+([at+SIZE] if y<SIZE-1 else []):
   if occupied[other]:continue
   occupied[other]=1;albedo[other*3:other*3+3]=albedo[at*3:at*3+3];orm[other*3:other*3+3]=orm[at*3:at*3+3];queue.append(other)
 assert overlap==0,'UV islands overlap';assert coverage>.35,'UV occupancy too low'
 (ROOT/'build/art').mkdir(parents=True,exist_ok=True)
 TEXTURES.mkdir(parents=True,exist_ok=True)
 for suffix,data in [('albedo',albedo),('orm',orm)]:Image.frombytes('RGB',(SIZE,SIZE),bytes(data)).save(TEXTURES/f'emberwing_{suffix}.png')
 sampler=len(doc.setdefault('samplers',[]));doc['samplers'].append({'magFilter':9729,'minFilter':9987,'wrapS':33071,'wrapT':33071})
 texture_indices=[]
 for suffix in ['albedo','orm']:
  image=len(doc.setdefault('images',[]));doc['images'].append({'uri':f'../../textures/monsters/emberwing_{suffix}.png'})
  texture_indices.append(len(doc.setdefault('textures',[])));doc['textures'].append({'sampler':sampler,'source':image})
 for m in doc['materials'][:2]:
  m['pbrMetallicRoughness'].update(baseColorFactor=[1,1,1,1],baseColorTexture={'index':texture_indices[0]},metallicRoughnessTexture={'index':texture_indices[1]},metallicFactor=0,roughnessFactor=1)
 OUT.parent.mkdir(parents=True,exist_ok=True);write(OUT,doc,blob)
 report={'source_sha256':hashlib.sha256(SOURCE.read_bytes()).hexdigest(),'atlas_size':SIZE,'coverage_before_dilation':coverage,'overlap_pixels':overlap,'primitives':stats,'glb_bytes':OUT.stat().st_size}
 (ROOT/'build/art/emberwing-surfaces.json').write_text(json.dumps(report,indent=2));print(json.dumps(report,indent=2))
 return report
if __name__=='__main__':build()
