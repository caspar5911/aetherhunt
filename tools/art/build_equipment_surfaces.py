"""Original small, shared PBR atlas. No downloads or AI imagery. Run before equipment export."""
import math
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'game/assets/textures/equipment'
# colour (sRGB byte values), roughness, metallic. One 512x256 atlas / two RGB images.
SWATCHES=[('cloth',(30,83,86),.90,0),('leather',(74,49,35),.64,0),('ivory',(185,193,171),.39,.70),('bronze',(161,119,58),.42,.78),('jade',(34,94,91),.45,.48),('iron',(53,67,74),.40,.80),('violet',(77,57,99),.90,0),('linen',(151,161,144),.91,0)]
def build():
 OUT.mkdir(parents=True,exist_ok=True)
 albedo=Image.new('RGB',(512,256));orm=Image.new('RGB',(512,256))
 for cell,(name,colour,rough,metal) in enumerate(SWATCHES):
  for y in range(128):
   for x in range(128):
    u=x/128*math.tau;v=y/128*math.tau
    patches=(math.sin(u*2+math.sin(v))*math.cos(v*3)+.5*math.sin(u*5-v*2))/1.5
    fine=math.sin(u*24)*math.sin(v*24) if name in ['cloth','violet','linen'] else .4*math.sin(u*11+v*3)
    variation=.035*patches+.012*fine
    colour_pixel=tuple(round(max(1,min(254,c*(1+variation)))) for c in colour)
    px=cell%4*128+x;py=cell//4*128+y
    albedo.putpixel((px,py),colour_pixel)
    orm.putpixel((px,py),(255,round(max(.25,min(.96,rough+.025*patches))*255),round(metal*255)))
 albedo.save(OUT/'equipment_albedo.png');orm.save(OUT/'equipment_orm.png')
 print('EQUIPMENT_ATLAS',albedo.size,len(SWATCHES),'swatches')
if __name__=='__main__':build()
