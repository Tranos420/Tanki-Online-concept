# Milestone 22 — implementarea cerințelor din `Marcaj lipit(2).md`

Milestone 22 continuă direct proiectul Milestone 21. Sistemele deja funcționale nu au fost reconstruite, iar schimbările sunt limitate la cerințele din specificație. Proiectul rămâne Godot 4.7.1 Standard, typed GDScript, Jolt Physics, renderer Compatibility și Windows-first.

## Fișiere principale modificate

- `scripts/weapons/plasma_projectile.gd` — Twins fără sfera procedurală luminoasă.
- `config/weapons/{twins,firebird,thunder,railgun}_m*.tres` — balans M0/M1/M2.
- `scripts/weapons/hitscan_weapon.gd` — verificare globală a obstrucției gurii țevii.
- `scripts/tanks/tank_controller.gd` — păstrarea impulsului la contact și explozia fizică mică a wreck-ului.
- `scripts/gameplay/game_mode_manager.gd` — moarte/fade, sirenă Gold Box, spawn sigur și două operațiuni offline.
- `scripts/gameplay/team_objective_controller.gd` — steaguri, standuri, puncte și notificări originale.
- `scripts/maps/test_course_manager.gd` — rute CTF/CP deschise și două hărți offline noi.
- `scripts/ai/combat_bot_controller.gd` — reacție, țintire după armă, cover, supplies și stuck recovery în două faze.
- `scripts/audio/tank_engine_audio.gd` — tranziție completă acceleration → moving loop.
- `scripts/ui/battle_menu.gd` — categoriile `NORMAL`, `TESTING`, `OFFLINE`.
- `scripts/assets/runtime_asset_loader.gd` — decodare runtime pentru asset-urile originale incluse raw în PCK.
- `tools/import_m22_assets.cjs`, `tools/build_m22_pck.mjs`, `tools/embed_pck.mjs` — import repetabil și export Windows embedded.

## Asset-uri originale folosite

Sursa este `terminal-cs/TO-Assets`, commit `55f1377054177d1bdaaf19dfae56cb98b02a5303`. Sursele folosite sunt păstrate în `external/TO-Assets`, iar copiile/conversiile runtime în `assets/local_generated`.

- CTF: `flag_blue.png`, `flag_red.png`, standurile originale albastre/roșii și cele patru sunete Flag Taken/Dropped/Returned/Captured.
- Control Points: cercurile blue/neutral/red, texturile pedestal blue/neutral/red și cele opt notificări ally/enemy.
- Gold Box: sirena originală `Battle/Boxes/Sirens/NY__Siren.mp3`.
- Hărți: antenă, defense point, bridge și big rock, convertite din `.3ds` în `.glb`, cu texturile originale.
- Thunder: efectele originale `shot.png` și `fire.png` pentru toate cele trei modificări, fără sprite generic substituit.
- Twins: spritesheet-urile originale de proiectil/impact existente în M21, fără core procedural suplimentar.

## Valori de balans

| Armă | M0 | M1 | M2 |
|---|---:|---:|---:|
| Firebird direct damage / tick | 15.5 | 20.0 | 23.0 |
| Firebird burn DPS | 16.0 | 20.0 | 24.0 |
| Thunder damage | 122 | 158 | 188 |
| Thunder reload (s) | 3.30 | 3.00 | 2.70 |
| Thunder splash radius (m) | 8.8 | 10.0 | 11.4 |
| Thunder splash multiplier | 0.62 | 0.66 | 0.70 |
| Thunder turret rotation (°/s) | 40 | 43 | 46 |
| Railgun damage | 235 | 275 | 300 |
| Railgun reload (s) | 5.10 | 4.75 | 4.45 |
| Railgun turret rotation (°/s) | 38 | 41 | 44 |

Thunder păstrează self-damage apropiat (`0.34 / 0.36 / 0.38`). Muzzle-ul Thunder este mai mic decât impactul, iar ambele sunt plasate la `MuzzlePoint`. Railgun rămâne fără pitch mecanic; încetinirea se aplică numai rotației turetei.

## Fizică, coliziuni și moarte

- Contactul tank–tank nu mai impune viteza de mers care elimina inerția. Controllerul păstrează target speed-ul curent și aplică un prag minim de push scalat cu rădăcina raportului de masă.
- Forța la contact rămâne scalată după masa hull-urilor, astfel Mammoth mută mai ușor Wasp decât invers.
- La 0 HP se blochează controlul și focul, dar wreck-ul rămâne solid și fizic.
- Wreck-ul primește un impuls mic real, scalat după impact și masă, apoi materialul destroyed rămâne vizibil aproximativ două secunde.
- Fade-ul durează 1.60 s și păstrează fețele/interioarele vizibile. Ghost/pass-through apare numai după respawn.
- Spawn-urile bot sunt proiectate pe sol și mutate în opt poziții alternative dacă zona este ocupată; aceasta repară inclusiv spawn-ul problematic din Green Sector.

## Arme și obstrucția gurii țevii

