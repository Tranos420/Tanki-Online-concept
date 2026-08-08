# Recoil Arena — handling, audio and graphics test

Proiect Godot 4.7.1 refăcut de la zero, Windows-first, cu export web pregătit prin rendererul Compatibility. Buildul actual testează condusul arcade, trei clase de hull și patru turete M0/M1 cu fizică, audio și efecte distincte.

Modelele vizibile nu sunt primitive. `Viking M0` și `Smoky M0` sunt încărcate din asset-urile reale furnizate separat. Box-urile din scenă sunt numai collidere invizibile și geometrie de diagnostic pentru arenă.

## Ce funcționează în acest build

- controller diferențial cu target velocity și target angular velocity;
- mers și viraj simultan cu `W/S/A/D` sau săgeți;
- pivotare pe loc;
- turelă independentă cu `Z/X` și centrare lină cu `C`;
- camera third-person;
- cameră third-person care urmărește yaw-ul turetei, cu zoom diagonal prin `Q/E`;
- Smoky, Firebird, Twins și Railgun M0/M1, schimbate ciclic cu `T`;
- Wasp, Viking și Mammoth, schimbate ciclic cu `H`;
- Railgun cu încărcare, sunet și fascicul original;
- răspuns vizual de suspensie la accelerație, frânare și recul;
- sunet ambiental și motor legacy cu idle, tranziție de accelerație și moving loop;
- collider teşit, tracțiune pe pantă și rampă accesibilă;
- arenă texturată cu asfalt, beton și oțel;
- panou de grafică Tanki-style cu nouă opțiuni funcționale, deschis cu `F2`;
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
| Comutare M0 / M1 | `V` |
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

## Texturile primei hărți

Arena de diagnostic folosește acum trei texturi clasice locale: asfalt pentru sol, beton pentru rampă și oțel pentru obstacole. Acestea sunt copiate automat de unealta de import și aplicate prin materiale Godot cu UV repeat.

Fluxul complet pentru adăugarea unei noi texturi, importul unei geometrii de hartă și construirea colliderelor este în [`docs/MAP_TEXTURE_WORKFLOW.md`](docs/MAP_TEXTURE_WORKFLOW.md). Fișierele `.tara` nu sunt texturi și nu se importă direct în Godot; ele trebuie inspectate/extrase separat, iar geometria rezultată trebuie convertită în `.glb`.

## Modifică singur proiectul

Ghidul practic, de la reglarea hull-ului și adăugarea turetelor până la debugging și exportul `.exe`, este în [`docs/TUTORIAL_MODIFICARE_PROIECT.md`](docs/TUTORIAL_MODIFICARE_PROIECT.md).

## Statut juridic al asset-urilor

Codul acestui prototip este scris de la zero. Asset-urile Tanki din `TO-Assets` au statut de licență neconfirmat și sunt incluse numai pentru prototip local privat. Nu le urca în repository și nu distribui buildul până la obținerea unei permisiuni clare sau înlocuirea lor. Vezi `THIRD_PARTY_NOTICES.md` și `docs/ASSET_REGISTRY.md`.
