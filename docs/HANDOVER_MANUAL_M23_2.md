# Recoil Arena — manual complet de preluare a proiectului

**Versiune documentată:** Milestone 23.2  
**Motor:** Godot 4.7.1 Standard, GDScript, Jolt Physics, renderer Compatibility  
**Platformă principală:** Windows 10/11 x64  
**Scop:** să poți deschide, înțelege, modifica, testa și exporta singur proiectul.

> Important: pornește de la folderul sursă care conține `project.godot`, nu de la
> un EXE extras dintr-un RAR vechi. EXE-ul este rezultatul exportului; nu este
> sursa proiectului și nu trebuie folosit ca bază pentru modificări.

## 1. Ce primești și care fișier este sursa adevărată

Folderul proiectului trebuie să conțină cel puțin:

```text
project.godot
export_presets.cfg
scenes/
scripts/
config/
assets/
shaders/
tests/
tools/
docs/
```

`project.godot` este intrarea în proiect. `build/windows/RecoilArena.exe` este
doar buildul Windows. Dacă există simultan un RAR vechi, un ZIP nou și un EXE
separat, verifică versiunea din `project.godot` și folosește livrabilul care poartă
explicit numele `M23.2-WINDOWS`.

Nu edita fișierele din `.godot/imported`. Acestea sunt cache-ul generat de Godot.
La nevoie, închide editorul, șterge numai folderul `.godot` și redeschide proiectul;
motorul îl reconstruiește. Nu șterge `assets`, `config`, `scripts` sau `scenes`.

## 2. Instalare și prima pornire

### 2.1 Cerințe

1. Windows 10/11 pe 64 de biți.
2. Godot 4.7.1 Standard, nu varianta .NET/Mono.
3. Aproximativ 2 GB liberi pentru proiect, cache, teste și exporturi.
4. Node.js 22 sau mai nou numai pentru uneltele de verificare/import; jocul nu
   depinde de Node la rulare.
5. Git, recomandat pentru versiuni și backup.

### 2.2 Deschidere din interfață

1. Dezarhivează proiectul într-o cale simplă, de exemplu
   `C:\Jocuri\RecoilArena`.
2. Deschide Godot Project Manager.
3. Apasă **Import**.
4. Alege `C:\Jocuri\RecoilArena\project.godot`.
5. Apasă **Import & Edit**.
6. Așteaptă finalizarea importului inițial.
7. Apasă `F6` pentru scena deschisă sau `F5` pentru jocul complet.

### 2.3 Deschidere din Command Prompt

```bat
cd /d "C:\Jocuri\RecoilArena"
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --editor --path .
```

Pornire directă fără editor:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --path "C:\Jocuri\RecoilArena"
```

### 2.4 Ce verifici la prima deschidere

- în **Output** nu apar erori roșii despre `class_name`, resurse sau texturi;
- scena principală este `res://scenes/test_arena.tscn`;
- playerul, ținta, camera, HUD-ul și geometria apar în arborele scenei;
- tastele `W`, `A`, `S`, `D`, `Z`, `X`, `Space` răspund;
- `G` deschide meniul de luptă;
- `F3` afișează diagnosticul.

## 3. Harta mentală a proiectului

Proiectul folosește trei niveluri intenționate. Respectarea lor previne codul
duplicat și face modificările ușor de inversat.

| Tip de schimbare | Locul corect | Exemple |
|---|---|---|
| Balans și date | `config/*.tres` | damage, reload, viteză, HP, protecții paint |
| Compoziție și noduri | `scenes/*.tscn` | collider, cameră, muzzle, HUD |
| Comportament | `scripts/*.gd` | AI, fizică, CTF, misiuni |
| Conținut vizual/audio | `assets/`, `shaders/` | modele, texturi, sunete, materiale |
| Verificare | `tests/`, `tools/verify_*.mjs` | regresii runtime și contracte statice |

Fluxul principal este:

1. `test_arena.tscn` instanțiază tancurile, camera, HUD-ul și managerii.
2. `GameModeManager` selectează harta și creează participanții.
3. `TestCourseManager` construiește geometria hărții și oferă spawn-urile.
4. `TankController` simulează fiecare hull.
5. `HullLoadoutController`, `TankLoadoutController` și
   `PaintLoadoutController` aplică resursele alese.
6. `CombatBotController` scrie inputurile AI în `ai_throttle`, `ai_steering`,
   turelă și trigger.
7. `HitscanWeapon` sau `PlasmaProjectile` aplică damage și impuls.
8. `TeamObjectiveController` gestionează CTF și Control Points.

## 4. Fișierele-cheie

| Fișier | Responsabilitate |
|---|---|
| `project.godot` | versiune, scenă principală, fizică, renderer, autoload-uri |
| `scenes/test_arena.tscn` | scena rădăcină, player, target, cameră, HUD |
| `scenes/tank/tank.tscn` | corpul fizic și toate componentele unui tanc |
| `scripts/tanks/tank_controller.gd` | condus, contact, damage, repair, death, respawn |
| `scripts/tanks/tank_handling_profile.gd` | schema tuturor valorilor de hull |
| `scripts/weapons/weapon_profile.gd` | schema tuturor valorilor de armă |
| `scripts/weapons/hitscan_weapon.gd` | foc, auto-aim, impact, splash, Firebird, Railgun |
| `scripts/weapons/plasma_projectile.gd` | proiectilul Twins și tranziția de culoare |
| `scripts/ai/combat_bot_controller.gd` | percepție, ținte, personalități, mișcare și foc |
| `scripts/gameplay/game_mode_manager.gd` | moduri, roster, misiuni, scor și respawn |
| `scripts/gameplay/team_objective_controller.gd` | CTF și Control Points |
| `scripts/maps/test_course_manager.gd` | toate hărțile procedurale și spawn-urile |
| `scripts/maps/map_materials.gd` | materialele de hartă și cache-ul texturilor |
| `tests/milestone23_test.gd` | regresiile runtime ale milestone-ului curent |
| `tools/verify_milestone23_contract.mjs` | contracte statice rapide |

