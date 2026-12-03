# 0009 - Tick-sampled hunter motion

Status: accepted, 2026-12-03.

Generic fixed-speed clips did not align weapons with damage ticks, guard moved a hidden proxy, and hit-stop froze only prototype tweens. Use a role motion catalog and a manual AnimationPlayer presenter. A pure sampler maps actual combat phase ticks onto authored contact and recovery. Simulation remains authoritative; interruption and actual visible skeleton pose are tested through real scenes. Terminal results alone allow presentation-local elapsed ticks so final recovery/death can finish after simulation stops.

Original weapons and keyed motion are exported offline over the recorded CC0 bodies/rigs. Preserve static imported channels and validate skinned bounds/hand contacts. No runtime generation, animation-authoritative combat or network schema changes. Device measurements remain a separate acceptance gate.
