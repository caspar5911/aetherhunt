"""Protect the pre-redesign Vanguard rig, lower body and gameplay contact poses.

The explicit edit allowance is outfit/weapon/legs/feet, glove UV/material, and
upper-limb curves in Ready, unguarded locomotion and attack transitions.
"""
import bisect,json
from glb_surface_io import read,accessor
from hunter_motion_contract import digest,signatures
EDITED_CLIPS={"Aether_"+x for x in ["Ready","Run","Walk","Run_Back","Run_Left","Run_Right","SlashA","SlashB","Bash","Cleave","Charge","Slam"]}
CONTACT_CLIPS={"Aether_"+x for x in ["SlashA","SlashB","Bash","Cleave","Charge","Slam"]}
def upper_limb(name):
 return name.startswith(("UpperArm.","LowerArm.","Wrist.","Thumb","Index","Middle","Ring","Pinky"))
def sample(times,values,time,interpolation="LINEAR"):
 j=max(0,min(bisect.bisect_right(times,time)-1,len(times)-1));k=min(j+1,len(times)-1)
 t=0 if j==k or interpolation=="STEP" else (time-times[j])/(times[k]-times[j])
 return [(1-t)*x+t*y for x,y in zip(values[j],values[k])]
def body_geometry(d,b,node):
 skin=d['skins'][node['skin']];joints=[d['nodes'][j]['name'] for j in skin['joints']];records=[]
 for prim in d['meshes'][node['mesh']]['primitives']:
  # UV-dependent tangents and material grouping intentionally change for gloves.
  attrs={k:accessor(d,b,v) for k,v in prim['attributes'].items() if k not in ['TEXCOORD_0','TANGENT']}
  indices=[x[0] for x in accessor(d,b,prim['indices'])]
  for i in range(0,len(indices),3):
   tri=[]
   for vertex in indices[i:i+3]:
    row={k:values[vertex] for k,values in attrs.items() if not k.startswith('JOINTS')}
    row['JOINT_NAMES']=[joints[j] for j in attrs['JOINTS_0'][vertex]];tri.append(row)
   records.append(tri)
 return digest(sorted(records,key=lambda row:json.dumps(row,sort_keys=True)))
def preserved_uvs(d,b,node):
 skin=d['skins'][node['skin']];joints=[d['nodes'][j]['name'] for j in skin['joints']];rows={}
 for primitive in d['meshes'][node['mesh']]['primitives']:
  material=d['materials'][primitive['material']]['name'];attrs={k:accessor(d,b,v) for k,v in primitive['attributes'].items()}
  if 'TEXCOORD_0' not in attrs:continue
  indices=[x[0] for x in accessor(d,b,primitive['indices'])]
  for i in range(0,len(indices),3):
   triangle=indices[i:i+3]
   glove=material=='Craft_GloveAtlas' or (material=='Skin' and all(sum(w for j,w in zip(attrs['JOINTS_0'][v],attrs['WEIGHTS_0'][v]) if joints[j].startswith(('Wrist.','Thumb','Index','Middle','Ring','Pinky')))>=.65 for v in triangle))
   if glove:continue
   key=digest([[attrs[k][v] for k in ['POSITION','NORMAL','WEIGHTS_0']] for v in triangle])
   assert key not in rows,'ambiguous preserved UV triangle'
   rows[key]=dict(material=material,uv=[attrs['TEXCOORD_0'][v] for v in triangle])
 return rows
def contract(path,edited_clips=None,contact_clips=None,body_skin_only=False,keep_upper_contacts=True):
 edited_clips=EDITED_CLIPS if edited_clips is None else edited_clips
 contact_clips=CONTACT_CLIPS if contact_clips is None else contact_clips
 d,b=read(path);protected={};contacts={};channels=[]
 for animation in d['animations']:
  for channel in animation['channels']:
   target=channel['target'];bone=d['nodes'][target['node']]['name'];key=animation['name']+'|'+bone+'|'+target['path'];channels.append(key)
   sampler=animation['samplers'][channel['sampler']];times=[x[0] for x in accessor(d,b,sampler['input'])];values=accessor(d,b,sampler['output']);interpolation=sampler.get('interpolation','LINEAR')
   if not(animation['name'] in edited_clips and upper_limb(bone)):
    protected[key]=digest([interpolation,times,values])
   if animation['name'] in contact_clips and (keep_upper_contacts or not upper_limb(bone)):
    assert interpolation in ('LINEAR','STEP');contacts[key]=sample(times,values,0.0 if animation['name']=='Aether_Channel' else .4,interpolation)
 if body_skin_only:
  for node in d['nodes']:
   if node.get('name')=='Medieval_Body':
    mesh=d['meshes'][node['mesh']]
    mesh['primitives']=[p for p in mesh['primitives'] if d['materials'][p['material']]['name'] in ['Skin','Craft_GloveAtlas']]
 semantic=signatures(path)
 preserved={n['name']:preserved_uvs(d,b,n) for n in d['nodes'] if 'mesh' in n and (n.get('name')=='Medieval_Body' or 'Head' in n.get('name',''))}
 geometry={n['name']:body_geometry(d,b,n) for n in d['nodes'] if 'mesh' in n and (n.get('name')=='Medieval_Body' or 'Head' in n.get('name',''))}
 return dict(channels=sorted(channels),protected_curves=protected,contacts=contacts,bones=semantic['bones'],source_geometry=geometry,preserved_uvs=preserved,mesh_transforms=semantic['mesh_transforms'])