## 5. Controalele actuale

| Acțiune | Tastatură |
|---|---|
| Înainte / înapoi | `W/S` sau `↑/↓` |
| Hull stânga / dreapta | `A/D` sau `←/→` |
| Turelă stânga / dreapta | `Z/X` |
| Centrează turela | `C` |
| Trage | `Space` |
| Cameră aproape-jos / departe-sus | `Q/E` |
| Schimbă turela | `T` |
| Schimbă hull-ul | `H` |
| Schimbă paintul | `P` |
| M0/M1/M2 turelă | `V` |
| M0/M1/M2 hull | `B` |
| Lasă steagul jos în CTF | `F` |
| Meniu de luptă | `G` |
| Ordin aliați în Convoy | `J` |
| Tabel scor | ține `Tab` |
| Schimbă pista de test | `M` |
| Reset tanc | `R` |
| Setări grafice/audio | `F2` |
| Diagnostic | `F3` |

Tastele sunt înregistrate central în
`scripts/input/input_bootstrap.gd`. Pentru o acțiune nouă, adaugă o intrare în
`KEY_BINDINGS`, apoi folosește numele acțiunii în script. Nu verifica direct un
keycode în zece scripturi diferite.

## 6. Anatomia unui tanc

Structura relevantă din `scenes/tank/tank.tscn` este:

```text
TankRoot (RigidBody3D, TankController)
├── HullCollider (coliziune fizică convexă)
├── HullDamageHitbox (damage pe hull)
├── SuspensionRig
│   ├── TankVisuals (HullVisual importat)
│   └── TurretPivot
│       ├── TurretDamageHitbox
│       ├── TurretVisual importat
│       ├── MuzzlePoint
│       │   └── MuzzleFlash
│       └── Weapon
├── EngineAudio
├── TrackDust
├── Loadout (turelă)
├── HullLoadout
├── PaintLoadout
├── CameraPivot
├── GroundCheck
└── DebugVisuals
```

Separarea este importantă:

- `HullCollider` decide contactul fizic;
- hitboxurile `Area3D` decid zona de damage;
- modelele GLB sunt strict vizuale;
- `SuspensionRig` mișcă vizual hull-ul și turela împreună;
- `TurretPivot` rotește numai yaw-ul turelei;
- `MuzzlePoint` este originea flash-ului, proiectilului și razei.

În M23.2 nu mai există un collider fizic rigid separat pentru turela vizuală.
Hitboxul de damage al turelei rămâne. Astfel două hull-uri se pot împinge și
suprapune fizic pe forma convexă fără să se agațe într-o cutie invizibilă înaltă.

## 7. Cum modifici un hull

Resursele sunt:

```text
config/tanks/wasp_light.tres
config/tanks/wasp_light_m1.tres
config/tanks/wasp_light_m2.tres
config/tanks/classic_tanki.tres
config/tanks/classic_tanki_m1.tres
config/tanks/classic_tanki_m2.tres
config/tanks/mammoth_heavy.tres
config/tanks/mammoth_heavy_m1.tres
config/tanks/mammoth_heavy_m2.tres
```

### 7.1 Valorile de bază

| Proprietate | Ce controlează | Observație |
|---|---|---|
| `mass_kg` | masa rigid body | influențează push și recul |
| `center_of_mass` | centrul de masă local | mai jos = mai stabil |
| `collider_scale` | scala colliderului/hitboxului | folosită la Wasp/Mammoth |
| `aim_target_height` | punctul vizat de AI/auto-aim | adaptează hull-uri înalte |
| `maximum_health` | HP maxim | schimbarea păstrează procentul curent |
| `armor_factor` | multiplicator damage primit | sub 1 înseamnă armură mai bună |

### 7.2 Mișcare liniară

| Proprietate | Efect |
|---|---|
| `acceleration` | accelerația înainte |
| `reverse_acceleration` | accelerația înapoi |
| `maximum_speed` | viteza maximă înainte în m/s |
| `reverse_speed` | viteza maximă înapoi în m/s |
| `braking` | limita de frânare |
| `direction_change_braking` | trecerea înainte ↔ înapoi |
| `coast_deceleration` | încetinire când lași accelerația |
| `input_responsiveness` | viteza cu care se urmărește target speed |
| `throttle_fade_in` | cât de lin intră accelerația |
| `throttle_release_fade` | cât de repede dispare comanda |
| `drive_force_application_depth` | punctul vertical al forței de șenile |
| `landing_momentum_retention` | procentul de impuls păstrat la aterizare |

Conversia este `km/h = m/s × 3,6`. De exemplu Viking M0 la `10,9 m/s` are
aproximativ `39,2 km/h`.

### 7.3 Viraj, aderență și push

| Proprietate | Efect |
|---|---|
| `turn_speed_degrees` | yaw țintă de bază |
| `moving_turn_speed_degrees` | yaw când accelerezi |
| `pivot_speed_degrees` | yaw la pivot pe loc |
| `moving_track_mix` | diferența dintre șenile în viraj |
| `maximum_yaw_acceleration` | cât de repede ajunge la yaw țintă |
| `traction` | multiplicatorul forței longitudinale |
| `lateral_grip` | oprește alunecarea laterală |
| `steering_drift` | reduce gripul în viraj activ |
| `push_force_multiplier` | autoritatea de împingere |
| `contact_push_speed` | viteza minimă folosită pentru separarea hull-urilor |
| `passive_push_deceleration` | rezistența când un tank oprit este împins |

### 7.4 Stabilitate, suspensie și răspuns la arme

