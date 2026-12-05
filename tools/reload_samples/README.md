# Pārlādēšanas paraugu mērījumi (0.99.23)

Lietotāja atsūtītie FPS animāciju arhīvi (2026-11-19) izmantoti **tikai mērījumiem** — modeļi, faktūras un animācijas spēlē netiek ievesti.

Rīki:
- `fbx_dump.gd` — `godot --headless -s fbx_dump.gd -- <fails.fbx>` (vide `DUMP_OUT=<izvads.json>`): ielādē FBX ar Godot `FBXDocument`, atskaņo katru animāciju ik pēc 1/20 s un izraksta plaukstu, magazīnas, aizslēga un ieroča kaulu/mezglu vietas.
- `analyze.py`, `series.py` — attālumi no sākuma stāvokļa ieroča telpā (`python3 -I series.py akm "mag1|Reload" L_Hand,R_Hand,mag1,bolt weapon 3`).

Nomērītais (laika daļas no 0 līdz 1):

| Paraugs | Animācija, garums | Kas notiek |
|---|---|---|
| akm-reload-animation (`AK_fps_animation.fbx`) | `mag1|Reload`, 4,35 s | kreisā plauksta atstāj priekšložu 0–0,10; satver magazīnu, aizture 0,10–0,31; vecā magazīna ārā 0,31–0,48 (kauls `mag1` aiziet ~24 vienības); jaunā iekšā 0,52–0,76; plauksta atpakaļ 0,76–0,90. Labā plauksta gandrīz nekustas. |
| rifle-animated (`arms@rifle.fbx`) | `CINEMA_4D_Main`, 8,07 s (vairākas darbības pēc kārtas) | pilnā pārlādēšana 0,4–3,0 s (≈2,6 s): magazīna ārā līdz 1,4 s, jaunā iekšā 1,8–2,0 s, aizslēga rokturis 2,2–2,6 s; taktiskā 3,2–5,0 s (≈1,8 s) bez roktura. |
| fps-animations-fn-502-tactical (`FPS_Anims.fbx`) | `FN_ReloadFull`, 2,98 s; `FN_Reload`, 1,98 s | magazīna ārā 0,05–0,15, jaunā iekšā līdz ~0,45, aizslēgs 0,45–0,80. |
| sniper-animated, heavyrifle-animated | `CINEMA_4D_Main` 6,83 s / 8,87 s | magazīnas un aizslēga posmi (aptveres šautenei paraugu nav). |

Ko no tā ņem spēle (`project/scripts/reload_motion.gd`): magazīnu maina kreisā roka, labā paliek uz roktura; secība un daļas — pēc AKM un šautenes parauga; magazīnu ieroču laiks 2,6 s (šautenes pilnā pārlādēšana). Mauser 98k / Mosina aptvere un MG 34 lente — pēc ieroču uzbūves, laiki ir spēles iecere.
