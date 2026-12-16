# Roll-Caller kill-test: PASS (Linux + desktop web) · Android UNKNOWN
Status WORKING in room 101 at roll call. 12,923 tris, 55 bones, 1 material, 1024 albedo/normal/ORM. Web pck +284 KB.
Frames: before_*.jpg / after_*.jpg. after_corridor.jpg is staged by the harness (the game only shows him in 101).
Clips: still idle scan call accuse walk catch (idle/scan/call/accuse seen in harness or idle; walk, catch not seen in game).

| frame ms, figure shown (old → new) | door | far | mid | close | corridor |
|---|---|---|---|---|---|
| Web, Brave, uncapped, run 2 | 5.21→5.53 | 4.51→4.71 | 3.98→4.16 | 3.99→4.13 | 4.57→4.61 |
| Linux, new: shown/hidden, run 1 | 6.20/5.96 | 6.02/5.79 | 5.22/5.21 | 5.43/5.18 | 5.88/5.86 |

Web delta 1–6% (limit 10%). Web run 1 had the old model slower (7.99 at door): the laptop is noisy, run-to-run swing
(up to ~3 ms) is larger than the model difference. Draw calls -6. Autotests entities (30) and ch5 (17) pass; asset + licence gates pass.

Reproduce: `godot --path . res://tools/art/shot.tscn --write-movie /tmp/rc.avi --fixed-fps 30 -- --act --view=mid`,
`... -- --bench` for frame times. Web bench: temporarily set main_scene to the shot scene, export, `node ~/apps/webtest/artbench.mjs <dir>`
(the export preset now excludes tools/*, so remove that filter for a bench export).
