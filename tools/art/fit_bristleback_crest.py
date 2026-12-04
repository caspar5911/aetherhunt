"""Fit original crest roots to the actual dorsal profile; retain rig/body/motion.
Only crest POSITION/NORMAL accessors change; original bytes/accessors remain intact.
"""
import math
from pathlib import Path
from glb_surface_io import read,accessor,append,write
ROOT=Path(__file__).resolve().parents[2]
ORIGINAL=ROOT/'game/assets/models/aether/bristleback.glb'
PREPARED=ROOT/'build/art/bristleback-fitted.glb'
def torso_triangles(doc,blob):
 primitive=doc['meshes'][14]['primitives'][0];points=accessor(doc,blob,primitive['attributes']['POSITION']);indices=[v[0] for v in accessor(doc,blob,primitive['indices'])]
 weights=accessor(doc,blob,primitive['attributes']['WEIGHTS_0']);joints=accessor(doc,blob,primitive['attributes']['JOINTS_0'])
 node=next(n for n in doc['nodes'] if n.get('mesh')==14);skin=doc['skins'][node['skin']];torso=next(i for i,j in enumerate(skin['joints']) if doc['nodes'][j]['name']=='Torso')
 return [[points[v] for v in indices[i:i+3]] for i in range(0,len(indices),3) if all(sum(w for j,w in zip(joints[v],weights[v]) if j==torso)>.999 for v in indices[i:i+3])]
def top_at(triangles,x,z):
 heights=[]
 for a,b,c in triangles:
  determinant=(b[2]-c[2])*(a[0]-c[0])+(c[0]-b[0])*(a[2]-c[2])
  if abs(determinant)<1e-12:continue
  u=((b[2]-c[2])*(x-c[0])+(c[0]-b[0])*(z-c[2]))/determinant
  v=((c[2]-a[2])*(x-c[0])+(a[0]-c[0])*(z-c[2]))/determinant
  if min(u,v,1-u-v)>=-1e-7:heights.append(u*a[1]+v*b[1]+(1-u-v)*c[1])
 if not heights:raise ValueError(('crest root outside torso',x,z))
 return max(heights)
def fit(source=ORIGINAL,out=PREPARED):
 doc,blob=read(source);triangles=torso_triangles(doc,blob);changes=[]
 for node in doc['nodes']:
  name=node.get('name','')
  if not name.startswith('Bristle_Crest'):continue
  index=int(name.rsplit('_',1)[1]);longitudinal=1.25-index*.34
  old_base=2.45+.3*math.sin(math.pi*(index+.5)/10)-.22
  dorsal=top_at(triangles,0,longitudinal);base=dorsal-.28;depth=.5 if index==0 else 1.0
  for primitive in doc['meshes'][node['mesh']]['primitives']:
   for field in ['POSITION','NORMAL']:
    original=doc['accessors'][primitive['attributes'][field]];rows=accessor(doc,blob,primitive['attributes'][field]);result=[]
    for x,y,z in rows:
     if field=='POSITION':result.append((x,base+.82*(y-old_base),longitudinal+depth*(z-longitudinal)))
     else:
      y/=.82;z/=depth;length=math.sqrt(x*x+y*y+z*z);result.append((x/length,y/length,z/length))
    primitive['attributes'][field]=append(doc,blob,result,original)
  changes.append((name,round(dorsal,5),round(base-old_base,5)))
 out.parent.mkdir(parents=True,exist_ok=True);write(out,doc,blob);return changes
if __name__=='__main__':print('CREST_FIT',fit())