| Proprietate | Efect |
|---|---|
| `upright_spring` | forța de revenire verticală |
| `roll_pitch_damping` | calmează roll/pitch |
| `air_control` | control în aer |
| `acceleration_pitch_response` | înclinare vizuală la accelerație |
| `maximum_visual_pitch_degrees` | limita balansului vizual |
| `recoil_visual_response` | mișcarea SuspensionRig la foc |
| `recoil_angular_response` | cuplul fizic suportat de hull |
| `weapon_impact_response` | reacția la lovitura primită |

### 7.5 Metoda sigură de reglare

1. Duplică/commit fișierul înainte.
2. Schimbă o singură familie de valori.
3. Rulează pista `straight` pentru accelerație și frânare.
4. Rulează `circuit` pentru viraj și grip.
5. Rulează `obstacles` și `parkour_test` pentru pantă/aterizare.
6. Rulează `handling_benchmark.gd` și benchmarkurile M10/M13.
7. Compară Wasp < Viking < Mammoth ca rază de viraj și invers ca masă.

Nu modifica direct `_apply_longitudinal_control()` doar pentru a face un hull mai
rapid. Folosește profilul `.tres`; controllerul trebuie să rămână comun.

## 8. Cum modifici sau adaugi o turelă

Familiile actuale sunt `smoky`, `firebird`, `twins`, `railgun`, `thunder`, fiecare
cu `m0`, `m1`, `m2` în `config/weapons`.

### 8.1 Proprietățile de gameplay

| Proprietate | Efect |
|---|---|
| `damage` | damage de bază |
| `reload_time` | secunde între lovituri; mai mic = mai rapid |
| `range_m` | distanță maximă |
| `shot_kind` | `HITSCAN` sau `PROJECTILE` |
| `projectile_speed` / `projectile_radius` | Twins |
| `continuous_fire` | Firebird |
| `magazine_capacity` / `magazine_reload_time` | magazie continuă |
| `requires_charge` / `charge_time` | Railgun |
| `pierces_tanks` | lovește mai multe ținte aliniate |
| `spread_degrees` | dispersie/con Firebird |
| `impact_impulse` | impulsul aplicat țintei |
| `recoil_impulse` | impulsul brut al reculului |
| `body_recoil_multiplier` | partea care ajunge în hull |
| `recoil_angular_multiplier` | intensitatea brațului/cuplului |
| `turret_rotation_speed_degrees` | rotația turelei |
| `critical_chance` | șansa de critical Smoky |
| `burning_damage_per_second` | damage în timp Firebird |
| `splash_radius_m` | raza Thunder |
| `splash_damage_multiplier` | damage indirect Thunder |
| `splash_self_damage_multiplier` | self-damage Thunder |

`impact_impulse` și `recoil_impulse` sunt independente. O armă poate lovi ținta
puternic fără să arunce hull-ul trăgătorului în spate.

### 8.2 Proprietățile vizuale și audio

Resursa armei conține căi pentru muzzle, impact, beam, charge, proiectil și sunet.
Spritesheeturile trebuie să aibă `impact_frames`/`projectile_frames` corecte.
`pixel_size` controlează scara în lume, nu rezoluția imaginii.

Pentru Twins, culorile actuale sunt:

- M0: alb → albastru deschis;
- M1: albastru deschis → mov;
- M2: mov → galben, cu hold și cross-fade `smoothstep`.

Alpha trebuie să rămână `1`. Tranziția este în `plasma_projectile.gd`; profilul
doar declară culorile și timpii.

### 8.3 Adăugarea unei familii noi

1. Creează directoarele `assets/local_generated/turrets/nume_m0`, `m1`, `m2`.
2. Pune în fiecare modelul `turret.glb`, `details.png`, `lightmap.jpg`,
   `paint.jpg` și efectele necesare.
3. În GLB păstrează markerul `MuzzlePoint`; pentru două țevi poți adăuga
   `MuzzlePointAlternate`.
4. Duplică profilul cel mai apropiat în `config/weapons/nume_m0.tres` etc.
5. Adaugă `"nume"` în `TankLoadoutController.WEAPONS`.
6. Dacă mecanica se exprimă prin câmpurile existente, nu crea un script nou.
7. Dacă este o mecanică nouă, izoleaz-o într-un script/compozitor separat și
   păstrează `HitscanWeapon` ca orchestrator.
8. Adaugă cel puțin un test de load, foc, damage și efect.

### 8.4 Muzzle incorect

Dacă proiectilul pornește în spatele sau lângă țeavă:

1. verifică markerul din GLB;
2. verifică faptul că înainte este `-Z`;
3. deschide `tank.tscn` și urmărește `TurretPivot/MuzzlePoint`;
4. nu compensa o eroare de model printr-un offset aleator în efect;
5. folosește `muzzle_lateral_correction_m` numai pentru corecția intenționată a
   unei turele, ca Twins M2.

## 9. Painturi și protecții

Sistemul este data-driven:

```text
scripts/tanks/tank_paint_profile.gd
scripts/tanks/paint_loadout_controller.gd
config/paints/*.tres
```

Un profil are:

```gdscript
paint_id = "amethyst"
display_name = "Amethyst Matrix"
tint = Color(0.76, 0.56, 1, 1)
turret_protections = {
    "railgun": 0.08,
    "thunder": 0.05,
    "twins": 0.07,
}
```

Valorile sunt fracții: `0.05 = 5%`, `0.15 = 15%`. Profilul limitează automat
orice valoare la maximum 15%. Convenția actuală este 1–3 turete per paint.

Damage-ul final este, simplificat:

```text
damage primit = damage armă
              × armor_multiplier supply
              × armor_factor hull
              × multiplicator zonă
              × (1 - protecție paint)
```

### Adaugă un paint

1. Duplică un `.tres` din `config/paints`.
2. Schimbă `paint_id`, `display_name`, `tint` și dicționarul de protecții.
3. Adaugă calea în `PaintLoadoutController.PAINT_PATHS`.
4. Rulează jocul și schimbă cu `P`.
5. Adaugă un test pentru protecția declarată.

