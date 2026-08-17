# Recoil Arena — changelog consolidat Milestone 10 → 23.2

Acest document este pregătit pentru commit/release notes. El consolidează testele,
documentele de milestone și starea finală a proiectului. Valorile istorice care au
fost ulterior rebalansate sunt descrise ca etapă de evoluție; valorile curente sunt
cele din secțiunea M23.2 și din resursele `.tres` livrate.

## Titlu recomandat de commit

```text
feat: consolidate Recoil Arena milestones 10-23.2
```

## Corp scurt recomandat

```text
- finalize data-driven M0/M1/M2 hulls, turrets and selectable paints
- expand DM, CTF, Control Points, Convoy and Green Sector gameplay
- add weapon-specific bot personalities, CTF roles and safer map respawns
- improve tank contact, recoil, death momentum, camera and interactive maps
- add complete tests, deterministic Windows packaging and handover documentation
```

## Milestone 10 — handling, armament feedback și primul benchmark stabil

- Viking a primit viraj strâns în accelerație, accelerație înainte mai calmă,
  marșarier mai puternic și tranziție netezită între sensuri.
- Throttle release și coast au fost separate de păstrarea impulsului la aterizare.
- A fost introdus benchmarkul repetabil pentru raza cercului și retenția vitezei
  după rampă: `tests/milestone10_handling_benchmark.gd`.
- Contact pushing a primit o țintă controlată de viteză pentru a evita atât
  blocajul, cât și lansarea nerealistă a țintei.
- Cutiile de supply originale `.3ds` au fost normalizate la metri.
- Parașuta a primit texturile originale exterior/interior.
- Firebird a primit un envelope mai mic al flăcării fără rescrierea magaziei.
- Twins a primit rotație mai rapidă și proiectil electric albastru mai ușor.
- Railgun a primit piercing pentru ținte aliniate, fade controlat de 2,5 s și recul
  vizibil în hull.
- AI a primit separare înainte de contact pentru a reduce grămezile blocate.
- Moartea a început să folosească setul complet de explozie, shock wave și smoke,
  cu frame counturile originale.

Fișiere/teste reprezentative: `tank_controller.gd`, `hitscan_weapon.gd`,
`powerup_pickup.gd`, `combat_bot_controller.gd`, `milestone10_test.gd`.

## Milestone 11 — șenile, supply lifecycle, respawn și Convoy

- Atlasul șenilelor a fost animat pe axa reală a tread-ului.
- Suprafețele de track au fost descoperite și păstrate separat în assembler.
- Burn/death au devenit overlayuri peste materialele originale, nu înlocuire neagră.
- Reculul armei a început să miște hull-ul și să pornească o fereastră de recovery,
  fără pitch independent al turelei.
- Railgun a primit charge așezat în muzzle, două core planes, blur layers și trei
  fire vizuale împletite.
- Repair Kit a primit cutie/drop-zone originale, heal gradual și întrerupere la
  damage.
- Pickupul și drop-zone-ul au primit animație comună de ridicare/fade de două secunde.
- HUD-ul a primit iconuri și timere pentru toate cele patru supplies.
- Playerul a primit flux complet death → respawn.
- Reactor Breakout a primit faza north escort, service defence, reluare automată,
  extraction defence și ordinele Follow/Defend/Attack cu `J`.

## Milestone 12 — turelă rigidă, efecte de armă și Convoy dinamic

- A fost eliminată definitiv starea de recoil vertical a turelei; focul nu mai
  ridică sau înclină turela independent de hull.
- Fiecare tanc a primit track-dust emitter legat de contactul cu solul.
- Smoky M0/M1 a primit șansa exactă de 12% pentru critical damage dublu.
- Firebird a primit burning damage temporizat și overlay roșu-cald gradual.
- Railgun a primit damage/impact mai puternic, charge în trei texturi și lumină
  dinamică, păstrând beamul îngust.
- Wasp a primit răspuns fizic redus la impact fără reducerea damage-ului armei.
- Fiecare supply a primit sunet de activare dedicat.
- Tank-ul distrus a primit atlasul cracked/rust în locul negrului complet.
- Convoy a primit marcaj vizual al reactorului, drop points autorate, respawn
  lângă reactor și inamici multi-role care reintră în luptă.

