"""Atlas of the explicitly crest-fitted Bristleback; retain original rig, body and motion."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from uv_unwrap import unwrap
from fit_bristleback_crest import fit,PREPARED
ROOT=Path(__file__).resolve().parents[2]
SELECTED=[(i,0) for i in range(14)]+[(14,i) for i in [0,1,3,4,6]]+[(15,0),(16,0)]
fit()
unwrap(PREPARED,SELECTED,ROOT/'tools/art/data/bristleback_uv.json',weld=True)