Tintul se aplică shaderului existent peste paint map-ul fiecărui model; nu
înlocuiește details/lightmap. Pentru un paint complex viitor poți extinde profilul
cu `texture_path`, dar păstrează protecțiile în aceeași resursă.

## 10. Fizica tancului

### 10.1 Ordinea simulării

`TankController._integrate_forces()`:

1. citește input player sau AI;
2. netezește throttle și steering;
3. calculează șenilele prin `TankTrackMixer`;
4. detectează solul și normala pantei;
5. aplică forța longitudinală;
6. aplică yaw-ul;
7. aplică grip lateral;
8. păstrează impulsul la aterizare;
9. aplică stabilizarea roll/pitch;
10. actualizează telemetria.

Fizica rulează la 60 Hz, definit în `project.godot`. Gravitația proiectului este
`15 m/s²`, iar `gravity_scale` al tancului rămâne `1.0` în gameplay normal,
recul și moarte.

### 10.2 Contact tank–tank

- hull-ul are collider convex teşit;
- friction este `0.24`, bounce `0.02`;
- contact monitor este activ cu 24 contacte raportate;
- masa și `push_force_multiplier` decid cine cedează;
- la contact, stabilizarea verticală este temporar redusă;
- nu există cap artificial care resetează viteza la contact;
- un hull poate urca fizic peste alt hull, însă masa și centrul de greutate îl
  pot face să alunece sau să se răstoarne.

Dacă tancurile se agață, verifică întâi colliderul și contactele. Nu mări imediat
forța motorului: aceasta poate rezolva aparent contactul, dar strică accelerația.

### 10.3 Recul și impact

La foc, `HitscanWeapon` calculează un impuls opus direcției și îl aplică la
offsetul real dintre muzzle și centrul hull-ului. `TankController` aplică un gain
fizic comun de `1.16`, apoi profilul hull-ului filtrează cu
`recoil_angular_response`.

La impact, ținta primește `impact_impulse × weapon_impact_response × 1.12`.
Thunder mai aplică un impuls radial scalat cu fallofful splash-ului.

Pentru reglaj:

- armă prea slabă asupra țintei: crește `impact_impulse`;
- trăgătorul nu se mișcă: crește `body_recoil_multiplier` gradual;
- roll prea puternic la turelă laterală: redu `recoil_angular_multiplier`;
- un hull reacționează prea mult la toate armele: redu
  `recoil_angular_response` în profilul hull-ului.

### 10.4 Moartea

La 0 HP:

1. inputul și forța de drive dispar;
2. viteza liniară existentă se păstrează la 78%;
3. viteza angulară se păstrează la 72%;
4. damage hitboxurile sunt dezactivate, corpul fizic rămâne solid;
5. explozia adaugă impuls vertical/planar off-centre;
6. `wreck resistance` reduce progresiv viteza;
7. stabilizarea este foarte mică, deci hull-ul se cutremură;
8. materialul destroyed și fade-ul rulează;
9. corpul devine invizibil/dezactivat numai înainte de respawn.

Nu introduce `linear_velocity = Vector3.ZERO` în `apply_damage()` sau
`apply_death_blast()`; ar reintroduce oprirea instant cerută să fie eliminată.

### 10.5 Respawn și spawn protection

`GameModeManager` alege un spawn autorat al hărții active, verifică solul cu
raycast, respinge pantele abrupte și pozițiile ocupate, apoi rotește tancul spre
centru. Playerul primește tranziția camerei de 1,35 s. Tancul apare cu o cădere de
0,34 m și ghost de două secunde.

În ghost:

- este invulnerabil;
- nu poate trage;
- trece prin alte tancuri/proiectile;
- continuă să colizioneze cu lumea ca să nu cadă prin hartă.

## 11. Camera și Mammoth

Camera este `ThirdPersonCameraRig` în `scripts/camera/third_person_camera.gd`.
Poziția urmărită este `Player/CameraPivot`, iar orientarea este yaw-ul
`Player/SuspensionRig/TurretPivot`.

`TankVisualAssembler` citește markerul real `TurretMount` din GLB când schimbi
hull-ul și mută atât `TurretPivot`, cât și `CameraPivot`. De aceea Mammoth este
centrat pe turela sa, deși mount-ul este mai sus și mai în spate decât Viking.

Proprietăți importante pe `CameraRig`:

- `minimum_distance`, `maximum_distance`;
- `close_height`, `far_height`;
- `zoom_speed`;
- `look_height`;
- `follow_sharpness`;
- `collision_margin`.

Dacă adaugi un hull și camera nu este centrată, verifică markerul `TurretMount`
din GLB înainte să adaugi excepții după numele hull-ului.

## 12. Cum funcționează AI-ul

`CombatBotController` nu mută direct transformul tancului. El produce aceleași
comenzi pe care le-ar produce playerul: throttle, steering, aim și trigger.

### 12.1 Percepție și țintă

- fiecare rol primește detection range cu variație individuală;
- ținta trebuie să fie vie, adversă, fără spawn protection și detectabilă;
- raycastul comun `_ray_reaches_tank()` validează line-of-sight;
- ținta este blocată 7–11 secunde;
- după lock, schimbarea aleatorie este rară;
- memoria păstrează ultima poziție și viteză văzută;
- Railgun poate anticipa ieșirea din cover timp de 2,6 s.

Alertarea de damage folosește `_alert_should_replace_target()`. Dacă botul luptă
cu un inamic apropiat, un atacator mai îndepărtat doar îl alertează; nu îi
înlocuiește ținta. Schimbarea are loc dacă noul atacator este semnificativ mai
aproape sau dacă ținta veche este ascunsă prea mult.

### 12.2 Personalități

