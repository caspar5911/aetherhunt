"""Original tileable forest material family. RGBA albedo/roughness + tangent normal.
Offline stdlib/Pillow only; no baked lighting, downloads or runtime procedural texture work.
"""
import math,json
from pathlib import Path
from PIL import Image,ImageDraw
from tile_noise2 import tile_noise2 as noise
from bark_groove import bark_groove
ROOT=Path(__file__).resolve().parents[2]
SIZE=512

def byte(x):return round(max(0,min(1,x))*255)

def field(kind,u,v):
 n=noise(u,v,8,103);fine=noise(u,v,48,107);broad=noise(u,v,3,109)
 if kind=='endgrain':
  radius=math.hypot(u-.5,v-.5)*2;angle=math.atan2(v-.5,u-.5)
  growth=.5+.5*math.sin(radius*math.tau*19+.35*math.sin(angle*5))
  tone=.71+.13*growth+.035*fine
  return (tone,tone*.81,tone*.52),.88,.0007*growth
 if kind=='foliage':
  # Grouped, overlapping pointed leaf marks baked opaque into the crown surface.
  xx=(u*10)%1;yy=(v*10)%1
  leaf=max(0,1-abs(xx-.5)*2-abs(yy-.5)*1.3)
  vein=math.exp(-((xx-.5)/.035)**2)*max(0,1-abs(yy-.5)*2)
  tone=.76+.12*(broad-.5)+.1*leaf-.07*vein+.04*(fine-.5)
  return (tone*.91,tone,tone*.88),.91,.002*leaf
 if kind=='water':
  radius=math.hypot(u-.5,v-.5)*2
  ring=.5+.5*math.sin(radius*math.tau*9+.2*math.sin(math.tau*u*2))
  edge=max(0,min(1,(radius-.15)/.85))
  return (.08+.16*edge+.035*ring,.32+.21*edge+.035*ring,.31+.18*edge+.025*ring),.24,.0003*ring
 if kind=='stone':
  # Several independently wandering hairline fractures, sparse lichen and mineral grain.
  warp=.08*math.sin(math.tau*v)+.035*math.sin(math.tau*(2*v+u))
  fissure=max(0,1-abs(math.sin(math.pi*(3*u+warp)))/.065)**2
  cross=max(0,1-abs(math.sin(math.pi*(2*v+.1*math.sin(math.tau*u))))/.04)**2
  crack=max(fissure*(.25+.75*noise(u,v,6,131)),cross*.6)
  lichen=max(0,(n-.63)/.37)*(.4+.6*fine)
  tone=.77+.13*(broad-.5)+.1*(fine-.5)-.24*crack
  color=(tone-.07*lichen,tone+.035*lichen,tone-.1*lichen)
  return color,.78+.12*n,.012*n+.0015*fine-.002*crack
 groove=bark_groove(u*7+.025*math.sin(math.tau*v),v)
 fibers=.5+.5*math.sin(math.tau*(u*41+.14*math.sin(math.tau*v)))
 tone=.76+.22*(broad-.5)+.08*(fine-.5)-.12*groove+.025*fibers
 return (tone,tone*.86,tone*.68),.86+.09*n,.007*n-.0015*groove+.0005*fibers

def build(folder=None):
 folder=Path(folder) if folder else ROOT/'game/assets/textures/landmarks';folder.mkdir(parents=True,exist_ok=True)
 report={}
 for kind in ['stone','bark','water','endgrain','foliage']:
  pixels=bytearray(SIZE*SIZE*4);heights=[]
  for y in range(SIZE):
   for x in range(SIZE):
    color,rough,height=field(kind,(x+.5)/SIZE,(y+.5)/SIZE)
    i=(y*SIZE+x)*4;pixels[i:i+4]=bytes([*(byte(c) for c in color),byte(rough)]);heights.append(height)
  normals=bytearray(SIZE*SIZE*3)
  for y in range(SIZE):
   for x in range(SIZE):
    # One-metre UV repeat, OpenGL tangent normal (+Y up in texture coordinates).
    dx=(heights[y*SIZE+(x-1)%SIZE]-heights[y*SIZE+(x+1)%SIZE])*SIZE*.5
    dy=(heights[((y-1)%SIZE)*SIZE+x]-heights[((y+1)%SIZE)*SIZE+x])*SIZE*.5
    length=math.sqrt(dx*dx+dy*dy+1)
    i=(y*SIZE+x)*3;normals[i:i+3]=bytes(byte(c*.5+.5) for c in (dx/length,dy/length,1/length))
  Image.frombytes('RGBA',(SIZE,SIZE),bytes(pixels)).save(folder/(kind+'_surface.png'))
  Image.frombytes('RGB',(SIZE,SIZE),bytes(normals)).save(folder/(kind+'_normal.png'))
  report[kind]={'size':SIZE,'repeat_metres':1,'png_bytes':sum((folder/(kind+'_'+suffix+'.png')).stat().st_size for suffix in ['surface','normal'])}
 # Original small emblem/cloth graphic, independent of any commercial game marks.
 n=256;image=Image.new('RGBA',(n,n),(38,99,99,255));d=ImageDraw.Draw(image)
 d.rectangle((8,7,247,248),outline=(180,159,102,255),width=5)
 d.rectangle((18,17,237,238),outline=(84,141,130,255),width=2)
 d.polygon([(128,45),(182,106),(169,160),(128,201),(87,160),(74,106)],fill=(197,190,143,255))
 d.polygon([(128,63),(163,109),(152,151),(128,177),(104,151),(93,109)],fill=(35,96,93,255))
 d.polygon([(128,84),(142,115),(128,148),(114,115)],fill=(119,199,180,255))
 image.save(folder/'camp_banner.png')
 print(json.dumps(report));return report
if __name__=='__main__':build()
