# Cum modifici singur Recoil Arena în Godot

Ghidul acesta este pentru proiectul nostru `recoil-arena-godot` (Godot 4.7.1 Standard). Scopul este să poți schimba singur valori, turete, modele, sunete și hărți, să testezi și să generezi `.exe`. Codul și numele fișierelor rămân în engleză; explicațiile sunt în română.

## 1. Pregătirea proiectului

1. Descarcă **Godot 4.7.1 Standard**, nu varianta .NET.
2. Dezarhivează proiectul într-o cale simplă, de exemplu:

   ```text
   C:\Jocuri\recoil-arena-godot
   ```

3. Pornește Godot, apasă **Import**, alege `project.godot`, apoi **Import & Edit**.
4. Așteaptă terminarea importului inițial.
5. Apasă `F6` pentru scena curentă sau `F5` pentru jocul complet.

În Godot, cele mai importante panouri sunt:

- **FileSystem** jos-stânga: toate fișierele proiectului;
- **Scene** sus-stânga: obiectele din scena deschisă;
- **Inspector** în dreapta: valorile obiectului sau resursei selectate;
- **Output/Debugger** jos: erori și mesaje.

## 2. Regula care te scapă de cod haotic

Proiectul are trei niveluri:

| Ce vrei să schimbi | Unde lucrezi | Exemplu |
|---|---|---|
| Numere/balans | fișiere `.tres` | viteză, accelerație, damage, reload |
| Componente și poziții | scene `.tscn`, preferabil prin editor | collider, muzzle, cameră, rampă |
| Comportament nou | scripturi `.gd` | armă cu laser, AI, mecanică nouă |

Nu modifica `tank_controller.gd` ca să schimbi doar viteza. Pentru asta există profilul `.tres`.

## 3. Primul exercițiu: modifică hull-ul

În panoul **FileSystem**, deschide:

```text
res://config/tanks/classic_tanki.tres
```

Poți edita valorile din Inspector. Echivalentul lor din fișier este:

| Proprietate | Ce face | Crește-o dacă vrei... |
|---|---|---|
| `mass_kg` | masa fizică | tanc mai greu și mai greu de împins |
| `acceleration` | accelerație înainte | plecare mai rapidă |
| `reverse_acceleration` | accelerație în marșarier | să prindă mai repede viteza înapoi |
| `maximum_speed` | viteză maximă înainte, m/s | viteză finală mai mare |
| `reverse_speed` | viteză maximă înapoi, m/s | marșarier mai rapid |
| `braking` | frânare | să se oprească mai repede |
| `turn_speed_degrees` | viteza de rotire de bază | hull mai agil |
| `moving_turn_speed_degrees` | rotire când merge | viraj mai rapid în mers |
| `pivot_speed_degrees` | rotire pe loc | pivot mai rapid |
| `moving_track_mix` | cât de mult diferă șenilele în viraj | viraj mai agresiv în mers |
| `traction` | forța de tracțiune | urcare/accelerație mai fermă |
| `lateral_grip` | rezistență la alunecare laterală | mai puțin drift |
| `upright_spring` | readuce tancul vertical | stabilitate mai mare |
| `roll_pitch_damping` | calmează balansul | mai puțină legănare |
| `air_control` | control în aer | posibilitatea de a roti tancul în săritură |

Conversie utilă: `m/s × 3.6 = km/h`. Valoarea actuală `13.5 m/s` înseamnă aproximativ `48.6 km/h`.

Metoda sigură de reglare:

1. modifică o singură valoare;
2. salvează cu `Ctrl+S`;
3. rulează cu `F6`;
4. notează dacă e mai bine sau mai rău;
5. schimbă următoarea valoare.

## 4. Modifică viteza turetei

Deschide scena:

```text
res://scenes/tank/tank.tscn
```

În arborele Scene selectează:

```text
TankRoot/SuspensionRig/TurretPivot
```

În Inspector modifică:

- `Rotation Speed Degrees`: viteza la `Z/X`;
- `Centering Speed Degrees`: viteza revenirii la `C`.

Valorile implicite din script sunt definite în:

```text
res://scripts/tanks/turret_controller.gd
```

