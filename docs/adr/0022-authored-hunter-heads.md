# ADR 0022: original hunter heads over the existing motion rigs

Status: accepted preview implementation under delegated redesign.

Three kits used the same hooded head and crude block-like eyes. Author fitted original head profiles, facial landmarks and kit hair/head-trim silhouettes while retaining the existing body, humanoid skeleton, motion, hand contacts and gear rules. Avoid a full-body/rig replacement for this task; simply recolouring the original head would preserve its unreadable features.

Use explicit metre-space topology authored in Blender Python, skin rigidly to Head, delete the old source head, and remove the two hood trim pieces that would float before the new face. Skin colour matches the existing body material. Batch the landmark/hair palette into corner vertex colours on one matte Head_Authored surface. Godot retains COLOR_0 but does not enable the material colour flag here, so the existing per-instance hunter renderer explicitly enables it. Actual actor tests/captures verify that behaviour; source shared material remains untouched.

Existing animation samples, bone transforms, non-head mesh transforms/triangle corner attributes and skin binds are pinned to source cda9860. Compare UVs numerically within1e-6 because export jitter made exact rounded hashes brittle. Intentional head/head-trim changes are excluded; body/boots armour is included. Regenerate current head/full framing envelopes and actual runtime portraits.

Original stylised anatomy is an improvement over the source cubes/hoods, not proof of commercial character-art quality, facial animation or a complete full-body redesign. Native performance/player acceptance remain separate gates. No save/content/network protocol/model endpoint or live infrastructure change.