| Personalitate | Tendință |
|---|---|
| `aggressive` | presiune, retragere târzie, mobilitate mare |
| `cautious` | retragere mai devreme, aim puțin mai bun, cover |
| `patient` | hold, mișcare redusă, aim calculat |
| `trickster` | orbitare și dodge lateral frecvent |
| `adaptive` | valori echilibrate cu variație per spawn |

Personalitatea schimbă ponderi, nu competența de bază. Fiecare bot trebuie să
poată ținti, trage, reacționa și naviga indiferent de profil.

### 12.3 Comportament pe armă

- Firebird se apropie în raza conului și se mișcă circular;
- Twins conduce și anticipează proiectilul în mers;
- Thunder trage inclusiv aproape, acceptă self-splash și se retrage în timp ce
  ține triggerul activ;
- Railgun poate sta, fugi sau flanca după personalitate și prezice o ieșire din
  cover;
- Smoky preferă distanță medie și păstrează linia de foc.

### 12.4 Mișcare și navigație

- trei feelere detectează pereții;
- separarea tank–tank este cache-uită la aproximativ 10 Hz;
- stuck recovery are reverse + steer, apoi ieșire înainte;
- health mic declanșează cover/reposition, fără oprirea focului;
- supplies sunt alese prin scor de utilitate, nu urmărite automat;
- escortele folosesc sloturi relative la ținta protejată.

### 12.5 Adaugă o personalitate sau tactică

1. Adaugă numele în `@export_enum`.
2. Configurează ponderile în `_configure_personality()`.
3. Nu copia întreaga funcție de mișcare; adaugă numai un bias/stare.
4. Păstrează `_update_combat()` independent de mișcare ca Thunder să poată trage
   în retragere.
5. Adaugă o identitate în `ENEMY_ROSTER` cu rol, armă, hull și personality.
6. Testează idle, contact, cover, target switch și moarte.

## 13. Capture the Flag

CTF este împărțit între:

- `GameModeManager._setup_capture_the_flag()` — hartă, echipe, loadouturi;
- `TeamObjectiveController` — steaguri, pickup, drop, return, capture și roluri;
- `CombatBotController` — deplasarea efectivă pentru fiecare rol.

### 13.1 Stările steagului

Pentru fiecare echipă există:

- `_flag_bases[team]` — baza;
- `_flag_positions[team]` — poziția curentă;
- `_flag_carriers[team]` — tancul care poartă steagul acelei echipe;
- `_flag_at_base[team]` — dacă steagul este acasă;
- `_flag_drop_lock_remaining[team]` — protecție scurtă după drop.

Un tanc capturează steagul advers numai dacă propriul steag este la bază. `F`
lasă manual steagul purtat. Un aliat care ajunge la propriul steag căzut îl
returnează automat.

### 13.2 Rolurile M23.2

1. `carrier`: merge la propria bază dacă poate livra.
2. Dacă propriul steag lipsește, carrierul alege un hold point sigur în propria
   jumătate și păstrează steagul până la return.
3. `return`: un singur bot urmărește carrierul advers sau steagul propriu căzut.
4. `escort_carrier`: una sau maximum două escorte stau în formație lângă carrier.
5. `defend`: un bot păzește baza când nu este nevoie de return imediat.
6. `attack`: restul continuă să preseze baza adversă.

Regula esențială: echipa nu se transformă într-un singur grup în jurul carrierului.
Cel puțin un bot rămâne ofensiv când dimensiunea echipei permite.

### 13.3 Modifică tactica CTF

Lucrează în `_assign_ctf_team()`. Păstrează rolurile ca șiruri clare și metoda
`_set_ctf_role()`. Nu pune navigație fizică în controllerul obiectivului; acesta
doar atribuie rol/poziție/țintă, iar AI-ul decide drumul și focul.

## 14. Control Points

Triad Foundry are trei puncte la `x = -58, 0, 58`. Fiecare punct este construit
procedural din pedestal de beton, inel emissive, beacon și cap metalic. Nu se mai
folosesc texturile/modelul Tanki care se vedeau deformate.

Capturarea:

- numără tancurile vii din raza de 8,2 m;
- diferența blue-red schimbă progresul;
- progresul ajunge la `+100` pentru Blue și `-100` pentru Red;
- fiecare punct deținut adaugă scor o dată pe secundă;
- boții rotesc între `capture` și `defend`.

Pentru un al patrulea punct trebuie să actualizezi împreună:

1. `_control_positions`;
2. array-urile progress/owners/active_team;
3. geometria hărții;
4. spawn-urile și zonele de supply;
5. testele care așteaptă trei puncte.

## 15. Deathmatch și roster

Deathmatch are zece tancuri în free-for-all. Fiecare participant primește alt
`team_id`, astfel toți sunt adversari. `ENEMY_ROSTER` conține minimum 24 de
identități cu hull, armă, rol, range și personality.

`_prepare_enemy_roster()` exclude numele folosite în meciul precedent înainte să
amestece lotul nou. Dacă adaugi identități:

1. folosește nume unic;
2. verifică familia de hull/turelă;
3. alege un range compatibil cu arma;
4. nu reutiliza identități de story decât dacă `_keeps_story_identity()` permite;
5. testează două meciuri consecutive.

## 16. Hărți, spawn-uri și obiecte interactive

Toate hărțile sunt construite în `TestCourseManager`. Indexurile și ID-urile sunt
ținute împreună în `COURSE_NAMES` și `COURSE_MAP_IDS`.

| ID | Builder | Utilizare |
|---|---|---|
| `straight` | `_build_straight_course` | accelerație/push |
| `circuit` | `_build_circuit_course` | viraj/grip |
| `obstacles` | `_build_obstacle_course` | rampe/denivelări |
| `steelworks` | `_build_deathmatch_arena` | Deathmatch |
| `reactor_canyon` | `_build_convoy_canyon` | Convoy |
| `parkour_test` / `parkour` | `_build_parkour_ridge` | test/DM |
| `green_sector` | `_build_green_sector` | misiune offline |
| `twin_bridges` | `_build_capture_the_flag_arena` | CTF |
| `triad_foundry` | `_build_control_points_arena` | Control Points |

