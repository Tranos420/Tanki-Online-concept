# Recoil Arena — Milestone 14

Proiect Godot 4.7.1 refăcut de la zero, Windows-first, cu export web pregătit prin rendererul Compatibility. Buildul actual include patru piste de test (inclusiv `Parkour Ridge` reconstruit), arena `Steelworks` pentru Deathmatch și misiunea în patru faze `Convoy Ambush 2.0 — Reactor Breakout`, trei clase de hull M0/M1 și patru turete M0/M1.

Modelele vizibile nu sunt primitive. `Viking M0` și `Smoky M0` sunt încărcate din asset-urile reale furnizate separat. Box-urile din scenă sunt numai collidere invizibile și geometrie de diagnostic pentru arenă.

## Ce funcționează în acest build

- controller diferențial cu accelerație înainte mai calmă pe Wasp/Viking, accelerație înapoi mai puternică și tranziție lină între sensuri;
- mers și viraj simultan cu `W/S/A/D` sau săgeți;
- pivotare pe loc și cerc strâns la accelerație, calibrat separat: Wasp cel mai agil, Viking mediu, Mammoth cu raza cea mai mare;
- turelă independentă cu `Z/X` și centrare lină cu `C`;
- camera third-person;
- cameră third-person care urmărește yaw-ul turetei; `Q/E` o deplasează pe o orbită reală joasă-aproape / înaltă-departe;
- patru hărți schimbate cu `M`: pistă dreaptă, circuit, obstacole și Parkour Ridge cu tabletop continuu, rollers, alegere de rampă, pod lat și șicană finală;
- trei moduri schimbate cu `G`: piste de test, Deathmatch free-for-all până la 8 eliminări și Convoy Ambush 2.0;
- Reactor Breakout cu reactor marcat luminos, două tancuri aliate, două generatoare capturate în paralel, rută scurtă/periculoasă sau lungă/cu Repair Kit și final de 75 secunde contra Mammoth Juggernaut;
- comenzi persistente pentru aliați cu `J`: Follow îi ține în două sloturi separate după player, Defend îi ancorează de reactor, iar Attack le permite să rupă formația;
- aliați cu recuperare de traseu când se blochează, alegere automată a rutei sigure dacă playerul nu decide și un număr limitat de întăriri inamice;
- cutii originale la scară corectă cu parașută, sunet propriu și drop zone amplasată în puncte libere pentru Double Damage, Double Armor, Speed Boost de 20% și Repair Kit;
- pickup de supply cu ridicare și fade de două secunde, plus siglă și timp rămas în HUD;
- HP numeric pentru player, actualizat imediat la schimbarea hull-ului, health/respawn/scor, obiectiv de extracție și viață deasupra celorlalte tancuri;
- tabel de scor live ținut cu `Tab`, organizat într-un grid real cu nume distincte, echipă, hull, turelă, eliminări, morți și HP;
- auto-aim vertical într-un con îngust și hitbox separat pentru hull și tureta rotativă;
- telemetrie permanentă pentru hartă, viteză și distanță parcursă;
- Smoky, Firebird, Twins și Railgun M0/M1, schimbate ciclic cu `T`;
- Wasp, Viking și Mammoth, schimbate ciclic cu `H`;
- hull M0/M1 schimbat separat cu `B`; fiecare M1 folosește folderul, details și lightmap-ul original M1, plus fizică, health și armor proprii;
- Firebird cu magazie mai mare și DPS mai mic, lumină caldă emisă de flacără și overlay de ardere gradual, roșu închis și discret;
- Smoky cu 12% șansă de critical damage dublu;
- Twins cu animația electrică originală de zece cadre, albastră pe M0 și mov pe M1;
- Railgun cu damage mărit, recul fizic și balans vizibil pe Wasp, încărcarea originală retrasă în țeavă, penetrare și trei filamente texturate subțiri cu fade de 2,5 secunde;
- răspuns vizual de suspensie la accelerație, aterizare și frânare; reculul împinge foarte puțin numai hull-ul, iar tureta nu primește niciun pitch vertical;
- gravitație completă în aer, libertate de răsturnare pe rampe dure și stabilizare anti-tip temporară după tragere;
- șenile animate separat stânga/dreapta pe axa corectă a atlasului original pentru toate hull-urile M0/M1;
- praf soft sub ambele șenile, dependent de viteză și contactul cu solul;
- explozia completă originală la distrugerea tancului, cu fade progresiv al tancului și sunet lăsat să ruleze integral; tancul mort nu mai poate conduce sau trage;
- shader opac pentru hull/turetă, cu depth stabil și fade dither doar la moarte; toate cele 48 de combinații M0/M1 sunt verificate să păstreze mesh-urile vizibile;
- opțiunea separată `Light from the tank` pentru luminile armelor; intensitatea Smoky/Twins/Firebird/Railgun este redusă independent de `Dynamic lighting`;
- sunet ambiental și motor legacy cu idle, tranziție de accelerație și moving loop;
- collider teşit, tracțiune pe pantă și rampă accesibilă;
- arenă texturată cu asfalt, beton și oțel;
- panou de grafică Tanki-style cu zece opțiuni funcționale, deschis cu `F2`;
- efect de impact redat din spritesheet-ul original frame-by-frame;
- țintă Viking dinamică pentru testarea împingerii;
- resetare cu `R`;
- HUD și collidere de diagnostic cu `F3`;
- profilul data-driven `classic_tanki`.

