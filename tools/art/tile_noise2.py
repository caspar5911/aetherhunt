"""Coordinator replacement for an incomplete GLM proposal with an incorrect one-unit period.
Periodic quintic 2D value field for offline authored textures; ordinary float tolerance applies.
"""
import math
from functools import lru_cache
MASK=(1<<64)-1
@lru_cache(maxsize=16384)
def _lattice(x,y,seed):
 h=(x*0x9E3779B97F4A7C15+y*0xC2B2AE3D27D4EB4F+seed)&MASK
 h=((h^(h>>30))*0xBF58476D1CE4E5B9)&MASK
 h=((h^(h>>27))*0x94D049BB133111EB)&MASK
 return ((h^(h>>31))>>11)/(1<<53)
def tile_noise2(u,v,cells,seed=0):
 if type(cells) is not int or not 2<=cells<=64:raise ValueError('cells must be integer2..64')
 if type(seed) is not int:raise TypeError('seed must be integer')
 if any(type(p) not in (int,float) or not math.isfinite(p) for p in (u,v)):raise ValueError('finite numeric coordinates required')
 x=(u%1)*cells;y=(v%1)*cells;ix=math.floor(x);iy=math.floor(y);fx=x-ix;fy=y-iy
 def fade(t):return t*t*t*(t*(t*6-15)+10)
 a=fade(fx);b=fade(fy)
 p=_lattice(ix%cells,iy%cells,seed);q=_lattice((ix+1)%cells,iy%cells,seed)
 r=_lattice(ix%cells,(iy+1)%cells,seed);s=_lattice((ix+1)%cells,(iy+1)%cells,seed)
 return (p+(q-p)*a)*(1-b)+(r+(s-r)*a)*b
