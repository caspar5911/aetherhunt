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
 from uv_surface_bake import bake_asset
 return bake_asset(SOURCE,OUT,TEXTURES,ROOT/'tools/art/data/emberwing_uv.json',ROOT/'build/art/emberwing-surfaces.json','emberwing',[(0,0),(0,1)],[0,1],paint,SIZE)
if __name__=='__main__':build()
