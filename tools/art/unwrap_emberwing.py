"""UV-only atlas for emberwing; never roundtrip its rig through an exporter."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from uv_unwrap import unwrap
ROOT=Path(__file__).resolve().parents[2]
unwrap(ROOT/'game/assets/models/monster_emberwing.glb',[(0, 0), (0, 1)],ROOT/'tools/art/data/emberwing_uv.json')
