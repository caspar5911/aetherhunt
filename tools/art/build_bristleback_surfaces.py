"""Original warm hide/fur, nose, ivory and hoof albedo/roughness over original body and the explicitly fitted crest.
Coordinates are source metres: x across body, y height, +z toward snout.
GLM supplied reviewed clump-mask math; all art fields and integration are authored here.
"""
import math
from pathlib import Path
from value_noise3 import value_noise3 as noise
from fur_clump import fur_clump
from uv_surface_bake import bake_asset
from fit_bristleback_crest import fit,PREPARED
ROOT=Path(__file__).resolve().parents[2];SIZE=1024
SOURCE=PREPARED
OUT=ROOT/'game/assets/models/aether/bristleback_surfaced.glb'
TEXTURES=ROOT/'game/assets/textures/monsters'
SELECTED=[(i,0) for i in range(14)]+[(14,i) for i in [0,1,3,4,6]]+[(15,0),(16,0)]
MATERIALS=[0,1,2,3,5,7]
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def mix(a,b,t):return [x*(1-t)+y*t for x,y in zip(a,b)]
def paint(point,material):
 x,y,z=point;broad=noise(x*2.8,y*2.8,z*2.8,71);grain=noise(x*28,y*28,z*28,73)
 if material in [2,5]:
  head=smooth(1.1,1.9,z)
  u=x*23+y*9.1+.16*math.sin(z*2)
  v=(-z*18-y*7)*(1-head)+(z*24-y*6)*head
  fur=fur_clump(u,v,19)
  saddle=smooth(1.6,2.5,y)*(1-smooth(.1,1.5,abs(x)))*(1-head*.75)
  lower=1-smooth(.35,1.15,y)
  base=mix((148,91,53),(74,47,35),saddle*.82)
  base=mix(base,(74,50,39),lower*.8)
  shoulder=math.exp(-((z-.45)/.85)**2)*smooth(.48,1.12,abs(x))*smooth(.9,1.7,y)
  base=mix(base,(181,124,72),shoulder*.50)
  if material==5:base=mix(base,(175,113,61),.26)
  shade=.89+.17*broad+.08*(grain-.5)
  colour=[c*shade+(fur-.22)*10 for c in base]
  # Sparse broad pigment streaks support the face/shoulder masses at game scale.
  stripe=(1-smooth(.055,.11,abs(abs(x)-(.38+.12*math.sin(z*3))))) * head * smooth(1.2,1.65,y)
  colour=mix(colour,(110,61,37),stripe*.25)
  rough=.79+.12*grain+.035*fur
 elif material==0:
  strand=.5+.5*math.sin(x*72+z*15+3*noise(x*8,y*8,z*8,79))
  edge=smooth(2.55,3.25,y)
  colour=mix((47,37,32),(83,65,44),edge*.62)
  colour=[c*(.91+.14*broad)+(strand-.5)*8 for c in colour];rough=.85+.10*grain
 elif material==1:
  root=1-smooth(1.08,1.70,y)
  colour=mix((225,211,171),(143,111,66),root*.70)
  growth=math.sin((y+z*.35)*65+noise(x*8,y*8,z*8,83)*2)
  colour=[c*(.97+.025*growth+.035*broad) for c in colour];rough=.50+.14*grain
 elif material==3:
  crease=.5+.5*math.sin(x*31+y*28+2*noise(x*7,y*7,z*7,89))
  colour=[c*(.88+.16*broad)+(grain-.5)*10 for c in (126,73,65)]
  colour=[c*(1-.07*crease) for c in colour];rough=.54+.14*grain
 elif material==7:
  growth=.5+.5*math.sin(y*85+.8*noise(x*9,y*9,z*9,97))
  wear=1-smooth(.05,.22,y)
  colour=mix((49,44,36),(94,77,55),wear*.45)
  colour=[c*(.88+.16*broad)+(growth-.5)*8 for c in colour];rough=.64+.16*grain
 else:raise ValueError('Unexpected painted material '+str(material))
 return tuple(round(max(2,min(250,c))) for c in colour),(255,round(max(.25,min(.98,rough))*255),0)
def build():
 fit(out=SOURCE)
 return bake_asset(SOURCE,OUT,TEXTURES,ROOT/'tools/art/data/bristleback_uv.json',ROOT/'build/art/bristleback-surfaces.json','bristleback',SELECTED,MATERIALS,paint,SIZE)
if __name__=='__main__':build()