## Cerințe

1. Windows 10/11 pe 64 de biți.
2. Godot 4.7.1 Standard, fără .NET.
3. Pentru regenerarea modelelor din `.3ds`: Node.js 22+ și repository-ul `TO-Assets` descărcat local.

Descarcă Godot 4.7.1 Standard pentru Windows, extrage arhiva și deschide `project.godot`. Nu există instalare și nu este necesar Visual Studio.

## Pornire rapidă

Dacă arhiva conține `build/windows/RecoilArena.exe`, aceea este varianta Windows exportată și pornește direct prin dublu-click. Windows SmartScreen poate afișa un avertisment deoarece prototipul nu este semnat digital.

Pentru dezvoltare și reglarea fizicii, deschide proiectul în editorul Godot:

Din Command Prompt, în folderul proiectului:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --editor --path .
```

În editor apasă `F6`/`F5`, apoi confirmă importul inițial al asset-urilor. Prima importare poate dura câteva secunde.

Poți porni direct jocul astfel:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --path .
```

Testul automat al milestone-ului se rulează astfel:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/integration_test.gd
```

Rezultatul corect se termină cu `RECOIL ARENA INTEGRATION TEST PASSED`. Testul verifică modelele reale, contactul cu solul, mersul, pivotarea, comenzile simultane înainte/înapoi, tureta, centrarea, raycast-ul Smoky, impulsul și rotația produsă de o lovitură laterală.

Benchmarkul separat pentru accelerație și împingere:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/handling_benchmark.gd
```

Reglajul actual ajunge la 90% din viteza maximă în aproximativ `2,50 s` pe Wasp, `2,57 s` pe Viking și `3,43 s` pe Mammoth. Viking are `47,2 km/h` viteză maximă și încetinește la aproximativ `5,13 km/h` când împinge direct alt tanc.

Benchmarkul Milestone 10 pentru viraj și rampă:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone10_handling_benchmark.gd
```

Cu Viking M0, verificarea obține un cerc de aproximativ `4,19 m` la accelerație și păstrează peste `83%` din viteza orizontală după aterizarea de pe rampă.

Testele specifice modurilor, power-up-urilor, AI-ului și auto-aim-ului:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone8_test.gd
```

Verificările pentru M1 reale, Firebird, free-for-all, hărțile de luptă, parașute, HP și recuperarea după impact:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone9_test.gd
```

Verificările pentru fizica nouă, șenile, Railgun, AI, boxuri și explozia de distrugere:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone10_test.gd
```

Verificările Milestone 11 pentru recul/stabilizare, Railgun blur, supply lifecycle, respawn și toate fazele Reactor Breakout:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone11_test.gd
```

Verificările Milestone 12 pentru tureta rigidă, praful șenilelor, crit/burning, damage Railgun, supply points, iluminare și respawn-ul dinamic al misiunii:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone12_test.gd
```

Verificările Milestone 13 pentru fizică, lumini, Firebird/Railgun, HP, moarte, hărți, Convoy, `Tab` și `J`:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone13_test.gd
```

Verificările Milestone 14 pentru vizibilitatea tuturor loadout-urilor, viraj, lumini, recul Railgun, FOLLOW, scoreboard și parkour:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone14_test.gd
```