## Milestone 13 — clase de hull, opțiuni grafice și moduri mai clare

- Wasp, Viking și Mammoth au primit accelerații, raze de viraj, mase și viteze de
  marșarier diferențiate.
- Schimbarea hull-ului actualizează maximum HP păstrând procentul de viață.
- `Light from the tank` a devenit opțiune separată față de lumina dinamică globală.
- Intensitatea luminilor armelor a fost redusă pentru a nu spăla paintul.
- Firebird a primit magazie mai mare, DPS direct/burning ajustat, lumină pe volumul
  flăcării și eliminarea ribbonului alb.
- Railgun a primit mai multă mișcare în hull și filamente mai subțiri.
- Praful a fost mutat sub ambele șenile, nu în centrul tancului.
- Tank-ul mort nu mai citește input și nu mai poate trage.
- Fade-ul de moarte a înlocuit dispariția instant.
- Steelworks a devenit arenă Deathmatch plată, iar Parkour Ridge a intrat în
  rotația de test.
- Convoy a primit două escorte cu sloturi distincte și status persistent al ordinului.
- Scoreboardul cu `Tab` a început să urmărească playerii și boții înregistrați.

## Milestone 14 — M1 complet, Parkour și stabilizare vizuală

- Toate combinațiile M0/M1 disponibile de hull și turelă au fost validate cu
  meshuri reale și materiale live.
- Materialele live au rămas în opaque depth pass; fade-ul s-a separat de starea live.
- Vitezele de viraj au fost recalibrate între tune-ul prea larg M12 și prea strâns M13.
- Firebird a primit cadre mari puțin mai lizibile fără întoarcerea conului oversized.
- Glow-ul Twins și flash-ul Smoky au fost reduse.
- Railgun a primit nudge și whole-hull rocking mai clare pe Wasp, fără pitch de turelă.
- Parkour a primit tabletop, split approach, bridge lat și finish chicane.
- Follow a ancorat cei doi aliați în formație; reactorul a rămas în arena collision
  fără a putea fi roadblocked de hull-uri.
- Scoreboardul a devenit un grid real, lizibil, cu nume de participanți.

## Milestone 15 — progresie M0/M1/M2 și polish fizic

- Au fost importate și validate modelele/texturile M2 reale pentru Wasp, Viking,
  Mammoth și turelele disponibile atunci.
- Au fost validate 108 combinații hull–turelă M0/M1/M2, fără recolorări sintetice.
- HP-ul hull-urilor a fost comprimat față de etapa precedentă, iar vitezele maxime
  au fost reduse pentru o senzație mai grea.
- Mammoth a primit balans vizual mai clar la accelerație fără bonus de viteză.
- Smoky a primit reload mai lent în acel tune, impact mai temperat și recul propriu
  mai clar; valorile au fost rebalansate din nou în milestone-urile ulterioare.
- Railgun a primit damage, impact, charge și angular recoil mai mari, diferențiate
  prin masa hull-ului.
- Firebird/Smoky/Twins au primit rotații diferite per modificare.
- Railgun a păstrat beamul texturat îngust și charge-ul în trei cadre.
- Praful granular a primit două puncte de emisie pe fiecare șenilă.
- Spawn ghost, supply drops, fade și explozia fizică au fost consolidate.

## Milestone 16 — optimizare, respawn states și prima Green Sector completă

- Scoreboardul a trecut la 24 rânduri prealocate, actualizate la 4 Hz, fără churn UI.
- F2 a primit volume persistente pentru Master, Music, Effects, Engine și Voice.
- Moartea a aplicat impuls/cuplu după armă, epavă fizică și fade.
- Camera a primit tranziție de 1,35 s spre spawn, iar ghostul a devenit invulnerabil,
  non-firing și pass-through.
- Progresia M0/M1/M2 a fost comprimată și calibrată separat pe hull-uri/turete.
- AI a primit M2, obstacle feelers și trigger oprit fără țintă vie.
- Reactor Breakout a primit valuri, ambuscade și elite pe faze.
- Green Sector a devenit misiune offline cu explorare, collectibles, patrule și extraction.

## Milestone 17 — feedback de combat și Green Sector extins

- Smoky M2 a păstrat atlasul de 25 cadre la o scară mai mică; critical a primit
  efect electric separat.