### 16.1 Primitivele de construcție

- `_add_box()` creează mesh + `StaticBody3D` + collider;
- `_add_visual_box()` creează numai vizualul;
- `_add_ramp()` creează o rampă fizică;
- `_add_destructible_prop()` creează un corp ce primește damage/impuls;
- `_add_tree()`, `_add_rock_cluster()`, `_add_signal_tower()` creează repere;
- `MapMaterials` încarcă și cache-uiește beton/metal cu UV repeat coerent.

Nu pune `BoxMesh` fără collider pentru podea și nu pune collider fără să verifici
vizual cu `F3`. În zona unui flag, spawn sau control point lasă minimum 6 m liberi
pentru întoarcerea unui Mammoth.

### 16.2 Adaugă o hartă nouă

1. Alege un ID `snake_case` unic.
2. Adaugă numele și ID-ul în `COURSE_NAMES` / `COURSE_MAP_IDS`.
3. Creează `_build_nume_harta()`.
4. Adaugă cazul în `select_course()`.
5. Creează terenul și limitele exterioare.
6. Adaugă minimum două rute între zonele importante.
7. Adaugă cover cu spații suficiente pentru hull-uri.
8. Adaugă props pushable/destructibile fără a bloca obiectivul.
9. Definește spawn-uri pentru ambele echipe în `get_spawn_points()`.
10. Leagă harta în `BattleMenu.MODE_DATA` și în setup-ul modului.
11. Adaugă powerup spawn points în zone libere.
12. Adaugă test de bounds, unicitate, sol și obiecte interactive.

### 16.3 Spawn-uri corecte

Un spawn autorat trebuie:

- să fie în interiorul hărții;
- să aibă `y ≈ 0.15` pe teren plat;
- să nu fie sub pod, în apă, pe zid sau în void;
- să fie la minimum 5,8 m de alt tanc viu;
- să aibă ground normal cu dot UP ≥ `0.52`;
- să aibă alternative suficiente pentru respawn rotativ.

`_resolve_safe_spawn()` face raycast vertical și caută alternative. Fallback-ul
trebuie să vină tot din lista aceleiași hărți, nu din origine sau alt mod.

### 16.4 Texturi de hartă

Materialele active de zid sunt texturi Poly Haven CC0 stocate în
`assets/local_generated/maps/internet`. Fluxul recomandat:

1. descarcă o textură cu licență clară;
2. păstrează un fișier de atribuire/licență;
3. importă la rezoluție rezonabilă (1K/2K pentru prototip);
4. activează mipmaps și repeat;
5. folosește UV/tiling coerent prin `map_materials.gd`;
6. verifică pereții de aproape și de la distanță;
7. nu aplica atlasul unei turete pe un zid.

Detalii suplimentare sunt în `docs/MAP_TEXTURE_WORKFLOW.md`.

## 17. Green Sector și misiunile offline

Misiunea activă păstrată este `Green Sector: Lost Signal`. `Green Sector II` și
`Operation Blackout` au fost eliminate din meniul playable.

### 17.1 Starea misiunii

`GameModeManager` păstrează:

- `_offline_stage`;
- cele trei poziții/scan progress/scan complete;
- `_offline_kills` și pragurile pe sector;
- companionul Lia și aliatul de suport;
- cele trei switch-uri ale castelului;
- Wardenul, extraction și afterparty.

Fluxul este:

1. clear north-west camp;
2. scanare 4,5 s a primului fragment;
3. al doilea sector și apariția celui de-al doilea aliat;
4. al treilea sector;
5. deschiderea castelului și activarea HORN/DISCO/LOOT;
6. boss Mammoth M2/Thunder M2;
7. extraction.

### 17.2 Modifică misiunea

Pentru un obiectiv nou:

1. adaugă starea explicită, nu deduce din UI;
2. creează obiectul vizual printr-un helper separat;
3. actualizează `_process_offline_mission()` numai pentru tranziția de stare;
4. setează mesajul de obiectiv într-un singur loc;
5. decide respawn-ul/checkpointul înainte să adaugi inamici;
6. adaugă aliații prin `_spawn_bot()` și setează `follow_target`/ordin;
7. verifică balansul cu și fără supplies;
8. adaugă test care sare controlat la etapă și validează noua stare.

Evită o funcție de 500 de linii cu toate etapele. Dacă o etapă are propria
interacțiune, extrage `_process_nume_obiectiv()` și `_create_nume_obiectiv()`.

## 18. Convoy Reactor Breakout

Convoy folosește un tanc reactor care parcurge waypoints. Aliații au ordine
`follow`, `defend`, `attack`, schimbate cu `J`. Fazele au durate în
`CONVOY_PHASE_DURATIONS`, iar valurile controlează numărul maxim de atacatori.

Reguli de mentenanță:

- traseul reactorului trebuie să rămână liber;
- coverul se pune pe umeri/laterale, nu în centru;
- route recovery se folosește numai după lipsă reală de progres;
- Repair Kit pentru reactor este căutat sau generat înainte, nu teleportat direct
  în HP;
- o ramură veche de misiune neapelată se șterge, nu se păstrează „poate cândva”.

## 19. Supplies, Repair Kit și Gold Box

Supply-urile sunt create de `PowerupSpawner` și implementate de
`PowerupPickup`. Tipurile sunt:

- `double_damage`;
- `double_armor`;
- `speed_boost`;
- `repair_kit`;
- `gold_box`.

Repair Kit:

1. repară instant 30% din maximum health;
2. calculează diferența rămasă până la full;
3. o repară liniar în șapte secunde;
4. orice damage primit șterge timerul și oprește partea graduală;
5. partea instant deja primită nu este retrasă.

