"""Original seamless moss/soil/litter surface data; no downloaded imagery or new dependencies.
Detail RGBA = moss tone / earth tone / litter coverage / roughness variation.
Relief RGB = encoded shallow world-X/Y-up/Z normal from authored scalar height, not geometry AO.
"""
import math,json
from pathlib import Path
from PIL import Image,ImageDraw
from tile_noise2 import tile_noise2 as noise
ROOT=Path(__file__).resolve().parents[2];SIZE=512;METRES=8.0
def byte(v):return round(max(0,min(1,v))*255)
def build(folder=None):
 folder=Path(folder) if folder else ROOT/'game/assets/textures/terrain';folder.mkdir(parents=True,exist_ok=True)
 n=SIZE;scale=2;large=n*scale
 leaves=Image.new('L',(large,large));leaf_draw=ImageDraw.Draw(leaves)
 blades=Image.new('L',(large,large),255);blade_draw=ImageDraw.Draw(blades)
 for iy in range(14):
  for ix in range(14):
   u=(ix+.15+.7*noise(ix/17,iy/17,17,11))/14;v=(iy+.15+.7*noise(ix/17,iy/17,17,13))/14
   angle=noise(ix/17,iy/17,17,17)*math.tau
   for branch in range(3):
    direction=angle+(branch-1)*.65;length=(.10+.10*noise(ix/17,iy/17,17,19))/METRES
    points=[]
    for step in range(7):
     t=step/6;a=direction+.35*t
     points.append(((u+math.cos(a)*length*t)*large,(v+math.sin(a)*length*t)*large))
    for dx in [-large,0,large]:
     for dy in [-large,0,large]:blade_draw.line([(x+dx,y+dy) for x,y in points],fill=195,width=2)
 for iy in range(10):
  for ix in range(10):
   u=(ix+.1+.8*noise(ix/13,iy/13,13,31))/10;v=(iy+.1+.8*noise(ix/13,iy/13,13,37))/10
   angle=noise(ix/13,iy/13,13,41)*math.tau;length=(.23+.13*noise(ix/13,iy/13,13,43))/METRES;width=(.045+.025*noise(ix/13,iy/13,13,47))/METRES
   def point(t,side):
    x=(t-.5)*length;y=side*math.sin(math.pi*t)*width+.12*length*math.sin(math.pi*t)
    return ((u+math.cos(angle)*x-math.sin(angle)*y)*large,(v+math.sin(angle)*x+math.cos(angle)*y)*large)
   polygon=[point(i/10,1) for i in range(11)]+[point(i/10,-1) for i in range(10,-1,-1)]
   for dx in [-large,0,large]:
    for dy in [-large,0,large]:
     leaf_draw.polygon([(x+dx,y+dy) for x,y in polygon],fill=225)
     leaf_draw.line([(point(t,0)[0]+dx,point(t,0)[1]+dy) for t in [.05,.3,.6,.9]],fill=90,width=1)
 leaves=leaves.resize((n,n),Image.Resampling.LANCZOS);blades=blades.resize((n,n),Image.Resampling.LANCZOS)
 lp=leaves.load();bp=blades.load();detail=bytearray(n*n*4);height=[]
 for y in range(n):
  for x in range(n):
   u=(x+.5)/n;v=(y+.5)/n
   moss=(.29+.40*noise(u,v,8,61)+.27*noise(u,v,32,67))*(.65+.35*bp[x,y]/255)
   earth=.18+.45*noise(u,v,64,71)+.35*noise(u,v,16,73)
   leaf=lp[x,y]/255;rough=.22+.47*noise(u,v,8,79)+.25*earth
   at=(y*n+x)*4;detail[at:at+4]=bytes((byte(moss),byte(earth),lp[x,y],byte(rough)))
   height.append(.065*moss+.012*earth+.002*leaf)
 relief=bytearray(n*n*3);spacing=METRES/n
 for y in range(n):
  for x in range(n):
   dx=(height[y*n+(x-1)%n]-height[y*n+(x+1)%n])/(2*spacing)
   dz=(height[((y-1)%n)*n+x]-height[((y+1)%n)*n+x])/(2*spacing)
   length=math.sqrt(dx*dx+1+dz*dz);normal=(dx/length,1/length,dz/length)
   at=(y*n+x)*3;relief[at:at+3]=bytes(byte(c*.5+.5) for c in normal)
 Image.frombytes('RGBA',(n,n),bytes(detail)).save(folder/'ground_detail.png')
 Image.frombytes('RGB',(n,n),bytes(relief)).save(folder/'ground_relief.png')
 report={'size':n,'world_repeat_metres':METRES,'texels_per_metre':n/METRES,'leaf_coverage':sum(v>90 for v in leaves.tobytes())/(n*n),'png_bytes':sum((folder/f'ground_{name}.png').stat().st_size for name in ['detail','relief'])}
 print(json.dumps(report));return report
if __name__=='__main__':build()
