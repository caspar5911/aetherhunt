"""Explicit staff redesign allowance: legacy clothing, weapon and upper-limb visual poses only.
All original exposed Skin/hand geometry, authored head, skeleton and non-upper curves remain.
New caster wrist placement may improve face/torso clearance; all clip timing remains exact.
"""
from vanguard_motion_contract import contract as base_contract,upper_limb
from glb_surface_io import read,accessor
from hunter_motion_contract import digest
EDITED={'Aether_'+name for name in ['Ready','Run','Walk','Run_Back','Run_Left','Run_Right','Bolt','Field','Pierce','Channel','Blink']}
CONTACTS={'Aether_'+name for name in ['Bolt','Field','Pierce','Channel','Blink']}
def contract(path):
 result=base_contract(path,edited_clips=EDITED,contact_clips=CONTACTS,body_skin_only=True,keep_upper_contacts=False)
 d,b=read(path);result['curve_timing']={};result['clip_timing']={}
 for animation in d['animations']:
  clip_times=set()
  for channel in animation['channels']:
   s=animation['samplers'][channel['sampler']];t=channel['target']
   key=animation['name']+'|'+d['nodes'][t['node']]['name']+'|'+t['path']
   values=accessor(d,b,s['input']);clip_times.update(v[0] for v in values)
   if not(animation['name'] in EDITED and upper_limb(d['nodes'][t['node']]['name'])):result['curve_timing'][key]=digest([s.get('interpolation','LINEAR'),values])
  result['clip_timing'][animation['name']]=digest(sorted(clip_times))
 return result