Gold Box are șansă de 1%, sirenă și adaugă 1000 currency demonstrativă.

Pentru un supply nou trebuie actualizate împreună spawnerul, pickupul, HUD-ul,
billboardul, `TankController.activate_powerup()` și testele.

## 20. Vizualuri, shader, sunet și setări

### 20.1 Asamblarea modelelor

`TankVisualAssembler` instanțiază GLB-urile, găsește toate mesh-urile și aplică
shaderul clasic cu:

- details texture;
- lightmap texture;
- paint texture și tint;
- track animation;
- burn overlay;
- destroyed texture;
- death fade;
- spawn ghost.

`replace_hull()` și `replace_turret()` trebuie să rămână singurele căi de swap
vizual. Ele actualizează materialele, turret mount, muzzle și camera.

### 20.2 Audio

Busurile sunt în `default_bus_layout.tres`: Master, Music, SFX, Engine, Voice.
Valorile persistente sunt în `user://audio_settings.cfg`, gestionate de autoloadul
`AudioSettings`.

Motorul are idle, acceleration clip și moving loop. Acceleration se redă complet,
apoi cross-fade-ul intră în moving loop. Pentru bucle noi, preferă WAV/OGG bine
tăiat; MP3 poate introduce padding.

### 20.3 Setări grafice

`GraphicsSettings` persistă opțiunile, iar `ArenaGraphicsController` aplică
lumini, shadows, particles și quality. `Light from the tank` controlează separat
luminile armelor. Nu lega din nou această opțiune de `Dynamic lighting`.

## 21. Testare și verificare

### 21.1 Testele Godot

Testul curent:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone23_test.gd
```

Suite de bază recomandată înainte de export:

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/integration_test.gd
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/milestone23_test.gd
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/handling_benchmark.gd
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --script res://tests/convoy_progression_benchmark.gd
```

După fizică rulează și benchmarkurile M10/M13/Parkour. După o schimbare de
misiune rulează testul milestone-ului și parcurge manual misiunea completă.

### 21.2 Verificările Node

```bat
node tools\verify_milestone23_contract.mjs .
node tools\verify_project_assets.mjs .
```

Contractul verifică balans, AI, CTF, painturi, maps, repair, fizică și fișierele
obligatorii. Verificarea de assets caută resurse referențiate lipsă.

### 21.3 Checklist manual

1. toate hull-urile M0/M1/M2;
2. toate turelele M0/M1/M2;
3. fiecare paint și protecția sa;
4. Twins în lumină și umbră;
5. Thunder la close range;
6. Railgun lateral pe Wasp și Mammoth;
7. tank peste tank și push în ambele raporturi de masă;
8. moarte în mers, cutremur, fade, respawn;
9. două meciuri DM consecutive fără același roster;
10. CTF pickup, manual drop, return, deliver și carrier hold;
11. toate punctele Control Points;
12. Green Sector complet;
13. schimbarea pistei de test urmată de moarte/respawn;
14. fiecare setare F2 și scoreboard cu Tab.

## 22. Export Windows

### 22.1 Fluxul oficial recomandat

1. Deschide Godot 4.7.1.
2. **Editor → Manage Export Templates** și instalează template-urile 4.7.1.
3. **Project → Export**.
4. Selectează presetul `Windows Desktop`.
5. Confirmă `Embed PCK = On`.
6. Exportă în `build/windows/RecoilArena.exe`.

Command Prompt:

```bat
cd /d "C:\Jocuri\RecoilArena"
"C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe" --headless --path . --export-release "Windows Desktop" "build\windows\RecoilArena.exe"
```

După export:

```bat
certutil -hashfile build\windows\RecoilArena.exe SHA256
```

Pornește EXE-ul dintr-un folder separat de proiect. Testează minimum un DM, un
CTF și un respawn. SmartScreen poate avertiza deoarece prototipul nu este semnat.

### 22.2 Builderul determinist PCK

`tools/build_m23_pck.mjs` și `embed_pck.mjs` pot reconstrui un PCK folosind un
EXE Godot exportat anterior. Acesta este un flux de recuperare/automatizare, nu
înlocuiește exportul oficial când ai editorul și template-urile. Builderul M23.2
regenerează cache-ul `class_name` din sursele curente ca noile clase să nu lipsească.

### 22.3 Arhivarea corectă

1. Creează un folder curat `RecoilArena-M23.2-WINDOWS`.
2. Copiază proiectul și EXE-ul nou.
3. Nu include cache-uri npm sau fișiere temporare.
4. Arhivează cu nume nou; nu suprascrie RAR-ul vechi.
5. Extrage ZIP-ul într-un folder temporar.
6. Rulează EXE-ul extras.
7. Compară hashul EXE-ului din ZIP cu cel standalone.

## 23. Git și GitHub — fluxul de lucru recomandat

Inițializare, dacă proiectul nu este deja repository:

```bat
git init
git add .
git commit -m "chore: import Recoil Arena M23.2 baseline"
```

Pentru o schimbare:

```bat
git switch -c feature/nume-scurt
git status
git diff
git add config scripts tests docs
git commit -m "feat: descriere concreta"
git push -u origin feature/nume-scurt
```

Nu comite:

- `.godot/`;
- cache-uri npm;
- dump-uri și ZIP-uri de lucru;
- EXE-uri vechi cu același nume;
- asset-uri fără drept clar de redistribuire într-un repository public.

Folosește `docs/CHANGELOG_M10_M23_2.md` drept corp de commit/release pentru
predarea acumulată. Pentru viitor, fă un commit per schimbare logică, nu încă un
commit uriaș pentru 13 milestone-uri.

## 24. Reguli de cod și optimizare

1. Datele repetabile stau în `.tres`, nu în `match` copiat în mai multe scripturi.
2. O singură funcție trebuie să decidă o regulă centrală: damage în
   `apply_damage()`, spawn în resolver, material în assembler.
