"""Six original dye atlases; retain source surface variation and shared physical map."""
import json
from pathlib import Path
from PIL import Image
from build_equipment_surfaces import SWATCHES
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'game/assets/textures/equipment'
def build():
 families=json.loads((ROOT/'game/client/hunter/gear_styles.gd').read_text().split('const FAMILIES := ',1)[1])
 with Image.open(OUT/'equipment_albedo.png') as source:
  for species,style in families.items():
   colours=[style[k] for k in ['primary','dark','light','accent','primary','dark','primary','light']]
   image=Image.new('RGB',source.size)
   for y in range(image.height):
    for x in range(image.width):
     cell=y//128*4+x//128;original=SWATCHES[cell][1]
     variation=sum(source.getpixel((x,y)))/sum(original)
     base=tuple(int(colours[cell][i:i+2],16) for i in (0,2,4))
     image.putpixel((x,y),tuple(max(1,min(254,round(v*variation))) for v in base))
   image.save(OUT/('gear_'+species+'.png'))
if __name__=='__main__':build()
