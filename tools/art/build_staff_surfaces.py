"""Original staff physical derivative: enamel ivory and matte dark trouser swatch."""
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[2]
def build():
 p=ROOT/'game/assets/textures/equipment';image=Image.open(p/'vanguard_orm.png').convert('RGB')
 for y in range(128,256):
  for x in range(128,256):
   ao,rough,metal=image.getpixel((x,y));image.putpixel((x,y),(ao,230,0))
 image.save(p/'staff_orm.png')
 albedo=Image.open(p/'equipment_albedo.png').convert('RGB')
 for y in range(128,256):
  for x in range(384,512):
   base=albedo.getpixel((x,y));albedo.putpixel((x,y),tuple(min(255,round(c*s)) for c,s in zip(base,[1.42,1.29,1.25])))
 albedo.save(p/'staff_albedo.png')
if __name__=='__main__':build()