Benchmarkurile fizice Milestone 13:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone13_handling_benchmark.gd
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone13_parkour_benchmark.gd
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/convoy_progression_benchmark.gd
```

Raza măsurată la viraj cu accelerația ținută este `4,69 m` pe Wasp, `5,94 m` pe Viking și `8,41 m` pe Mammoth. După 1,5 secunde de mers înapoi, vitezele sunt `34,1`, `29,7` și respectiv `15,4 km/h`.

## Controale

| Acțiune | Taste |
|---|---|
| Înainte / înapoi | `W/S` sau `↑/↓` |
| Hull stânga / dreapta | `A/D` sau `←/→` |
| Turelă stânga / dreapta | `Z/X` |
| Centrează tureta | `C` |
| Cameră aproape-jos / departe-sus | `Q/E` |
| Schimbă turelă: Smoky / Firebird / Twins / Railgun | `T` |
| Schimbă hull: Wasp / Viking / Mammoth | `H` |
| Comutare turelă M0 / M1 | `V` |
| Comutare hull M0 / M1 | `B` |
| Schimbă modul: piste / Deathmatch / Convoy | `G` |
| Schimbă ordinul aliatului: Follow / Defend / Attack | `J` |
| Ține deschis tabelul de scor | `Tab` |
| Schimbă harta de test | `M` |
| Trage | `Space` |
| Resetează tancul | `R` |
| Setări grafice | `F2` |
| Diagnostic | `F3` |

## Regenerarea asset-urilor locale

Asset-urile neverificate juridic nu se comit în Git. Pentru a le genera din copia ta locală `TO-Assets`:

```bat
cd tools
npm.cmd install
node import_to_assets.cjs --source "C:\cale\catre\TO-Assets" --project ".."
cd ..
```

`npm.cmd` este intenționat folosit în loc de `npm`, pentru a evita eroarea PowerShell `running scripts is disabled on this system`.

Unealta:

- copiază separat fișierele originale folosite;
- convertește `.3ds` în `.glb`;
- normalizează scara la metri;
- păstrează conversia de axe Z-up → Y-up;
- elimină offseturile mari ale modelelor vechi;
- transformă `mount` și `muzzle01` în markere invizibile;
- nu modifică sursa `TO-Assets`.

## Unde se reglează condusul

Toate valorile principale sunt în:

```text
config/tanks/classic_tanki.tres
```

Nu modifica direct controllerul pentru reglaje obișnuite. Ajustează profilul și testează separat accelerația, virajul, frânarea, stabilitatea, senzația de greutate, reculul și coliziunile.

## Structura tancului

```text
TankRoot (RigidBody3D)
├── HullCollider
├── TankVisuals
│   └── HullVisual (asset real, încărcat la runtime)
├── TurretPivot
│   ├── TurretVisual (asset real, încărcat la runtime)
│   ├── MuzzlePoint
│   └── Weapon
├── CameraPivot
├── GroundCheck
└── DebugVisuals
```

Partea vizuală poate fi înlocuită fără rescrierea fizicii.

## Hărțile de test

Arena folosește trei texturi clasice locale: asfalt pentru sol, beton pentru rampe și oțel pentru obstacole. `M` schimbă instantaneu între:

1. pista dreaptă de 280 m pentru top speed, accelerație, frânare și împingere;
2. circuitul circular pentru viraj constant, aderență și derapaj;
3. traseul cu rampe de două înclinații, slalom, denivelări și pod îngust.
4. Parkour Ridge, cu o creastă lină fără muchie verticală, valuri late și un pod ridicat verificat fizic.

Schimbarea hărții resetează poziția și vitezele ambelor tancuri. `R` resetează pe harta curentă.

## Modurile de luptă

- `Deathmatch`: cinci tancuri în free-for-all pe arena plată `Steelworks`; cover-ul este jos și eșalonat, fără rampe decorative imposibil de urcat, iar primul combatant la opt eliminări câștigă.
- `Convoy Ambush 2.0`: escortezi reactorul cu două tancuri aliate până la poarta blocată; aliații ocupă separat generatoarele A/B, convoiul își revine dacă se blochează și selectează ruta sigură după șase secunde dacă nu alegi. Apoi aperi extracția 75 secunde și distrugi Juggernaut-ul.
- În ambele moduri cad aleator cutiile originale cu parașută și drop zone: `2× DMG`, `2× ARMOR`, `+20% SPEED` și `Repair Kit`.

Wasp, Viking și Mammoth M1 sunt importate din directoarele originale `Hulls/<nume>/m1`. Unele modificări păstrează aceeași geometrie 3D ca M0, însă folosesc details/lightmap M1 reale; nu mai există tint-ul galben aplicat artificial peste M0.

Fluxul complet pentru adăugarea unei noi texturi, importul unei geometrii de hartă și construirea colliderelor este în [`docs/MAP_TEXTURE_WORKFLOW.md`](docs/MAP_TEXTURE_WORKFLOW.md). Fișierele `.tara` nu sunt texturi și nu se importă direct în Godot; ele trebuie inspectate/extrase separat, iar geometria rezultată trebuie convertită în `.glb`.

## Modifică singur proiectul

Ghidul practic, de la reglarea hull-ului și adăugarea turetelor până la debugging și exportul `.exe`, este în [`docs/TUTORIAL_MODIFICARE_PROIECT.md`](docs/TUTORIAL_MODIFICARE_PROIECT.md).

## Statut juridic al asset-urilor

Codul acestui prototip este scris de la zero. Asset-urile Tanki din `TO-Assets` au statut de licență neconfirmat și sunt incluse numai pentru prototip local privat. Nu le urca în repository și nu distribui buildul până la obținerea unei permisiuni clare sau înlocuirea lor. Vezi `THIRD_PARTY_NOTICES.md` și `docs/ASSET_REGISTRY.md`.
