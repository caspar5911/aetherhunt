"""UV-only atlas for moss_golem; never roundtrip its rig through an exporter."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from uv_unwrap import unwrap
ROOT=Path(__file__).resolve().parents[2]
unwrap(ROOT/'game/assets/models/aether/moss_golem.glb',[(0, 0), (0, 2), (2, 0), (3, 0), (4, 0)],ROOT/'tools/art/data/moss_golem_uv.json',weld=True)
