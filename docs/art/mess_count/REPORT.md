# Mess Count: PARTIAL — works in game; web frame cost NOT settled; Android UNKNOWN
9,035 tris (was 5,264), 53 bones, 1 material, 1024 albedo/normal/ORM. Clips: idle chop search walk catch
(chop + search seen in game; walk and catch unused by the game). entities autotest 30/30, asset + licence gates pass.
Behaviour (visual only, AI untouched): back always to the player; chops with a 3D chop sound while the count is
wrong; stops and listens within 3.2 m.

| frame ms shown/hidden | corridor | mid | close | side |
|---|---|---|---|---|
| Linux new | 4.96/5.19 | 5.04/4.93 | 5.38/5.14 | 5.30/5.29 |
| Linux old | 5.68/5.39 | 5.15/4.99 | 4.98/4.72 | 5.04/5.13 |
| Web new, 1 run | 9.58/8.79 | 8.26/6.82 | 8.02/6.40 | 7.28/8.05 |
| Web old, 1 run | 8.78/7.83 | 7.02/6.75 | 6.16/7.03 | 6.43/6.80 |

Linux: within noise. Web: the single run shows new slower than old (9-30% by view) but hidden-figure times swing
by the same order, so it proves neither pass nor fail. Repeats failed (browser closed, then stopped for low memory).
To finish: close apps, export both builds with the shot scene as main scene, run artbench.mjs with `who=mess` 3x.