Schimbarea din Inspector/scene are prioritate pentru instanța respectivă. Schimbarea valorii implicite din script afectează nodurile noi care nu au o valoare salvată separat.

## 5. Modifică armele M0/M1/M2

Profilurile sunt aici:

```text
res://config/weapons/smoky_m0.tres
res://config/weapons/smoky_m1.tres
res://config/weapons/smoky_m2.tres
res://config/weapons/firebird_m0.tres
res://config/weapons/firebird_m1.tres
res://config/weapons/firebird_m2.tres
res://config/weapons/twins_m0.tres
res://config/weapons/twins_m1.tres
res://config/weapons/twins_m2.tres
res://config/weapons/railgun_m0.tres
res://config/weapons/railgun_m1.tres
res://config/weapons/railgun_m2.tres
```

Deschide un profil și modifică în Inspector:

| Proprietate | Efect |
|---|---|
| `damage` | damage-ul loviturii |
| `reload_time` | secunde între focuri; mai mic = fire rate mai mare |
| `range_m` | distanța maximă |
| `shot_kind` | `HITSCAN` sau `PROJECTILE` |
| `projectile_speed` | viteza proiectilului Twins |
| `projectile_radius` | mărimea colliderului proiectilului |
| `alternate_barrels` | alternează țevile Twins |
| `impact_impulse` | cât de tare împinge ținta |
| `recoil_impulse` | cât de tare împinge înapoi tancul care trage |
| `recoil_angular_multiplier` | cât de mult îl rotește/balansează reculul |
| `muzzle_flash_texture_path` | textura focului la țeavă |
| `impact_texture_path` | spritesheet-ul impactului |
| `impact_frames` | numărul cadrelor din spritesheet |
| `impact_fps` | viteza animației |
| `shot_sound_path` | sunetul focului |
| `shot_volume_db` | volumul focului |

Important: `impact_impulse` și `recoil_impulse` sunt intenționat separate. Dacă lovitura trebuie să împingă ținta tare, dar tancul tău să se miște puțin, păstrezi `impact_impulse` mare și reduci doar `recoil_impulse`.

## 6. Adaugă o turelă nouă

Exemplu: Railgun M0.

### A. Importă asset-ul

Cu repository-ul `TO-Assets` descărcat local, din Command Prompt rulează:

```bat
cd /d "C:\Jocuri\recoil-arena-godot\tools"
import_assets.cmd "C:\Jocuri\TO-Assets"
```

Unealta copiază asset-urile folosite și convertește modelele `.3ds` în `.glb`. Folosește `npm.cmd`, nu `npm`, dacă PowerShell blochează `npm.ps1`.

### B. Creează profilul

Duplică cel mai apropiat profil, de exemplu `smoky_m0.tres`, redenumește-l `railgun_m0.tres` și schimbă valorile/căile. În Godot poți folosi click dreapta pe fișier și **Duplicate**.

### C. Înregistrează arma

Deschide:

```text
res://scripts/weapons/tank_loadout_controller.gd
```

Adaugă numele în listă:

```gdscript
const WEAPONS := ["smoky", "firebird", "twins", "railgun"]
```

Apoi adaugi o acțiune nouă în **Project → Project Settings → Input Map**, de exemplu `weapon_railgun`, legată de tasta `4`, și un caz în `_unhandled_input()`:

```gdscript
elif event.is_action_pressed(&"weapon_railgun"):
	select_weapon("railgun")
```

Convenția de nume trebuie păstrată:

```text
config/weapons/railgun_m0.tres
assets/local_generated/turrets/railgun_m0/turret.glb
assets/local_generated/turrets/railgun_m0/details.png
assets/local_generated/turrets/railgun_m0/lightmap.jpg
assets/local_generated/turrets/railgun_m0/paint.jpg
```

Dacă numele nu corespund exact, `TankLoadoutController` nu găsește profilul sau modelul.

## 7. Înlocuiește modelul de hull sau paint-ul

În `tank.tscn`, selectează nodul:

```text
TankRoot/SuspensionRig/TankVisuals
```

Scriptul `tank_visual_assembler.gd` expune în Inspector:

- `Hull Scene Path`;
- `Turret Scene Path`;
- `Hull Details Path`;
- `Hull Lightmap Path`;
- `Hull Paint Path`;
- aceleași trei căi pentru turelă;
- `Paint Tint`.