- Auto-aim a început să eșantioneze puncte vizibile de hull/turret.
- Twins a devenit mai luminos și opac; M2 a primit început mov înainte de galben.
- Firebird a păstrat mai mult din culoarea sursă și overlay burn mai puternic.
- Death/respawn a primit 0,34 m drop, ghost de două secunde și interpolarea look target.
- HUD-ul și billboardurile au afișat supplies active.
- Convoy a fost redus la două contacte inițiale și a primit căutare Repair Kit.
- Green Sector s-a mărit la 300 × 300 m, cu pădure, poteci, pond, camp, quarry,
  bunker, relay și progresie staged.

## Milestone 18 — AI umanizat, wreck solid și scanări

- Wreck-ul a rămas solid în timpul exploziei/fade-ului; ghostul a rămas exclusiv
  starea de respawn.
- Auto-aim a fost redus la corecție parțială.
- Fiecare bot a primit detection range individual, line-of-sight și aim error după distanță.
- Convoy allies au primit guard scan fără foc între valuri.
- Hărțile au primit pereți/cover suplimentare fără blocarea rutelor centrale.
- Fiecare signal part Green Sector a primit scanare de 4,5 s la viteză redusă și
  progres care scade la ieșirea din zonă.
- HUD-ul supply a fost repoziționat și stabilizat.

## Milestone 19 — shader de wreck, optimizare AI și Castle Warden

- Death fade a trecut pe shader alpha cu depth pre-pass și destroyed atlas.
- Twins M2 a fost mutat mai la stânga, iar Railgun a iluminat trei adâncimi de țeavă.
- Firebird a devenit multi-target real în con.
- AI a primit reacție imediată la damage, team alerts și patrol local.
- Obstacle avoidance a fost cache-uit, Firebird a primit pooling, UI/telemetria au
  fost throttled, iar pădurea a trecut pe șase MultiMesh batches.
- Convoy a ajuns la cinci atacatori, valuri în două unghiuri și elite M2.
- Green Sector a primit castel, companion și Castle Warden cu supplies active.

## Milestone 20 — Thunder, voice și castel interactiv

- Au fost regenerate 23 voice-over clips PCM16, pe bus Voice, cu subtitle English.
- Thunder M0/M1/M2 a fost adăugat cu modele, texturi, muzzle, impact, audio, direct
  damage, LOS splash și self-damage apropiat.
- Supply status a devenit glyph compact și duration strip.
- Auto-aim orizontal a fost redus, vertical păstrat mai puternic.
- Railgun charge a fost refăcut complet la `MuzzlePoint` cu cross-fade și inele.
- Twins M1 a fost luminat, iar M2 a primit mov → galben fără început roșu.
- AI a primit dodge, fighting retreat și target lead după armă.
- Rampele castelului au fost eliminate; intrarea plată a fost lărgită.
- Switchurile HORN/DISCO/LOOT și Castle Warden Mammoth M2/Thunder M2 au completat
  misiunea.

## Milestone 21 — battle menu, CTF, Control Points și supplies sistemice

- A fost adăugat meniul de luptă cu categorii Normal, Testing și Offline.
- CTF pe Twin Bridges și Control Points pe Triad Foundry au primit echipe și obiective.
- AI a primit supply utility decisions în timp ce continuă să lupte.
- Twins, Railgun și Thunder au primit balans de efect/reload/self-damage.
- Repair Kit a primit 30% heal instant.
- Push-ul a primit raport de masă, iar wreck-urile au devenit împingibile lent.
- Gold Box a primit asseturi, drop chance 1%, alertă și currency placeholder.
- Reactor Breakout și Green Sector au fost extinse ca durată și capitole.

## Milestone 22 — asseturi originale, obstrucție muzzle și operațiuni extinse

- Au fost integrate steaguri/sunete CTF, sunete CP și sirena Gold Box.
- Thunder a primit efectele originale per modificare.
- Twins a eliminat core-ul procedural; proiectilul original a devenit vizualul complet.
- Muzzle obstruction a oprit flash/proiectil/beam prin pereți.
- Tank contact a încetat să rescrie viteza la mers lent.
- Engine acceleration clip a fost redat complet înainte de moving loop.
- AI a primit reacție pe armă, cover sampling, supply utility și stuck recovery în
  două faze.
