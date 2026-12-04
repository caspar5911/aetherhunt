# 0023: Author one complete Vanguard body target before extending the roster

Date:2026-12-04. Status:accepted for this development preview; commercial art acceptance stays open.

The previous hunter had new heads and equipment colours but still read as generic cloth, balloon trousers and a rounded shield. More recolouring would retain those forms. Replacing the full rig would add avoidable contact/animation risk.

Author the whole Vanguard outfit and weapon silhouette over the existing rig: curved ivory layered armour, asymmetric shoulders, long jade coat, fitted trousers/boots, leather gloves, tapered low sword and pointed-oval shield with mounted rear grip. One built-in generated concept is stored outside game resources with exact prompt; actual 3D art must stand on its own in engine captures. Other kits remain unchanged until this representative is evaluated.

Preserve skeleton, source head/torso/hands geometry, all non-upper-limb curves and original attack contact samples. The intentional exceptions are outfit/lower-body/weapon meshes, glove UV/material and upper-limb Ready/unguarded locomotion/attack-transition curves. A frozen git-verified a6af053 contract protects those retained invariants, including non-glove torso UV/materials; it does not replace old golden data with redesigned outputs. Other three kits stay byte-identical.

Physical atlas ivory becomes rough low-metallic enamel in a Vanguard-only ORM; other pixels and shared family albedos remain unchanged. A neutral cyan chest core stays separate from family-dyed armour. No simulation, authority, protocol, progression, endpoint or serving change. Increased outfit geometry and one extra core/grip surface are explicit costs; no native FPS/heat claim without the unavailable POCO. Full native/player/full-roster/world/commercial quality gates remain open.
