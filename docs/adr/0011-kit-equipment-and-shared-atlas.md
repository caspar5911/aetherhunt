# 0011 - Weapon loadout equipment and shared surface atlas

Status: accepted, 2026-12-03.

Replace only old added accessory shells with original fitted plate profiles/wrapped shoulders and split garments over recorded CC0 bodies/rigs. Different loadouts share a palette and atlas but have distinct lengths/armor weight. Blend cloth to Body and the corresponding thigh offline; retain authoritative contact motion and avoid runtime cloth simulation.

One shared original albedo/ORM pair gives material-family variation without many added surfaces. Preserve packed texture factors in runtime material duplication. Rebuild from original body/motion source: roundtripping a baked GLB failed pose preservation, so that shortcut is unsupported. Actual skin/UV/winding/material/budget checks, before/after pose comparisons and rendered inspection govern acceptance. Device performance and finished artistic quality remain separate gates.
