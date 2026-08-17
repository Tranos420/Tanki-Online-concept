# Recoil Arena — Milestone 23.2

Proiect Godot 4.7.1, Windows-first, cu renderer Compatibility. Buildul actual continuă direct Milestone 22 și include pistele de test, Deathmatch, Capture the Flag, Control Points și cele două misiuni offline păstrate: `Reactor Breakout` și `Green Sector: Lost Signal`.

Milestone 23.2 comprimă progresia M0/M1/M2, încetinește M0, corectează Twins M2, mărește impactul și reculul fizic, adaugă painturi cu protecții configurabile, CTF tactic, personalități pe armă, spawn-uri sigure, Repair Kit complet și arene 10-player/6v6 mai mari și interactive. Raportul complet este în [`docs/MILESTONE_23.md`](docs/MILESTONE_23.md). Pentru predare există manualul [Markdown](docs/HANDOVER_MANUAL_M23_2.md) și [Word](docs/Recoil_Arena_Manual_Complet_M23_2.docx), plus changelogul M10–M23.2 în [Markdown](docs/CHANGELOG_M10_M23_2.md) și [Word](docs/Recoil_Arena_Changelog_M10_M23_2.docx).

Modelele vizibile nu sunt primitive. `Viking M0` și `Smoky M0` sunt încărcate din asset-urile reale furnizate separat. Box-urile din scenă sunt numai collidere invizibile și geometrie de diagnostic pentru arenă.

## Ce funcționează în acest build

