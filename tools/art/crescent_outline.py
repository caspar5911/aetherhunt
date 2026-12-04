"""Parent takeover: original GLM worker returned no code. Offline tapered crescent outline."""
import math

def sample_crescent(count,start,end,radius,width):
 if type(count) is not int or not 3<=count<=64:raise ValueError('count3..64 required')
 if any(type(x) not in (int,float) for x in (start,end,radius,width)):raise ValueError('finite real inputs required')
 try:valid=all(math.isfinite(x) for x in (start,end,radius,width))
 except OverflowError:valid=False
 if not valid:raise ValueError('finite real inputs required')
 span=end-start
 if not math.isfinite(span) or not .1-1e-12<=span<=math.pi*1.9+1e-12:raise ValueError('positive angular span .1..1.9pi required')
 if not radius>0 or not radius*1e-12<width<radius:raise ValueError('resolvable positive width below radius required')
 span=max(.1,min(math.pi*1.9,span))
 start%=math.tau
 outer=[];inner=[]
 for i in range(count):
  t=i/(count-1);angle=start+span*t
  local=width*(1-.82*t*t*(3-2*t))*.5
  for edge,r in [(outer,radius+local),(inner,radius-local)]:edge.append((r*math.cos(angle),r*math.sin(angle)))
 result=outer+list(reversed(inner))
 if not all(math.isfinite(c) for p in result for c in p) or len(set(result))!=2*count:raise ValueError('unresolvable crescent coordinates')
 return result