- CTF/CP au primit rute mai deschise, iar spawn-ul problematic Green Sector a fost
  proiectat pe sol.
- Au fost prototipate Green Sector II și Operation Blackout; ulterior eliminate
  din buildul playable deoarece nu atingeau calitatea dorită.
- Au fost introduse builderul PCK deterministic și verificarea structurii embedded.

## Milestone 23.0 — balans, personalități, arene mari și Repair Kit complet

- M0 a devenit mai competitiv, M1/M2 au fost comprimate.
- Firebird damage/burn au fost reduse; Smoky reload a fost mărit ca viteză.
- Railgun rotation a fost încetinit, Thunder rotation accelerat.
- Impactul fizic al tuturor armelor a fost mărit.
- Twins a primit proiectile opace/luminoase și paletă distinctă pe M0/M1/M2.
- AI a primit 24+ identități, cinci personalități și tactici separate Firebird,
  Twins, Railgun și Thunder.
- Thunder a rămas capabil să tragă la close range în timp ce se retrage din splash.
- Spawn-urile au fost autorate per hartă și validate pe sol/pantă.
- Deathmatch a ajuns la 10 participanți; CTF/CP la 6v6.
- Green Sector a primit mai mulți aliați și obiective; cele două operațiuni slabe
  au fost eliminate din meniu.
- Repair Kit a primit 30% instant + heal până la full în 7 s, întrerupt la damage.
- Toate hărțile au primit props pushable/destructibile.

## Milestone 23.1 — texturi curate, obiective 3D și respawn curent-map

- Modelele/texturile Tanki deformate de pe ziduri și obiective au fost eliminate.
- Betonul și metalul de hartă au fost înlocuite cu texturi CC0 Poly Haven și
  centralizate în `map_materials.gd`.
- CTF a eliminat orice rampă/deck/collider din zona steagului; podurile au rămas plate.
- Control Points a înlocuit obiectivul Tanki deformant cu pedestal, ring, beacon și cap 3D.
- Twins a primit exact: M0 alb → albastru deschis, M1 albastru → mov, M2 mov →
  galben cu cross-fade smooth de 0,34 s.
- Testing și Offline au început să recalculeze respawn-ul din harta activă.
- `COURSE_MAP_IDS`, `_resolve_bot_spec` și alte căi comune au eliminat cod duplicat.
- Ramurile Convoy neapelate și asseturile runtime rămase fără utilizatori au fost șterse.

## Milestone 23.2 — AI target priority, CTF tactic, painturi și fizică naturală

### Balans M0

- Viking M0: accelerație `4,10`, viteză `10,9 m/s`, reverse `7,9 m/s`.
- Wasp M0: accelerație `5,05`, viteză `13,2 m/s`, reverse `9,1 m/s`.
- Mammoth M0: accelerație `2,15`, viteză `5,45 m/s`, reverse `4,4 m/s`.
- M1/M2 rămân mai rapide și ordonate.

### AI și CTF

- `receive_alert()` nu mai înlocuiește orbește ținta cu atacatorul.
- `_alert_should_replace_target()` păstrează ținta apropiată și acceptă schimbarea
  numai pentru o amenințare sensibil mai apropiată sau o țintă pierdută.
- CTF împarte boții în carrier, 1–2 escorte, un returner/defender și atacatori.
- Carrierul livrează dacă propriul steag este acasă; altfel ține steagul într-un
  punct sigur din propria jumătate.
- Un singur returner urmărește carrierul advers ori steagul propriu căzut.
- Restul echipei continuă atacul bazei adverse; nu se formează escort blob.

### Painturi

- Au fost adăugate `TankPaintProfile` și `PaintLoadoutController`.
- `P` schimbă între Forest Guard, Arctic Shield, Ember Coat, Amethyst Matrix și
  Graphite Plating.
- Fiecare paint declară 1–3 protecții de 5–15% față de familii de turete.
- Protecția este aplicată central în `TankController.apply_damage()` și afectează
  direct, splash și burning prin aceeași cale.
- Boții primesc painturi variate, iar scoreboardul afișează paint ID-ul.

### Fizică, cameră și moarte

