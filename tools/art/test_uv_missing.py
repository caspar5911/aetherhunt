import hashlib,json,tempfile,unittest
from pathlib import Path
from glb_surface_io import append,write,read,accessor
from uv_surface_bake import bake_asset
class MissingUVSource(unittest.TestCase):
 def test_uv_only_bake_accepts_original_mesh_without_uvs(self):
  with tempfile.TemporaryDirectory() as folder:
   root=Path(folder);source=root/'source.glb';out=root/'out.glb';blob=bytearray();d={'asset':{'version':'2.0'},'buffers':[{}],'bufferViews':[],'accessors':[],'materials':[{'name':'Test hide','pbrMetallicRoughness':{}}]}
   pos=append(d,blob,[(0,0,0),(1,0,0),(0,1,0)],{'componentType':5126,'type':'VEC3'})
   idx=append(d,blob,[(0,),(1,),(2,)],{'componentType':5123,'type':'SCALAR'},34963)
   d['meshes']=[{'primitives':[{'attributes':{'POSITION':pos},'indices':idx,'material':0}]}];write(source,d,blob)
   cache=root/'uv.json';cache.write_text(json.dumps({'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'uvs':[[[.01,.01],[.99,.01],[.01,.99]]]}))
   original,old=read(source)
   bake_asset(source,out,root/'textures',cache,root/'report.json','missing',[(0,0)],[0],lambda point,material:((130,80,40),(255,180,0)),32)
   result,new=read(out);primitive=result['meshes'][0]['primitives'][0]
   self.assertIn('TEXCOORD_0',primitive['attributes']);self.assertEqual(old,new[:len(old)])
   self.assertEqual(accessor(result,new,primitive['attributes']['POSITION']),accessor(original,old,pos))
   for a,b in zip(accessor(result,new,primitive['attributes']['TEXCOORD_0']),[(.01,.01),(.99,.01),(.01,.99)]):
    for x,y in zip(a,b):self.assertAlmostEqual(x,y,places=6)
if __name__=='__main__':unittest.main()
