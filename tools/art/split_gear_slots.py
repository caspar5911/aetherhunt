"""Split authored armour indices into equipped regions; never resample skin or animation."""
import copy,hashlib
from pathlib import Path
from glb_surface_io import read,accessor,append,write

def split(path):
 doc,blob=read(path)
 for node in doc['nodes']:
  if not node.get('name','').startswith('Craft_Equipment_'):continue
  mesh=doc['meshes'][node['mesh']]
  if mesh.get('extras',{}).get('aether_equipment_slots',{}).get('version')==1:continue
  assert len(mesh['primitives'])==1
  source=copy.deepcopy(mesh['primitives'][0]);assert source.get('mode',4)==4
  joints=accessor(doc,blob,source['attributes']['JOINTS_0']);weights=accessor(doc,blob,source['attributes']['WEIGHTS_0'])
  names=[doc['nodes'][j]['name'] for j in doc['skins'][node['skin']]['joints']]
  rows=accessor(doc,blob,source['indices']);regions={'body':[],'helm':[],'boots':[]}
  for i in range(0,len(rows),3):
   tri=rows[i:i+3];influence={}
   for (v,) in tri:
    for j,w in zip(joints[v],weights[v]):influence[j]=influence.get(j,0)+w
   bone=names[max(influence,key=influence.get)]
   slot='helm' if bone=='Head' else 'boots' if bone.startswith(('LowerLeg','Foot','PT.')) else 'body'
   regions[slot].extend(tri)
  meta={'version':1,'original_primitive':source,'original_binary_length':len(blob),'original_binary_sha256':hashlib.sha256(blob).hexdigest()}
  parts=[]
  for slot,indices in regions.items():
   if not indices:continue
   prim=copy.deepcopy(source)
   if slot!='body':
    mat=copy.deepcopy(doc['materials'][source['material']]);mat['name']='Craft_'+slot.capitalize()+'Atlas'
    doc['materials'].append(mat);prim['material']=len(doc['materials'])-1
   prim['indices']=append(doc,blob,indices,doc['accessors'][source['indices']],34963)
   parts.append(prim)
  mesh['primitives']=parts;mesh.setdefault('extras',{})['aether_equipment_slots']=meta
  write(path,doc,blob)

if __name__=='__main__':
 import sys
 for path in sys.argv[1:]:split(Path(path))
