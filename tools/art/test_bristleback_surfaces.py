import unittest,hashlib
from pathlib import Path
from PIL import Image
from glb_surface_io import read,accessor
ROOT=Path(__file__).resolve().parents[2]
class BristlebackSurfaceTests(unittest.TestCase):
 @classmethod
 def setUpClass(cls):
  cls.old,cls.a=read(ROOT/'game/assets/models/aether/bristleback.glb');cls.new,cls.b=read(ROOT/'game/assets/models/aether/bristleback_surfaced.glb')
  from fit_bristleback_crest import fit,PREPARED
  fit();cls.geometry,cls.c=read(PREPARED)
 def test_rig_motion_and_original_accessor_bytes_unchanged(self):
  for key in ['nodes','skins','animations','scenes','scene']:
   self.assertEqual(self.old.get(key),self.new.get(key),key)
  self.assertEqual(self.old['accessors'],self.new['accessors'][:len(self.old['accessors'])])
  self.assertEqual(self.old['bufferViews'],self.new['bufferViews'][:len(self.old['bufferViews'])])
  self.assertEqual(self.a,self.b[:len(self.a)])
 def test_every_triangle_corner_keeps_all_non_uv_attributes(self):
  for old,new in [(a,b) for om,nm in zip(self.geometry['meshes'],self.new['meshes']) for a,b in zip(om['primitives'],nm['primitives'])]:
   src=[x[0] for x in accessor(self.geometry,self.c,old['indices'])];dst=[x[0] for x in accessor(self.new,self.b,new['indices'])]
   self.assertEqual(len(src),len(dst));self.assertEqual(old['material'],new['material'])
   for key in old['attributes']:
    if key=='TEXCOORD_0':continue
    before=accessor(self.geometry,self.c,old['attributes'][key]);after=accessor(self.new,self.b,new['attributes'][key])
    self.assertEqual([before[i] for i in src],[after[i] for i in dst],key)
 def test_uv_and_vertex_budget(self):
  for p in [self.new['meshes'][m]['primitives'][p] for m,p in [(i,0) for i in range(14)]+[(14,i) for i in [0,1,3,4,6]]+[(15,0),(16,0)]]:
   uv=accessor(self.new,self.b,p['attributes']['TEXCOORD_0'])
   positions=accessor(self.new,self.b,p['attributes']['POSITION'])
   self.assertGreaterEqual(len(set(uv)),len(set(positions)))
   indices=[row[0] for row in accessor(self.new,self.b,p['indices'])]
   for i in range(0,len(indices),3):
    a,b,c=[uv[index] for index in indices[i:i+3]]
    self.assertGreater(abs((b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])),1e-12)
   self.assertTrue(all(0<=x<=1 and 0<=y<=1 for x,y in uv))
  self.assertLess(sum(self.new['accessors'][p['attributes']['POSITION']]['count'] for m in self.new['meshes'] for p in m['primitives']),25000)
 def test_texture_channels_and_budget(self):
  base=ROOT/'game/assets/textures/monsters'
  albedo=Image.open(base/'bristleback_albedo.png').convert('RGB');orm=Image.open(base/'bristleback_orm.png').convert('RGB')
  self.assertEqual(albedo.size,(1024,1024));self.assertEqual(orm.size,albedo.size)
  extrema=orm.getextrema();self.assertEqual(extrema[0],(255,255));self.assertEqual(extrema[2],(0,0))
  self.assertGreater(extrema[1][1]-extrema[1][0],35)
  self.assertTrue(all(1<lo<hi<255 for lo,hi in albedo.getextrema()))
  self.assertLess(sum((base/f'bristleback_{n}.png').stat().st_size for n in ['albedo','orm']),2_000_000)

 def test_uv_seam_corner_colour_consistency(self):
  from collections import defaultdict
  im=Image.open(ROOT/'game/assets/textures/monsters/bristleback_albedo.png');errors=[]
  for prim in [self.new['meshes'][m]['primitives'][p] for m,p in [(i,0) for i in range(14)]+[(14,i) for i in [0,1,3,4,6]]+[(15,0),(16,0)]]:
   groups=defaultdict(list)
   for point,uv in zip(accessor(self.new,self.b,prim['attributes']['POSITION']),accessor(self.new,self.b,prim['attributes']['TEXCOORD_0'])):
    groups[point].append(im.getpixel((max(0,min(1023,int(uv[0]*1024))),max(0,min(1023,int(uv[1]*1024))))))
   for colours in groups.values():
    if len(colours)>1:errors.append(max(max(c[k] for c in colours)-min(c[k] for c in colours) for k in range(3)))
  self.assertLess(sorted(errors)[int(.95*len(errors))],20)

 def test_clean_checkout_bake_is_deterministic(self):
  import tempfile,shutil
  from unittest.mock import patch
  import build_bristleback_surfaces as baker
  with tempfile.TemporaryDirectory() as folder:
   root=Path(folder);cache=root/'tools/art/data/bristleback_uv.json';cache.parent.mkdir(parents=True);shutil.copyfile(ROOT/'tools/art/data/bristleback_uv.json',cache)
   output=root/'game/assets/models/aether/bristleback_surfaced.glb';textures=root/'game/assets/textures/monsters'
   with patch.multiple(baker,ROOT=root,OUT=output,TEXTURES=textures):
    baker.build()
    paths=[output,textures/'bristleback_albedo.png',textures/'bristleback_orm.png']
    first=[hashlib.sha256(f.read_bytes()).hexdigest() for f in paths]
    baker.build();self.assertEqual(first,[hashlib.sha256(f.read_bytes()).hexdigest() for f in paths])
   self.assertEqual(output.read_bytes(),(ROOT/'game/assets/models/aether/bristleback_surfaced.glb').read_bytes())
   for name in ['albedo','orm']:
    self.assertEqual(Image.open(textures/f'bristleback_{name}.png').tobytes(),Image.open(ROOT/f'game/assets/textures/monsters/bristleback_{name}.png').tobytes())

 def test_eye_and_nostril_surfaces_untouched(self):
  for material in [4,6]:self.assertEqual(self.old['materials'][material],self.new['materials'][material])
  for primitive in [2,5]:self.assertEqual(self.old['meshes'][14]['primitives'][primitive],self.new['meshes'][14]['primitives'][primitive])