Modelul vizual nu este colliderul. Dacă noul hull este mai lung, mai lat sau mai înalt, ajustează separat nodul `HullCollider` din aceeași scenă. Pornește `F3` în joc ca să vezi colliderul de diagnostic.

## 8. Mută punctul din care trage arma

În `tank.tscn` selectează:

```text
TankRoot/SuspensionRig/TurretPivot/MuzzlePoint
```

Folosește unealta **Move** din editor și așază markerul exact la capătul țevii. Axa înainte a proiectului este `-Z`. Dacă flash-ul sau proiectilul pleacă lateral, verifică rotația markerului și orientarea modelului, nu muta textura la întâmplare.

## 9. Modifică suspensia vizuală

Selectează `SuspensionRig` în `tank.tscn`. Proprietățile importante provin din `tank_suspension_visual.gd`:

- `Pitch Degrees Per Acceleration`: înclinare la accelerație/frână;
- `Maximum Pitch Degrees`: limita înclinării;
- `Heave Per Acceleration`: mișcare verticală;
- `Maximum Heave`: limita verticală;
- `Recoil Rock Degrees Per Second`: balans vizual la foc;
- `Recoil Heave Speed`: recul vizual vertical;
- `Spring Strength` și `Spring Damping`: revenirea suspensiei.

Aceasta este suspensie vizuală. Reculul fizic rămâne în profilul armei.

## 10. Modifică camera

Deschide:

```text
res://scenes/test_arena.tscn
```

Selectează `CameraRig`. În Inspector:

- `Distance`: distanța actuală;
- `Minimum Distance` / `Maximum Distance`: limitele Q/E;
- `Zoom Speed`: viteza apropierii/depărtării;
- `Orbit Height Ratio`: cât urcă pentru fiecare metru de depărtare;
- `Follow Sharpness`: cât de repede urmărește turelă;
- `Collision Margin`: distanța păstrată față de pereți.

`Orientation Path` trebuie să indice `Player/SuspensionRig/TurretPivot` dacă vrei camera orientată după turelă.

## 11. Modifică sunetele

În `tank.tscn`, selectează `EngineAudio`. Câmpurile sunt:

- `Idle Sound Path`;
- `Acceleration Sound Path`;
- `Moving Loop Path`;
- `Idle Volume Db`;
- `Moving Volume Db`;
- `Audible Distance M`.

Logica tranzițiilor se află în:

```text
res://scripts/audio/tank_engine_audio.gd
```

Ambientul arenei este controlat de:

```text
res://scripts/audio/arena_ambient_audio.gd
```

Folosește `.wav`, `.ogg` sau `.mp3`. Pentru loop-uri scurte, `.ogg`/`.wav` oferă de obicei o buclă mai controlabilă decât un MP3 cu padding.

## 12. Prima hartă de test

Începe simplu în `test_arena.tscn`:

1. adaugă un `MeshInstance3D` pentru sol;
2. pune un `BoxMesh` doar pentru prototipul hărții;
3. adaugă un `StaticBody3D` și un `CollisionShape3D` corespunzător;
4. creează un `StandardMaterial3D`;
5. pune textura în `Albedo → Texture`;
6. activează repetarea texturii și mipmaps în setările de import;
7. ajustează UV scale/tiling ca să nu fie textura întinsă.

Pentru harta finală, modelează geometria în Blender, fă UV unwrap și exportă `.glb`. Separă:

- geometria vizibilă;
- collidere simple pentru podele, pereți și rampe;
- spawn points (`Marker3D`);
- zone speciale și obiecte dinamice.

Fluxul detaliat este în `docs/MAP_TEXTURE_WORKFLOW.md`.

## 13. Cum scrii o mecanică nouă fără să strici tot

Exemplu: vrei o armă care se încarcă înainte de foc.

1. Nu înghesui logica în `tank_controller.gd`.
2. Creează `scripts/weapons/charged_weapon.gd`.
3. Definește o resursă de configurare pentru timp de charge, damage și efecte.
4. Atașează scriptul unui nod separat al armei.
5. Comunică prin metode/signale, de exemplu `charged`, `fired`, `hit`.
6. Adaugă un test mic înainte de export.

