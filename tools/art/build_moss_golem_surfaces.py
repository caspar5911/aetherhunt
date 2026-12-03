"""Original stone/lichen/moss albedo and roughness, baked in source metre Y-up space.
GLM supplied the reviewed value-noise helper; palette/fractures and integration are authored here.
The pre-existing cyan crystal surfaces remain untouched. No geometry AO or normal map.
"""
import math
from pathlib import Path
from functools import lru_cache
from value_noise3 import value_noise3 as noise
from uv_surface_bake import bake_asset
ROOT=Path(__file__).resolve().parents[2];SIZE=1024
SOURCE=ROOT/'game/assets/models/aether/moss_golem.glb'
OUT=ROOT/'game/assets/models/aether/moss_golem_surfaced.glb'
TEXTURES=ROOT/'game/assets/textures/monsters'
SELECTED=[(0,0),(0,2),(2,0),(3,0),(4,0)]
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
@lru_cache(maxsize=8192)
def cell(x,y,z):
 return (x+.25+.5*noise(x*7,y*7,z*7,11),y+.25+.5*noise(x*7,y*7,z*7,13),z+.25+.5*noise(x*7,y*7,z*7,17))
def fracture(x,y,z):
 x*=1.8;y*=1.8;z*=1.8
 ix,iy,iz=math.floor(x),math.floor(y),math.floor(z);first=second=math.inf
 for dx in [-1,0,1]:
  for dy in [-1,0,1]:
   for dz in [-1,0,1]:
    a,b,c=cell(ix+dx,iy+dy,iz+dz);d=(x-a)**2+(y-b)**2+(z-c)**2
    if d<first:second=first;first=d
    elif d<second:second=d
 return 1-smooth(.012,.085,math.sqrt(second)-math.sqrt(first))
def paint(point,material):
 x,y,z=point
 broad=noise(x*2.4,y*2.4,z*2.4,31)
 grain=noise(x*33,y*33,z*33,43)
 if material==0:
  crack=fracture(x,y,z)*smooth(.20,.48,broad)
  strata=math.sin(y*26+.9*noise(x*4,y*4,z*4,37))
  lichen=smooth(.67,.83,noise(x*9,y*9,z*9,47))
  shade=.80+.26*broad+.10*(grain-.5)+.025*strata
  colour=[v*shade*(1-.49*crack) for v in (129,147,151)]
  colour=[v*(1-lichen*.40)+m*lichen*.40 for v,m in zip(colour,(140,153,102))]
  rough=.70+.15*crack+.08*grain
 else:
  tuft=noise(x*14,y*14,z*14,53)
  shade=.66+.38*broad+.19*grain+.14*tuft
  colour=[v*shade for v in (89,135,65)]
  rough=.84+.10*grain
 return tuple(round(max(2,min(250,v))) for v in colour),(255,round(rough*255),0)
def build():
 return bake_asset(SOURCE,OUT,TEXTURES,ROOT/'tools/art/data/moss_golem_uv.json',ROOT/'build/art/moss-golem-surfaces.json','moss_golem',SELECTED,[0,2],paint,SIZE)
if __name__=='__main__':build()