3. Nu optimiza prin ștergerea comportamentului sau comprimarea ilizibilă.
4. Cache-uiește operații frecvente: raycast avoidance, materiale, UI rows.
5. Nu crea/șterge UI în fiecare frame; actualizează noduri prealocate.
6. Evită `get_nodes_in_group()` în bucle foarte frecvente dacă lista poate fi
   menținută de manager.
7. Păstrează funcțiile de decizie separate de funcțiile de efect.
8. Pentru logică similară de peste 10 linii, extrage helper și rulează auditul de
   duplicare.
9. Orice refactor trebuie să păstreze testele și comportamentul observabil.
10. Când adaugi o extensie viitoare, preferă o resursă nouă sau o componentă
    separată, nu încă 200 de linii în `TankController`.

Auditul M23.2 a redus cele două clone reale (raycast AI și sincronizare muzzle)
la zero duplicate peste pragul 10 linii / 70 tokenuri.

## 25. Depanare rapidă

### Proiectul se deschide cu clase necunoscute

Închide Godot, șterge `.godot`, redeschide proiectul. Verifică dacă noile
scripturi au `class_name` și se află în arhivă.

### EXE-ul este vechi

Verifică `project.godot` (`config/version="23.2"`), data și SHA-256. Exportă sub
un nume/folder nou. Nu copia EXE-ul dintr-un RAR vechi peste buildul curent.

### Spawn în void

Verifică ID-ul hărții active, lista din `get_spawn_points()`, bounds, terenul și
ground raycast. Nu masca problema punând fallback global la `(0, 0.15, 0)`.

### Botul se uită și nu trage

Verifică ținta vie, spawn protection, line-of-sight, range, aim alignment,
reaction timer și cooldown. Pentru Railgun verifică charge; pentru Thunder
verifică faptul că mișcarea de retragere nu oprește triggerul.

### Botul abandonează inamicul apropiat

Verifică `_alert_should_replace_target()`. Un apel extern nu trebuie să scrie
direct `_target = attacker` fără comparație.

### Tancul se oprește beton la moarte

Caută resetări de `linear_velocity`/`angular_velocity` în damage/death. Acestea
trebuie resetate la spawn, nu la explozie.

### Camera Mammoth este decentrata

Verifică markerul `TurretMount` în GLB și apelul `_sync_camera_focus()`. Nu seta
un singur `CameraPivot` fix pentru toate hull-urile.

### Textura se întinde sau arată „Tanki buguit”

Verifică dacă este atlas details/lightmap al unui tank. Acela nu este material de
zid. Folosește textură tiling cu licență clară și UV repeat prin `MapMaterials`.

### Twins M2 schimbă brusc culoarea

Verifică `projectile_color_hold_duration`, `projectile_launch_duration`, alpha 1
și cross-fade-ul `smoothstep` din `plasma_projectile.gd`.

### Tank-urile nu se pot urca unul peste altul

Verifică să nu fi reapărut colliderul rigid al turelei, forma convexă a hull-ului,
friction și reducerea stabilizării la contact. Activează `F3`.

## 26. Rețete scurte

### Schimb damage-ul Smoky M1

Deschide `config/weapons/smoky_m1.tres`, schimbă `damage`, salvează, rulează
testul M23 și verifică manual critical/non-critical.

### Fac Viking M1 mai agil

Modifică gradual `moving_turn_speed_degrees` și `maximum_yaw_acceleration` în
`classic_tanki_m1.tres`. Nu schimba simultan gripul până nu vezi noua rază.

### Adaug un inamic nou

Adaugă un dicționar unic în `ENEMY_ROSTER`, cu `name`, `hull`, `hull_mod`,
`weapon`, `weapon_mod`, `role`, `range`, `personality`. Rulează două meciuri DM.

### Adaug cover pe CTF

Pune-l la distanță de bază și poduri, lasă o rută alternativă, verifică Mammoth,
apoi testează carrier, escortă, returner și atacator.

### Schimb o protecție de paint

În `.tres`, schimbă valoarea între `0.05` și `0.15`. Nu scrie procentul `8`; scrie
fracția `0.08`.

## 27. Checklist de predare și preluare

- [ ] am sursele, nu doar EXE/RAR;
- [ ] `project.godot` indică 23.2;
- [ ] proiectul se deschide în Godot 4.7.1 fără erori;
- [ ] 69 scripturi trec validarea sintactică;
- [ ] contractul M23.2 trece;
- [ ] resursele referențiate există;
- [ ] testele runtime trec pe un sistem cu Godot;
- [ ] EXE-ul a fost exportat și pornit după extragerea ZIP-ului;
- [ ] hashul EXE standalone este identic cu cel din arhivă;
- [ ] RAR-ul/EXE-ul vechi este păstrat sub alt nume, nu amestecat;
- [ ] licențele asset-urilor sunt înțelese înainte de distribuție;
- [ ] repository-ul Git are un commit de bază și o ramură pentru următoarea muncă.

## 28. Ce să trimiți când ceri ajutor

Trimite o cerere reproductibilă:

```text
Versiune: M23.2 + hash/commit
Mod/hartă: CTF / twin_bridges
Fișier modificat: scripts/gameplay/team_objective_controller.gd
Ce ai schimbat: escort_count 2 -> 1
Ce așteptai: un singur escort
Ce se întâmplă: nimeni nu mai returnează steagul
Prima eroare din Debugger: [text complet]
Pași: G -> CTF -> ia steagul -> adversarul ia steagul nostru
```

Cu aceste informații, problema se poate verifica direct în repository fără să
fie nevoie să retrimiți întregul proiect la fiecare modificare.

---

**Document de referință:** pentru istoricul exact al evoluției folosește
`docs/CHANGELOG_M10_M23_2.md`; pentru detaliile strict ale buildului curent,
`docs/MILESTONE_23.md`.