Înainte de flash, proiectil, beam sau charge Railgun, se face un raycast de la ancora turetei până puțin după `MuzzlePoint`, exclusiv pe geometria world. Dacă peretele/blocul intersectează țeava, lovitura se oprește acolo, impactul și splash-ul se aplică pe obstacol, iar nimic nu apare sau nu lovește prin perete.

Twins folosește sprite-ul original drept proiectil complet; lumina punctuală a fost redusă la `0.045`, range `1.55`, alpha `0.82`. Nu s-a mărit dimensiunea projectile/impact.

## AI

- reacție diferită la target nou și după alertă;
- lead diferit pentru proiectile, Thunder splash, Railgun charge și hitscan;
- Firebird apropie natural botul de raza utilă;
- Railgun folosește toleranță de aim mai strictă, Thunder țintește partea joasă a hull-ului pentru splash;
- decizie utility pentru attack/defend/follow/retreat/reposition/cover/supply/flank/protect;
- cover sampling în zece direcții, ales numai când geometria întrerupe linia către adversar;
- target lock și line-of-sight păstrate;
- stuck recovery: reverse cu steer, apoi ieșire înainte pe același unghi; convoy păstrează și route recovery-ul existent.

## Audio

- Clipul original de acceleration pornește la throttle onset sau schimbarea direcției.
- Moving loop intră numai între 62% și 94% din durata clipului, cu crossfade gradual.
- La eliberarea accelerației, clipul face release rapid către -60 dB în loc să fie tăiat sau sărit.
- Gold Box redă sirena originală la alertă.
- CTF și CP redau notificările originale pentru schimbările de stare.
- Replicile noi ale celor două operațiuni sunt text radio; nu a fost inventată voce care să imite un asset original inexistent.

## Hărți și moduri reparate

- CTF are două poduri late cu treaptă de numai 0.22 m și standurile originale rămân la bază când steagul este transportat.
- Control Points nu mai are divizoarele centrale care formau buzunare de collider lângă punctul B.
- Meniul separă clar luptele normale, pistele de test și operațiunile offline.

## Livrabile offline distincte

### Green Sector II — Echo Facility

Continuare separată în 6 capitole: explorarea antenei, primul contact, accesul pe pod, ambuscada cu fals rescue beacon, lupta cu Echo Core Warden și întoarcerea la extraction. Include companionul Scout Mircea II și geometrie originală Tanki pentru antenă, defense point, pod și stânci.

### Operation Blackout — Seven Acts

Operațiune separată și mai mare:

1. Infiltration la Outer Grid.
2. First Contact.
3. Escalation, secure Spillway și un supply cache secundar opțional pe ruta laterală.
4. Twist: codul de extraction/IFF a fost compromis; apare companionul Lia.
5. Major Battle în două valuri și din direcții diferite, cu patru roluri de adversar.
6. Finale cu Blackout Commander și două gărzi.
7. Ending și întoarcere la South Exit.

Fiecare schimbare majoră de zonă actualizează checkpoint-ul de respawn. Harta are cinci combat spaces tematizate separat (staging grove, outer grid, spillway, backup array și core), legate prin două rute traversabile, nu o singură platformă goală.

## Probleme eliminate

- core alb/procedural pe proiectilele Twins;
- efecte Thunder disproporționate și reload prea scurt;
- Railgun/Thunder cu rotație prea rapidă;
- foc/proiectile prin geometria lipită de muzzle;
- pierdere artificială de inerție la primul contact tank–tank;
- acceleration clip mascat de moving loop;
- CTF/CP fără asset-uri și notificări originale;
- pod CTF cu muchie înaltă și pocket-urile CP din centru;
- wreck dispărut prea repede și explozie exclusiv vizuală;
- spawn bot suprapus/în geometrie;
- AI care repetă aceeași reacție indiferent de armă și stuck recovery într-o singură fază.

## Limitări declarate

- Mediul curent nu include executabilul Linux/headless Godot 4.7.1, deci testul runtime automat nu a putut fi lansat aici. Toate scripturile au trecut parserul GDScript tree-sitter, resursele au fost auditate, MP3-urile au fost decodate cu `ffprobe`, PCK-ul a fost reconstruit și verificat structural.
- Asset-urile TO-Assets au licență neconfirmată și sunt destinate prototipului privat; vezi `THIRD_PARTY_NOTICES.md`.
- Marcatoarele de obiectiv folosesc cercul original CP și text UI, nu modele substitute. Replicile noi sunt subtitluri fără voice-over nou.

## Testare recomandată

```bat
Godot_v4.7.1-stable_win64.exe --headless --path . --script res://tests/milestone22_test.gd
Godot_v4.7.1-stable_win64.exe --headless --path . --script res://tests/integration_test.gd
Godot_v4.7.1-stable_win64.exe --headless --path . --script res://tests/handling_benchmark.gd
Godot_v4.7.1-stable_win64.exe --headless --path . --script res://tests/convoy_progression_benchmark.gd
```

Manual: verificați pe rând Twins M0/M1/M2, muzzle lipit de perete pentru toate armele, self-damage Thunder, push Wasp/Viking/Mammoth, death → fade → respawn ghost, sirena Gold Box, un capture/drop/return CTF, capturarea fiecărui punct CP și parcursul complet al ambelor operațiuni offline.
