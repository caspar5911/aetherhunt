"""Deterministic physical data for Vanguard ivory enamel; source albedo/palette remains shared."""
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'game/assets/textures/equipment/vanguard_orm.png'
def build():
 with Image.open(OUT.parent/'equipment_orm.png') as image:
  image=image.convert('RGB')
  for y in range(128):
   for x in range(256,384):
    ao,rough,metal=image.getpixel((x,y));image.putpixel((x,y),(ao,min(255,rough+23),31))
  image.save(OUT)
if __name__=='__main__':build()