- controller diferențial cu accelerație înainte mai calmă pe Wasp/Viking, accelerație înapoi mai puternică și tranziție lină între sensuri;
- mers și viraj simultan cu `W/S/A/D` sau săgeți;
- pivotare pe loc și cerc strâns la accelerație, calibrat separat: Wasp cel mai agil, Viking mediu, Mammoth cu raza cea mai mare;
- turelă independentă cu `Z/X` și centrare lină cu `C`;
- camera third-person;
- cameră third-person care urmărește yaw-ul turetei; `Q/E` o deplasează pe o orbită reală joasă-aproape / înaltă-departe;
- nouă hărți/cursuri accesibile din meniul de luptă sau din rotația de test: pistă dreaptă, circuit, obstacole, Steelworks, Reactor Canyon, Parkour Ridge, Green Sector, Twin Bridges și Triad Foundry;
- meniu special deschis cu `G`, separat exact în `NORMAL`, `TESTING` și `OFFLINE`; de aici alegi modul, harta și limita de kill-uri, flag-uri sau puncte;
- Deathmatch cu zece tancuri, Capture the Flag 6v6 pe `Twin Bridges Citadel` și Control Points 6v6 pe `Triad Foundry`;
- `Lost Signal`: arenă împădurită de 300 × 300 m, peste 60 de pini grupați în batch-uri, poteci, ruine, castel cu intrare plată de 34 m, trei scanări, doi aliați, trei switch-uri și boss Thunder cu toate supplies active;
- Reactor Breakout durează 415 secunde și are două escorte, ambuscade, atacatori și elite M2 în fiecare fază; reactorul caută singur Repair Kit când HP-ul scade;
- comenzi persistente pentru aliați cu `J`: Follow îi ține în două sloturi separate după player, Defend îi ancorează de reactor, iar Attack le permite să rupă formația;
- aliați cu recuperare de traseu când se blochează, alegere automată a rutei sigure dacă playerul nu decide și un număr limitat de întăriri inamice;
- cutii originale la scară corectă cu parașută texturată pe ambele fețe, opt corzi, colaps la aterizare, sunete originale de activare și drop zone amplasată în puncte libere;
- pickup de supply cu ridicare și fade de două secunde, plus simboluri compacte colorate care apar numai pentru efectele active, identic pentru player și inamici;
- HP numeric pentru player, actualizat imediat la schimbarea hull-ului, health/respawn/scor, obiectiv de extracție și viață deasupra celorlalte tancuri;
- tabel de scor compact verde ținut cu `Tab`, cu 24 de rânduri prealocate și actualizare la 4 Hz; nu mai reconstruiește UI-ul când sunt mulți playeri;
- auto-aim asimetric: asistență redusă stânga/dreapta și corecție mai puternică sus/jos, fără pitch mecanic al turetei;
- telemetrie permanentă pentru hartă, viteză și distanță parcursă;
- Smoky, Firebird, Twins, Railgun și Thunder M0/M1/M2, schimbate ciclic cu `T`;
- Wasp, Viking și Mammoth, schimbate ciclic cu `H`;
- cinci painturi schimbate ciclic cu `P`; fiecare resursă poate declara protecție de 5–15% împotriva uneia, a două sau a trei turete;
- modificarea M0/M1/M2 a turetei se schimbă cu `V`, iar cea a hull-ului cu `B`; toate folosesc geometriile și texturile originale disponibile;
- Firebird cu rotație rapidă, damage și burning reduse, con multi-target real, lumină caldă și overlay gradual roșu închis;
- Smoky cu 12% șansă de critical damage dublu și animație electrică separată; impactul M2 folosește toate cele 25 de cadre, dar nu mai este supradimensionat;
- Twins cu spritesheet-ul original drept proiectil complet, fără sferă procedurală albă; M0 pornește alb-albăstrui și ajunge albastru, M1 albastru spre mov, M2 păstrează vizibil movul înainte de galben;
- Railgun M0 sky-blue, M1 turcoaz și M2 mov deschis, cu trei cadre cross-fade, două inele convergente și lumină emissive exclusiv în `MuzzlePoint`;
- recul fizic mai lung și mai vizibil pentru Smoky și Railgun, inclusiv cu tureta laterală în aer; Railgun rămâne considerabil mai puternic;
- tureta rămâne rigidă fără pitch vertical, iar Mammoth se leagănă mai vizibil la accelerație fără bonus de viteză;
- șenile animate separat stânga/dreapta pe axa corectă a atlasului original pentru toate hull-urile M0/M1/M2;
- praf dens, granular, de tip făină, emis în două puncte de-a lungul fiecărei șenile;
- la distrugere, wreck-ul rămâne fizic și poate fi împins lent; fade-ul transparent lasă vizibile și suprafețele din interior;
- camera interpolează atât poziția, cât și rotația/punctul privit spre spawn; tancul apare numai după terminarea tranziției;
- respawn cu o cădere de 0,34 m și fantomă timp de două secunde: opacitate 50%, invulnerabilitate, fără foc și cu proiectile/tancuri care trec prin ea;
- shader cu depth pre-pass pentru hull/turetă, fără dither/discard la moarte; stările live, wreck și ghost controlează explicit opacitatea tuturor suprafețelor;
- AI cu 24 de identități, cinci personalități, target lock, line-of-sight, orbitare/flancare și anticiparea țintei; Twins/Firebird trag în mișcare, Railgun prezice ieșirea din cover, iar Thunder trage inclusiv de aproape în timp ce încearcă să iasă din propriul splash;
- spawn-uri autorate separat pentru fiecare hartă, validate pe sol și pantă, cu respawn rotativ în DM/CTF/Control Points;
- toate cele nouă hărți/cursuri au crates pushable sau bariere destructibile; Railgun, Smoky, Thunder și Twins le pot împinge și distruge prin același sistem de impact;
- Twin Bridges este mărit la 180 × 220 m, are trei poduri plate fără rampa blocantă, 6v6 și drop manual al steagului cu `F`; Triad Foundry este 220 × 160 m, 6v6 și folosește trei puncte ridicate complet 3D;
- Gold Box are șansă de 1% la drop, alertă dedicată și oferă 1000 currency demonstrativă; Repair Kit repară instant 30%, apoi restul până la full în 7 secunde și se întrerupe la damage;
- optimizări pentru AI, HUD, telemetrie, Firebird pooling și pădure grupată în șase MultiMesh-uri globale;
- opțiunea separată `Light from the tank` pentru luminile armelor; intensitatea Smoky/Twins/Firebird/Railgun este redusă independent de `Dynamic lighting`;
- sunet ambiental și motor legacy cu idle, clip de accelerație redat complet și crossfade gradual în moving loop;
- collider teşit, tracțiune pe pantă și rampă accesibilă;
- arenă texturată cu asfalt, beton și oțel;
- panou `F2` cu zece opțiuni grafice și cinci canale audio persistente: Master, Music, Effects, Engine și Voice; implicit sunetul este mai puternic;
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

Milestone 23 păstrează reculul și camera acceptate în M22; schimbările sunt concentrate pe balans, vizibilitatea Twins, impactul asupra țintei, AI, spawn-uri și arene.

