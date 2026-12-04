"""Stable semantic hashes protect non-head geometry and motion across Blender exports."""
import hashlib,json
from glb_surface_io import read,accessor

def digest(value):return hashlib.sha256(json.dumps(value,separators=(',',':'),sort_keys=True).encode()).hexdigest()
def signatures(path):
 d,b=read(path);curves={}
 for animation in d['animations']:
  for channel in animation['channels']:
   sample=animation['samplers'][channel['sampler']];target=channel['target'];name=d['nodes'][target['node']]['name']
   curves[animation['name']+'|'+name+'|'+target['path']]=[sample.get('interpolation','LINEAR'),accessor(d,b,sample['input']),accessor(d,b,sample['output'])]
 geometry={};uvs={};mesh_transforms={}
 for node in d['nodes']:
  if 'mesh' not in node or 'Head' in node.get('name',''):continue
  parts=[];uvs[node['name']]={}
  mesh_transforms[node['name']]={k:node[k] for k in ['matrix','translation','rotation','scale'] if k in node}
  for primitive in d['meshes'][node['mesh']]['primitives']:
   if d['materials'][primitive['material']]['name']=='Craft_HelmAtlas':continue
   attributes={k:accessor(d,b,v) for k,v in primitive['attributes'].items()}
   uv=attributes.pop('TEXCOORD_0',None)
   indices=[r[0] for r in accessor(d,b,primitive['indices'])]
   triangles=[]
   records=[]
   for i in range(0,len(indices),3):
    tri=[[attributes[k][j] for k in sorted(attributes)] for j in indices[i:i+3]]
    records.append((tri,[] if uv is None else [uv[j] for j in indices[i:i+3]]))
   records.sort()
   triangles=[r[0] for r in records]
   if uv is not None:uvs[node['name']][d['materials'][primitive['material']]['name']]=[r[1] for r in records]
   # Exporter may reorder vertices/triangles but not a triangle's corners/attributes.
   parts.append([d['materials'][primitive['material']]['name'],sorted(triangles)])
  skin=d['skins'][node['skin']] if 'skin' in node else None
  binds=[] if skin is None else list(zip([d['nodes'][j]['name'] for j in skin['joints']],accessor(d,b,skin['inverseBindMatrices'])))
  geometry[node['name']]=digest([sorted(parts),binds])
 bones={}
 for skin in d['skins']:
  for joint in skin['joints']:
   n=d['nodes'][joint];bones[n['name']]={k:n[k] for k in ['matrix','translation','rotation','scale'] if k in n}
 return dict(curves=digest(curves),channels=len(curves),geometry=geometry,bones=digest(bones),mesh_transforms=mesh_transforms,uv=uvs)
