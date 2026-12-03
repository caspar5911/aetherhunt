"""Offline continuous hexagonal scale boundaries; coordinator replacement for rejected GLM proposal."""
import math
def scale_groove(x,z,spacing=.20):
 if not spacing>0:raise ValueError('positive scale spacing required')
 height=spacing*math.sqrt(3)/2
 row=math.floor(z/height);distances=[]
 for r in range(row-1,row+3):
  offset=(r%2)*spacing/2;column=math.floor((x-offset)/spacing)
  for c in range(column-1,column+3):
   distances.append(math.hypot(x-(c*spacing+offset),z-r*height))
 distances.sort();gap=distances[1]-distances[0]
 t=max(0,min(1,(gap-spacing*.035)/(spacing*.085)))
 return 1-t*t*(3-2*t)