Benchmarkul Milestone 10 pentru viraj și rampă:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone10_handling_benchmark.gd
```

Benchmarkul măsoară separat cercul la accelerație și păstrarea vitezei orizontale după aterizarea de pe rampă.

Verificările Milestone 20 pentru voice-over, Thunder, Railgun, Twins, auto-aim, supplies, AI și castelul offline:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone20_test.gd
```

Verificările Milestone 23 pentru balans, AI, spawn-uri, arene, CTF manual drop și Repair Kit:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone23_test.gd
```

Benchmarkurile fizice păstrate pentru viraj, parkour și progresia Convoy:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone13_handling_benchmark.gd
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone13_parkour_benchmark.gd
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/convoy_progression_benchmark.gd
```

Rezultatele acestor benchmarkuri trebuie recalculate după balansul M16; scripturile sunt păstrate tocmai pentru comparații repetabile între profile.

## Controale

| Acțiune | Taste |
|---|---|
| Înainte / înapoi | `W/S` sau `↑/↓` |
| Hull stânga / dreapta | `A/D` sau `←/→` |
| Turelă stânga / dreapta | `Z/X` |
| Centrează tureta | `C` |
| Cameră aproape-jos / departe-sus | `Q/E` |
| Schimbă turelă: Smoky / Firebird / Twins / Railgun / Thunder | `T` |
| Schimbă hull: Wasp / Viking / Mammoth | `H` |
| Schimbă paint: Forest / Arctic / Ember / Amethyst / Graphite | `P` |
| Comutare turelă M0 / M1 / M2 | `V` |
| Comutare hull M0 / M1 / M2 | `B` |
| Deschide / închide meniul de mod, hartă și limită | `G` |
| Schimbă ordinul aliatului: Follow / Defend / Attack | `J` |
| Ține deschis tabelul de scor | `Tab` |
| Schimbă harta de test | `M` |
| Trage | `Space` |
| Lasă steagul CTF purtat pe jos | `F` |
| Resetează tancul | `R` |
| Setări grafice și sunet | `F2` |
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

- `Deathmatch`: zece tancuri în free-for-all pe Steelworks 168 × 168 m, cu spawn-uri separate, culoare de flank și props interactive.
- `Convoy Ambush 2.0`: escortezi reactorul pe un culoar central liber. Deschiderea păstrează doi atacatori, dar valurile cresc până la cinci și fiecare fază introduce un elite M2.
- `Offline Mission — Green Sector: Lost Signal`: explorezi o hartă de 300 × 300 m, găsești un companion, deschizi castelul pe intrarea plată, activezi HORN/DISCO/LOOT și învingi un Warden Thunder cu toate supplies active.
- În modurile de luptă cad aleator cutiile originale cu parașută și drop zone: `2× DMG`, `2× ARMOR`, `+20% SPEED` și `Repair Kit`.

Wasp, Viking și Mammoth M1/M2 sunt importate din directoarele originale `Hulls/<nume>/m1` și `m2`; turetele au același flux. Modificările folosesc details/lightmap reale și nu sunt recolorări sintetice ale M0.

Fluxul complet pentru adăugarea unei noi texturi, importul unei geometrii de hartă și construirea colliderelor este în [`docs/MAP_TEXTURE_WORKFLOW.md`](docs/MAP_TEXTURE_WORKFLOW.md). Fișierele `.tara` nu sunt texturi și nu se importă direct în Godot; ele trebuie inspectate/extrase separat, iar geometria rezultată trebuie convertită în `.glb`.

## Modifică singur proiectul

Ghidul practic, de la reglarea hull-ului și adăugarea turetelor până la debugging și exportul `.exe`, este în [`docs/TUTORIAL_MODIFICARE_PROIECT.md`](docs/TUTORIAL_MODIFICARE_PROIECT.md).

## Statut juridic al asset-urilor

Codul acestui prototip este scris de la zero. Asset-urile Tanki din `TO-Assets` au statut de licență neconfirmat și sunt incluse numai pentru prototip local privat. Nu le urca în repository și nu distribui buildul până la obținerea unei permisiuni clare sau înlocuirea lor. Vezi `THIRD_PARTY_NOTICES.md` și `docs/ASSET_REGISTRY.md`.