- Reculul fizic al hull-ului a primit gain comun `1.16`.
- Impactul primit a primit gain comun `1.12`.
- Gravitația rămâne normală; nu există gravity hack pentru recoil/death.
- Camera și turret pivot urmăresc markerul importat `TurretMount`; Mammoth este
  centrat corect pe turela lui.
- Colliderul fizic rigid separat al turelei a fost eliminat; hitboxul de damage rămâne.
- Friction a crescut la `0.24`, contactele raportate la `24`, iar stabilizarea se
  relaxează la contact pentru hull-over-hull climbing.
- La moarte inputul dispare, dar viteza nu este zero; linear/angular momentum se
  păstrează parțial, apoi se stinge progresiv.
- Explozia aplică lift și cuplu off-centre, iar hull-ul se cutremură și se așază
  sub gravitație normală.

### Cod, teste și packaging

- Raycasturile duplicate ale AI au fost unificate în `_ray_reaches_tank()`.
- Sincronizarea muzzle duplicată a fost unificată în `_sync_muzzle_point()`.
- Auditul final raportează 0 clone la pragul 10 linii / 70 tokenuri.
- Builderul PCK regenerează `global_script_class_cache.cfg` din sursele curente.
- Validarea sintactică trece pentru 69 fișiere GDScript.
- Contractul static trece 119 verificări.
- Verificarea asseturilor trece pentru 199 resurse referențiate și 110 produse importate.
- Testul M23 a fost extins cu M0 lent, rolurile CTF și paint protections.
- Proiectul a fost documentat prin manualul complet de preluare și acest changelog.

## Fișiere noi în M23.2

```text
scripts/tanks/tank_paint_profile.gd
scripts/tanks/paint_loadout_controller.gd
config/paints/forest.tres
config/paints/arctic.tres
config/paints/ember.tres
config/paints/amethyst.tres
config/paints/graphite.tres
docs/HANDOVER_MANUAL_M23_2.md
docs/CHANGELOG_M10_M23_2.md
```

## Fișiere principale modificate în M23.2

```text
project.godot
README.md
scenes/tank/tank.tscn
scenes/test_arena.tscn
scripts/input/input_bootstrap.gd
scripts/tanks/tank_controller.gd
scripts/tanks/tank_visual_assembler.gd
scripts/tanks/hull_loadout_controller.gd
scripts/weapons/tank_loadout_controller.gd
scripts/ai/combat_bot_controller.gd
scripts/gameplay/team_objective_controller.gd
scripts/gameplay/game_mode_manager.gd
config/tanks/classic_tanki.tres
config/tanks/wasp_light.tres
config/tanks/mammoth_heavy.tres
tests/milestone23_test.gd
tools/build_m22_pck.mjs
tools/verify_milestone23_contract.mjs
docs/MILESTONE_23.md
```

## Verificare recomandată înainte de commit

```bat
node tools\verify_milestone23_contract.mjs .
node tools\verify_project_assets.mjs .
Godot_v4.7.1-stable_win64.exe --headless --path . --script res://tests/milestone23_test.gd
Godot_v4.7.1-stable_win64.exe --headless --path . --script res://tests/integration_test.gd
Godot_v4.7.1-stable_win64.exe --headless --path . --script res://tests/handling_benchmark.gd
```

## Mesaj complet de commit, gata de copiat

```text
feat: consolidate Recoil Arena milestones 10-23.2

- finalize M0/M1/M2 hull and turret progression with slower M0 handling
- add editable paints with 5-15% protection against one to three turret families
- preserve close-target aggro when a distant tank deals damage
- split CTF bots into carrier, escort, return/defence and attack roles
- make flag carriers deliver or hold safely while attackers keep pressuring base
- center the third-person camera on each imported hull turret mount
- increase natural recoil and target impact without changing gravity
- improve hull-on-hull climbing and mass-based tank contact
- preserve death momentum and add a physical off-centre wreck shake
- retain safe per-map respawns for testing, offline and battle modes
- deduplicate AI raycasts and muzzle synchronization; pass zero-clone audit
- regenerate GDScript class metadata in deterministic embedded PCK builds
- extend milestone tests, project contracts and asset verification
- add full Romanian handover manual and M10-M23.2 release changelog
```