Model minimal de script:

```gdscript
class_name ChargedWeapon
extends Node3D

signal fired

@export_range(0.1, 10.0, 0.1) var charge_time: float = 1.5
var charge: float = 0.0

func _physics_process(delta: float) -> void:
	if Input.is_action_pressed(&"fire"):
		charge = minf(charge + delta, charge_time)
	elif charge >= charge_time:
		_fire()
		charge = 0.0
	else:
		charge = 0.0

func _fire() -> void:
	fired.emit()
```

## 14. Debugging: ce îmi trimiți când nu merge

Înainte să-mi scrii:

1. uită-te în **Debugger → Errors**;
2. copiază prima eroare roșie completă, nu doar ultima linie;
3. spune ce ai modificat;
4. trimite fișierul `.gd`/`.tres` relevant sau o captură cu Inspectorul;
5. spune ce trebuia să facă și ce face în realitate.

Format bun:

```text
Am modificat: config/weapons/twins_m0.tres
Am schimbat: projectile_speed 42 -> 70
Mă așteptam: proiectil mai rapid
Se întâmplă: jocul se închide
Eroare: [textul complet din Debugger]
```

Activează `F3` pentru viteză, contact cu solul, unghiuri și collidere.

## 15. Rulează testele automate

Din Command Prompt, în folderul proiectului:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/integration_test.gd
```

Rezultatul corect se termină cu:

```text
RECOIL ARENA INTEGRATION TEST PASSED
```

Dacă ai Godot în alt folder, schimbă doar calea către `.exe`.

## 16. Generează aplicația Windows `.exe`

### Prima configurare

1. În Godot deschide **Editor → Manage Export Templates**.
2. Instalează template-urile pentru versiunea 4.7.1.
3. Deschide **Project → Export**.
4. Selectează presetul **Windows Desktop**, deja prezent în proiect.

Presetul salvează aici:

```text
build/windows/RecoilArena.exe
```

`Embed PCK` este activ, deci jocul și resursele sunt incluse în același `.exe`.

### Export din interfață

Apasă **Export Project**, alege calea și confirmă.

### Export din Command Prompt

```bat
cd /d "C:\Jocuri\recoil-arena-godot"
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --export-release "Windows Desktop" "build\windows\RecoilArena.exe"
```

SmartScreen poate avertiza deoarece executabilul nu este semnat digital. Asta nu înseamnă automat că buildul este virusat; pentru distribuție publică vei avea nevoie ulterior de code signing și de clarificarea licențelor asset-urilor.

## 17. Fluxul recomandat pentru fiecare sesiune de lucru

Ține sesiunile la 30–90 de minute:

1. alege o singură schimbare vizibilă;
2. fă o copie/commit înainte;
3. modifică profilul, scena sau scriptul potrivit;
4. rulează jocul;
5. rulează testele;
6. notează rezultatul;
7. exportă `.exe` doar când versiunea este stabilă.

Exemple de sesiuni bune:

- „Reglez Viking M0 până când virajul se simte corect.”
- „Adaug Railgun M0 fără efectul de charge.”
- „Fac o platformă texturată și colliderul ei.”
- „Adaug efectul frame-by-frame al exploziei.”

Nu încerca în aceeași sesiune hartă, multiplayer, garaj, patru arme și economie. Rezultatul vizibil și testabil după fiecare pas este mai important decât cantitatea de cod.

## 18. Ordinea bună de învățare

1. Schimbă valori în `.tres`.
2. Mută noduri și markere în `.tscn` prin editor.
3. Schimbă texturi și sunete.
4. Duplică și configurează o armă existentă.
5. Citește și modifică un script `.gd` mic.
6. Creează o mecanică nouă într-un script separat.
7. Construiește prima hartă.
8. Rulează testele și exportă `.exe`.

Primul exercițiu recomandat: schimbă în `classic_tanki.tres` doar `moving_turn_speed_degrees` de la `82` la `88`, rulează jocul și compară virajul. După asta modifică `rotation_speed_degrees` al `TurretPivot` și apoi `reload_time` din `smoky_m0.tres`. În trei schimbări mici vei atinge profilul hull-ului, scena tancului și profilul armei — exact cele trei straturi principale ale proiectului.
